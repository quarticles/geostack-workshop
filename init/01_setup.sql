-- ─────────────────────────────────────────────────────────────────────────────
-- 01_setup.sql
-- Runs automatically when the PostGIS container starts for the first time.
-- Sets up the spatial extensions and creates the workshop schema.
-- ─────────────────────────────────────────────────────────────────────────────
--
-- PostgreSQL uses "extensions" to add extra functionality. Without these,
-- it's a standard relational database. With them, it becomes PostGIS —
-- capable of storing and querying geometry, measuring distances in metres,
-- computing areas in hectares, and much more.
-- ─────────────────────────────────────────────────────────────────────────────

-- PostGIS: the core spatial extension.
-- Adds geometry/geography data types and hundreds of spatial functions:
-- ST_Area, ST_Distance, ST_Buffer, ST_Intersection, ST_DWithin, and more.
CREATE EXTENSION IF NOT EXISTS postgis;

-- PostGIS topology: adds support for topological data models.
-- Not used in the workshop exercises, but good practice to have.
CREATE EXTENSION IF NOT EXISTS postgis_topology;

-- All workshop tables and views live in this schema.
-- Schemas are like folders inside a database — they keep things organised
-- and avoid naming conflicts with PostGIS's own internal tables.
CREATE SCHEMA IF NOT EXISTS workshop;

-- Confirm PostGIS loaded correctly and print the version.
SELECT postgis_full_version();
