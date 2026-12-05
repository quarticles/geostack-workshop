-- ─────────────────────────────────────────────────────────────────────────────
-- explore.sql — Block 1 queries
-- "Is Timișoara a Liveable City?" · FOSS4G Europe 2026 · Quarticle
-- ─────────────────────────────────────────────────────────────────────────────
--
-- Run each query block one at a time in pgAdmin (Tools → Query Tool).
-- Don't rush — read the comments, understand what each function does,
-- and look at the results before moving to the next one.
--
-- Key concept: geom::geography
--   All geometry is stored in EPSG:4326 (degrees of longitude/latitude).
--   Casting to ::geography tells PostGIS to do the maths on the surface
--   of the Earth — so ST_Area returns square metres, ST_Length returns
--   metres, and ST_DWithin uses metres as its distance unit.
--
-- pgAdmin geometry viewer tip:
--   Every query below includes a geom column. After running a query, click
--   the map-pin icon ("Geometry Viewer") in the Data Output toolbar to see
--   the result plotted on a map — no QGIS or GeoServer needed.
-- ─────────────────────────────────────────────────────────────────────────────


-- ─────────────────────────────────────────────────────────────────────────────
-- Q1: What types of green space exist in Timișoara?
-- ─────────────────────────────────────────────────────────────────────────────
-- GROUP BY collapses all rows with the same type into one,
-- and COUNT(*) tells us how many features of each type there are.

SELECT type, COUNT(*) AS count, ST_Collect(geom) AS geom
FROM workshop.v_parks
GROUP BY type
ORDER BY count DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- Q2: Which are the largest parks? (area in hectares)
-- ─────────────────────────────────────────────────────────────────────────────
-- ST_Area(geom::geography) returns the area in square metres.
-- Dividing by 10 000 converts to hectares (1 ha = 10 000 m²).
-- ROUND(..., 2) keeps two decimal places.

SELECT
  name,
  ROUND(ST_Area(geom::geography)::numeric / 10000, 2) AS area_ha,
  geom
FROM workshop.v_parks
ORDER BY area_ha DESC
LIMIT 10;


-- ─────────────────────────────────────────────────────────────────────────────
-- Q3: How many essential services are there, per category?
-- ─────────────────────────────────────────────────────────────────────────────
-- The categories (education, healthcare, pharmacy, food) come from the
-- CASE WHEN expression in the v_services view — open 02_views.sql to see it.

SELECT category, COUNT(*) AS count, ST_Collect(geom) AS geom
FROM workshop.v_services
GROUP BY category
ORDER BY count DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- Q4: What services are within 500 metres of a point?
-- ─────────────────────────────────────────────────────────────────────────────
-- ST_DWithin(a, b, distance) returns true if a and b are within the given
-- distance of each other. With ::geography, distance is in metres.
--
-- ST_SetSRID(ST_MakePoint(lon, lat), 4326) creates a point geometry from
-- a pair of coordinates. Note the order: longitude first, then latitude.
--
-- Try swapping the coordinates below to explore different neighbourhoods:
--   Piața Victoriei (city centre): 21.2253, 45.7529
--   UVT campus:                    21.231505, 45.747116

SELECT name, category, geom
FROM workshop.v_services
WHERE ST_DWithin(
  geom::geography,
  ST_SetSRID(ST_MakePoint(21.2253, 45.7529), 4326)::geography,  -- Piața Victoriei (try 21.231505, 45.747116: UVT)
  500   -- 500 metres radius
)
ORDER BY category, name;


-- ─────────────────────────────────────────────────────────────────────────────
-- Q5: What did the liveability analysis find?
-- ─────────────────────────────────────────────────────────────────────────────
-- analysis.sql produced three scored zones — like isochrones — ranked by
-- how close each area is to both a park and a service:
--
--   Score 3 (Excellent) : ≤200m park  +  ≤250m service
--   Score 2 (Good)      : ≤400m park  +  ≤500m service
--   Score 1 (Fair)      : ≤600m park  +  ≤750m service
--
-- Each zone is non-overlapping — the inner (better) zone is subtracted
-- from the outer one, exactly like isochrone rings.
--
-- ST_Union merges the polygons within each score group before measuring area.
-- Dividing by 1 000 000 converts square metres to square kilometres.

SELECT
  score,
  label,
  COUNT(*)                                                             AS polygons,
  ROUND(ST_Area(ST_Union(geom)::geography)::numeric / 1000000, 2)    AS area_km2,
  ST_Union(geom)                                                       AS geom
FROM workshop.liveability_hotspots
GROUP BY score, label
ORDER BY score DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- Q6 (bonus): How many services fall inside each liveability zone?
-- ─────────────────────────────────────────────────────────────────────────────
-- ST_Within(a, b) returns true if geometry a is completely inside geometry b.
-- This spatial join counts which services land inside each scored zone.

SELECT
  h.score,
  h.label,
  s.category,
  COUNT(*) AS service_count,
  ST_Collect(s.geom) AS geom
FROM workshop.liveability_hotspots h
JOIN workshop.services s
  ON ST_Within(s.geom, h.geom)
GROUP BY h.score, h.label, s.category
ORDER BY h.score DESC, service_count DESC;
