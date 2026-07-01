-- ─────────────────────────────────────────────────────────────────────────────
-- analysis.sql — Liveability analysis
-- "Is Timișoara a Liveable City?" · FOSS4G Europe 2026 · Quarticle
-- ─────────────────────────────────────────────────────────────────────────────
--
-- This script is run automatically by the GDAL container on startup.
-- It builds the liveability analysis step by step:
--
--   parks              — green spaces extracted from OSM
--   services           — essential services extracted from OSM
--   park_buffers       — 400m zone around each park  (≈ 5-minute walk)
--   park_coverage      — union of all park buffers into one shape
--   service_buffers    — 500m zone around each service (≈ 6-minute walk)
--   service_coverage   — union of all service buffers into one shape
--   liveability_hotspots — ranked zones scored by proximity to parks + services
--
-- The logic: a neighbourhood is "liveable" if you can reach a green space
-- and an essential service on foot. We score areas at three walking distances
-- (200/400/600m to park, 250/500/750m to service), producing isochrone-style
-- rings: Excellent (score 3) → Good (score 2) → Fair (score 1).
--
-- All geometry is EPSG:4326. Casting to ::geography gives accurate
-- metre-based measurements without needing ST_Transform.
-- ─────────────────────────────────────────────────────────────────────────────


-- ── Step 1: Extract green spaces ─────────────────────────────────────────────
-- parks_osm was loaded by the GDAL container from a targeted Overpass query
-- (ways + relations by leisure/landuse tag, then all member nodes via ._;>;).
-- This gives complete polygon geometry even for large parks whose outer rings
-- extend beyond the generic bbox download boundary.

DROP TABLE IF EXISTS workshop.parks;
CREATE TABLE workshop.parks AS
SELECT
  ogc_fid                        AS id,
  COALESCE(name, 'Unnamed Park') AS name,
  COALESCE(leisure, landuse)     AS type,
  wkb_geometry                   AS geom
FROM workshop.parks_osm
WHERE leisure IN ('park', 'garden', 'nature_reserve')
   OR landuse  IN ('forest', 'recreation_ground');

-- Primary key so GeoServer and QGIS can identify individual features.
ALTER TABLE workshop.parks ADD PRIMARY KEY (id);

-- Spatial index for fast queries — always add one after loading geometry.
CREATE INDEX parks_geom_idx ON workshop.parks USING GIST(geom);

-- v_parks is defined here (not in 02_views.sql) because the parks table
-- doesn't exist until this point — creating the view before the table errors.
CREATE OR REPLACE VIEW workshop.v_parks AS
SELECT id, name, type, geom FROM workshop.parks;

SELECT 'Parks found: ' || COUNT(*) FROM workshop.parks;
SELECT id, name, type, geom FROM workshop.parks LIMIT 20;


-- ── Step 2: Extract essential services ───────────────────────────────────────
DROP TABLE IF EXISTS workshop.services;
CREATE TABLE workshop.services AS
SELECT
  ogc_fid AS id,
  COALESCE(name, 'Unnamed') AS name,
  CASE
    WHEN amenity IN ('school', 'university', 'college', 'kindergarten') THEN 'education'
    WHEN amenity IN ('hospital', 'clinic', 'doctors')                   THEN 'healthcare'
    WHEN amenity = 'pharmacy'                                           THEN 'pharmacy'
    WHEN amenity IN ('supermarket', 'marketplace')
      OR shop   IN ('supermarket', 'convenience')                       THEN 'food'
    ELSE 'other'
  END AS category,
  wkb_geometry AS geom
FROM workshop.poi_osm
WHERE amenity IN (
  'school', 'university', 'college', 'kindergarten',
  'hospital', 'clinic', 'doctors', 'pharmacy',
  'supermarket', 'marketplace'
) OR shop IN ('supermarket', 'convenience');

ALTER TABLE workshop.services ADD PRIMARY KEY (id);
CREATE INDEX services_geom_idx ON workshop.services USING GIST(geom);

SELECT 'Services found: ' || COUNT(*) FROM workshop.services;
SELECT id, name, category, geom FROM workshop.services LIMIT 20;


