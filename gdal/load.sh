#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# gdal/load.sh
# Loads the Timișoara OpenStreetMap extract into PostGIS.
# Runs automatically inside the GDAL Docker container on startup.
# ─────────────────────────────────────────────────────────────────────────────
#
# What this script does:
#   Reads data/timisoara.osm.pbf (shipped with the workshop, no internet
#   needed) and loads three OSM layers into PostGIS with ogr2ogr:
#     points        → workshop.poi_osm   (amenities, shops, POIs)
#     lines         → workshop.roads_osm (streets, paths)
#     multipolygons → workshop.parks_osm (green space polygons only)
#
# When it finishes, the "analysis" container runs the SQL steps
# (views + liveability analysis). See docker-compose.yml.
#
# Storage CRS: EPSG:4326 (WGS84, standard longitude/latitude in degrees).
# This means you can use geom::geography directly in PostGIS to get
# accurate metre-based distance and area measurements — no ST_Transform needed.
#
# Safe to re-run: -overwrite replaces the tables each time.
# ─────────────────────────────────────────────────────────────────────────────

# Stop at the first failing command, unset variable or failing pipe stage.
set -euo pipefail

OSM="/data/timisoara.osm.pbf"     # the OSM extract shipped in data/
OSMCONF="/gdal/osmconf.ini"       # controls which OSM tags become columns

# ogr2ogr PostgreSQL connection string — reads env vars set in docker-compose.yml
PG="PG:host=${PGHOST} port=${PGPORT} dbname=${PGDATABASE} user=${PGUSER} password=${PGPASSWORD}"

echo "========================================="
echo " Is Timișoara a Liveable City?"
echo " GDAL Loader — starting"
echo "========================================="

if [ ! -s "${OSM}" ]; then
  echo "ERROR: ${OSM} not found."
  echo "       The workshop folder should contain data/timisoara.osm.pbf."
  echo "       Re-download or re-clone the workshop folder, then run:"
  echo "       docker compose up -d"
  exit 1
fi
echo "[1/3] Using OSM extract $(du -h "${OSM}" | cut -f1)."

# ── Load OSM layers into PostGIS ─────────────────────────────────────────────
# ogr2ogr is GDAL's universal format converter. Here it reads the .osm.pbf
# file and writes tables into PostGIS.
#
# Key flags:
#   -f PostgreSQL        output format: write to a PostGIS database
#   -nln workshop.X      table name to create (schema.tablename)
#   -nlt POINT/...       geometry type to store
#   -t_srs EPSG:4326     store in WGS84 lon/lat (standard for web maps)
#   -overwrite           replace the table if it already exists (safe to re-run)
#   -where "..."         keep only the features that match (SQL-like filter)
#   --config OSM_CONFIG_FILE   tells GDAL which OSM tags to keep as columns
load() {  # load <osm layer> <table> <geometry type> [extra ogr2ogr args]
  local layer="$1" table="$2" type="$3"; shift 3
  ogr2ogr -f PostgreSQL "${PG}" "${OSM}" "${layer}" \
    -nln "workshop.${table}" \
    -nlt "${type}" \
    -t_srs EPSG:4326 \
    -overwrite \
    --config OSM_CONFIG_FILE "${OSMCONF}" \
    "$@"
  echo "      ${table} loaded."
}

echo "[2/3] Loading OSM data into PostGIS..."
load points        poi_osm   POINT
load lines         roads_osm MULTILINESTRING
# Only green spaces — the multipolygons layer also holds every building.
load multipolygons parks_osm MULTIPOLYGON \
  -where "leisure IN ('park','garden','nature_reserve') OR landuse IN ('forest','recreation_ground')"

echo "[3/3] Done. The analysis container now builds the views and runs the analysis."
