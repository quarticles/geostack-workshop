-- ─────────────────────────────────────────────────────────────────────────────
-- 02_views.sql
-- Run by the analysis container after the GDAL container has loaded the data.
-- Creates spatial indexes, primary keys, and three workshop views.
-- ─────────────────────────────────────────────────────────────────────────────
--
-- All geometry is stored in EPSG:4326 (WGS84 — standard longitude/latitude).
-- To measure real-world distances and areas, cast to geography:
--   ST_Area(geom::geography)          → area in square metres
--   ST_DWithin(a::geography, b, 500)  → true if a and b are within 500m
-- ─────────────────────────────────────────────────────────────────────────────


-- ── Spatial indexes ───────────────────────────────────────────────────────────
-- A spatial index is like an index in a book — it lets PostGIS jump directly
-- to the features that might match a query, instead of checking every row.
-- Without indexes, spatial queries on large datasets are very slow.
-- GIST (Generalised Search Tree) is the index type designed for geometry.

CREATE INDEX IF NOT EXISTS poi_osm_geom_idx
  ON workshop.poi_osm USING GIST(wkb_geometry);

CREATE INDEX IF NOT EXISTS roads_osm_geom_idx
  ON workshop.roads_osm USING GIST(wkb_geometry);

CREATE INDEX IF NOT EXISTS parks_osm_geom_idx
  ON workshop.parks_osm USING GIST(wkb_geometry);


-- ── Primary keys ──────────────────────────────────────────────────────────────
-- ogr2ogr creates a column called ogc_fid for each feature's unique ID.
-- We declare it as the primary key so GeoServer and QGIS can identify
-- and select individual features.

ALTER TABLE workshop.poi_osm   DROP CONSTRAINT IF EXISTS poi_osm_pkey;
ALTER TABLE workshop.poi_osm   ADD PRIMARY KEY (ogc_fid);

ALTER TABLE workshop.roads_osm DROP CONSTRAINT IF EXISTS roads_osm_pkey;
ALTER TABLE workshop.roads_osm ADD PRIMARY KEY (ogc_fid);

ALTER TABLE workshop.parks_osm DROP CONSTRAINT IF EXISTS parks_osm_pkey;
ALTER TABLE workshop.parks_osm ADD PRIMARY KEY (ogc_fid);


-- ── View: essential services (v_services) ────────────────────────────────────
-- Filters poi_osm to keep amenities and shops relevant to daily life.
-- The CASE WHEN expression groups OSM's detailed tags into four simple
-- categories that make sense for a liveability analysis.

CREATE OR REPLACE VIEW workshop.v_services AS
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


-- ── View: walkable streets (v_roads_walkable) ────────────────────────────────
-- Filters roads_osm to streets a pedestrian or cyclist would actually use.
-- 'residential' streets are included because in Romanian cities they carry
-- a lot of pedestrian movement between destinations.

CREATE OR REPLACE VIEW workshop.v_roads_walkable AS
SELECT
  ogc_fid AS id,
  COALESCE(name, highway) AS name,   -- use the highway type if no name
  highway,
  wkb_geometry AS geom
FROM workshop.roads_osm
WHERE highway IN ('footway', 'pedestrian', 'cycleway', 'path', 'living_street', 'residential');


-- ── Row counts ────────────────────────────────────────────────────────────────
-- Quick sanity check: print how many features were loaded into each raw table.
SELECT 'poi_osm'    AS "table", COUNT(*) AS rows FROM workshop.poi_osm
UNION ALL SELECT 'roads_osm',   COUNT(*) FROM workshop.roads_osm
UNION ALL SELECT 'parks_osm',   COUNT(*) FROM workshop.parks_osm;