-- ── Step 3: 400m buffers around parks ────────────────────────────────────────
-- ST_Buffer(geom::geography, 400) grows each park polygon outward by 400
-- metres on the Earth's surface. The result is cast back to geometry for
-- storage (geography columns can't be indexed the same way).
-- 400m ≈ 5 minutes walking at a comfortable pace.

DROP TABLE IF EXISTS workshop.park_buffers;
CREATE TABLE workshop.park_buffers AS
SELECT
  id, name, type,
  ST_Buffer(geom::geography, 400)::geometry AS geom
FROM workshop.parks;

CREATE INDEX park_buffers_geom_idx ON workshop.park_buffers USING GIST(geom);

-- ST_Union merges all the individual park buffers into a single polygon.
-- This "coverage" shape represents the area within 5 minutes of any park.
DROP TABLE IF EXISTS workshop.park_coverage;
CREATE TABLE workshop.park_coverage AS
SELECT ST_Union(geom) AS geom
FROM workshop.park_buffers;

SELECT 'Park coverage (km²): ' ||
  ROUND(ST_Area(geom::geography)::numeric / 1000000, 2)
FROM workshop.park_coverage;
SELECT geom FROM workshop.park_coverage;


-- ── Step 4: 500m buffers around services ─────────────────────────────────────
-- Same approach as parks, with a 500m radius (≈ 6 minutes walking).

DROP TABLE IF EXISTS workshop.service_buffers;
CREATE TABLE workshop.service_buffers AS
SELECT
  id, name, category,
  ST_Buffer(geom::geography, 500)::geometry AS geom
FROM workshop.services;

CREATE INDEX service_buffers_geom_idx ON workshop.service_buffers USING GIST(geom);

DROP TABLE IF EXISTS workshop.service_coverage;
CREATE TABLE workshop.service_coverage AS
SELECT ST_Union(geom) AS geom
FROM workshop.service_buffers;

SELECT 'Service coverage (km²): ' ||
  ROUND(ST_Area(geom::geography)::numeric / 1000000, 2)
FROM workshop.service_coverage;
SELECT geom FROM workshop.service_coverage;


-- ── Step 5: Ranked liveability hotspots (heatmap-style) ─────────────────────
-- Three concentric scoring zones — like isochrones but for liveability.
-- Each zone is the intersection of park and service coverage at a given
-- walking distance, with the inner (better) zone subtracted so rings don't
-- overlap. The result is a graduated, heatmap-style output.
--
--   Score 3 — Excellent : ≤200m park  +  ≤250m service
--   Score 2 — Good      : ≤400m park  +  ≤500m service  (minus score-3 area)
--   Score 1 — Fair      : ≤600m park  +  ≤750m service  (minus score-2 area)
--
-- Reuses park_coverage / service_coverage (400m / 500m) from Steps 3–4
-- as the middle tier; adds a near and far tier around it.

DROP TABLE IF EXISTS workshop.liveability_hotspots;
CREATE TABLE workshop.liveability_hotspots AS
WITH
  -- Near and far park coverage (mid = park_coverage already built in Step 3)
  pc_near AS (SELECT ST_Union(ST_Buffer(geom::geography, 200)::geometry) AS g FROM workshop.parks),
  pc_far  AS (SELECT ST_Union(ST_Buffer(geom::geography, 600)::geometry) AS g FROM workshop.parks),
  -- Near and far service coverage (mid = service_coverage from Step 4)
  sc_near AS (SELECT ST_Union(ST_Buffer(geom::geography, 250)::geometry) AS g FROM workshop.services),
  sc_far  AS (SELECT ST_Union(ST_Buffer(geom::geography, 750)::geometry) AS g FROM workshop.services),
  -- Raw intersections at each tier
  z3 AS (SELECT ST_CollectionExtract(ST_Intersection(pc_near.g, sc_near.g), 3) AS g FROM pc_near, sc_near),
  z2 AS (SELECT ST_CollectionExtract(ST_Intersection(pc.geom,   sc.geom),   3) AS g FROM workshop.park_coverage pc, workshop.service_coverage sc),
  z1 AS (SELECT ST_CollectionExtract(ST_Intersection(pc_far.g,  sc_far.g),  3) AS g FROM pc_far,  sc_far),
  -- Non-overlapping rings: each outer zone minus the zone inside it
  ring2 AS (SELECT ST_CollectionExtract(ST_Difference(z2.g, z3.g), 3) AS g FROM z2, z3),
  ring1 AS (SELECT ST_CollectionExtract(ST_Difference(z1.g, z2.g), 3) AS g FROM z1, z2)
SELECT ROW_NUMBER() OVER () AS id, score, label, geom
FROM (
  SELECT 3 AS score, 'Excellent' AS label, g AS geom FROM z3    WHERE NOT ST_IsEmpty(g)
  UNION ALL
  SELECT 2,          'Good',               g           FROM ring2 WHERE NOT ST_IsEmpty(g)
  UNION ALL
  SELECT 1,          'Fair',               g           FROM ring1 WHERE NOT ST_IsEmpty(g)
) zones;

ALTER TABLE workshop.liveability_hotspots ADD PRIMARY KEY (id);
CREATE INDEX hotspots_geom_idx ON workshop.liveability_hotspots USING GIST(geom);


-- ── Summary ───────────────────────────────────────────────────────────────────
SELECT layer, features FROM (
  SELECT 'parks'                AS layer, COUNT(*) AS features FROM workshop.parks
  UNION ALL SELECT 'services',             COUNT(*) FROM workshop.services
  UNION ALL SELECT 'liveability_hotspots', COUNT(*) FROM workshop.liveability_hotspots
) s;

SELECT score, label, COUNT(*) AS polygons,
  ROUND(ST_Area(ST_Union(geom)::geography)::numeric / 1000000, 2) AS area_km2,
  ST_Union(geom) AS geom
FROM workshop.liveability_hotspots
GROUP BY score, label ORDER BY score DESC;

SELECT 'ANALYSIS COMPLETE' AS status;
