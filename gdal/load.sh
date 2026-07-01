#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# gdal/load.sh
# Loads Timișoara OSM data into PostGIS and runs the liveability analysis.
# Runs automatically inside the GDAL Docker container on first startup.
# ─────────────────────────────────────────────────────────────────────────────
#
# What this script does, step by step:
#   1.  Checks for a pre-bundled timisoara.osm in /data — uses it if found.
#       If not, downloads it from the Overpass API (requires internet).
#   1b. Downloads green space polygons using a targeted Overpass query.
#       The generic bbox download clips relation member-ways at the boundary,
#       making GDAL unable to reconstruct large park polygons. The targeted
#       query fetches relations by tag first, then pulls all member nodes/ways
#       (._;>;) so every park is geometrically complete.
#       Falls back to data/parks.osm if pre-bundled by the instructor.
#   2.  Loads OSM layers into PostGIS using ogr2ogr:
#         points       → workshop.poi_osm   (amenities, shops, POIs)
#         lines        → workshop.roads_osm (streets, paths)
#         multipolygons→ workshop.parks_osm (green space polygons — targeted download)
#   3.  Creates spatial indexes and the workshop views (02_views.sql).
#   4.  Runs the full liveability analysis (analysis.sql).
#
# Storage CRS: EPSG:4326 (WGS84, standard longitude/latitude in degrees).
# This means you can use geom::geography directly in PostGIS to get
# accurate metre-based distance and area measurements — no ST_Transform needed.
# ─────────────────────────────────────────────────────────────────────────────

# Exit immediately if any command fails — prevents silent partial loads.
set -e

# ── Install dependencies if needed ───────────────────────────────────────────
# The GDAL image includes ogr2ogr but not psql or curl.
# psql is needed to run the .sql files in steps 3 and 4.
# curl is needed to download from the Overpass API.
if ! command -v psql &>/dev/null; then
  echo "[setup] Installing dependencies (psql, curl)..."
  apt-get update -qq && apt-get install -y -qq postgresql-client curl
fi

# ── Configuration ─────────────────────────────────────────────────────────────
BUNDLED="/data/timisoara.osm"         # pre-downloaded file (preferred)
BUNDLED_PARKS="/data/parks.osm"       # pre-downloaded parks file (optional)
DOWNLOADED="/tmp/osm/timisoara.osm"   # fallback download location
DOWNLOADED_PARKS="/tmp/osm/parks.osm" # parks download location
BBOX="${OSM_BBOX:-21.17,45.71,21.30,45.80}"   # Timișoara bounding box (lon_min,lat_min,lon_max,lat_max)
OSMCONF="/gdal/osmconf.ini"           # controls which OSM tags become columns

# Overpass uses (south,west,north,east) — reorder from lon_min,lat_min,lon_max,lat_max
OVERPASS_BBOX="$(echo "${BBOX}" | awk -F, '{print $2","$1","$4","$3}')"

# ogr2ogr PostgreSQL connection string — reads env vars set in docker-compose.yml
PG="PG:host=${PGHOST} port=${PGPORT} dbname=${PGDATABASE} user=${PGUSER} password=${PGPASSWORD}"

echo "========================================="
echo " Is Timișoara a Liveable City?"
echo " GDAL Loader — starting"
echo "========================================="

mkdir -p /tmp/osm

# ── Step 1: Get the generic OSM data file ────────────────────────────────────
# Used for poi_osm (amenity points) and roads_osm (street lines).
# We check for a pre-bundled file first — avoids rate-limiting when many
# students start the stack at the same time.
if [ -f "${BUNDLED}" ] && [ "$(stat -c%s "${BUNDLED}" 2>/dev/null || stat -f%z "${BUNDLED}")" -gt 500000 ]; then
  echo "[1/4] Using pre-bundled OSM file ($(du -h "${BUNDLED}" | cut -f1))."
  OSM="${BUNDLED}"
else
  echo "[1/4] No bundled file — downloading from the Overpass API..."
  echo "      Tip: place timisoara.osm in the data/ folder to skip this step."

  # bbox format for /api/map: min_lon,min_lat,max_lon,max_lat
  # -A sets a User-Agent — Overpass rejects the default curl UA with HTTP 406.
  curl -s --fail -A "workshop/1.0" \
    "https://overpass-api.de/api/map?bbox=${BBOX}" \
    -o "${DOWNLOADED}"

  SIZE=$(stat -c%s "${DOWNLOADED}" 2>/dev/null || stat -f%z "${DOWNLOADED}")
  if [ "${SIZE}" -lt 500000 ]; then
    echo ""
    echo "ERROR: Download too small (${SIZE} bytes)."
    echo "       Overpass may be rate-limiting. Wait 5 min then run:"
    echo "       docker compose up --force-recreate gdal"
    cat "${DOWNLOADED}"
    exit 1
  fi
  echo "      Downloaded: $(du -h "${DOWNLOADED}" | cut -f1)."
  OSM="${DOWNLOADED}"
fi

# ── Step 1b: Get the green space polygons (targeted Overpass query) ───────────
# Why a separate download?
# The generic /api/map bbox endpoint clips relation member-ways at the bounding
# box edge. When GDAL tries to reconstruct a park polygon from the clipped way,
# the ring is open and the feature is silently dropped. Large parks like
# Parcul Central and Parcul Botanic are OSM relations whose outer ways extend
# beyond the bbox — they simply don't appear in a generic bbox download.
#
# The targeted query below works differently:
#   1. Find all ways/relations tagged with the green space tags within the bbox.
#   2. (._;>;) — recursively fetch every member node and way of those relations.
# This guarantees complete geometry for every matched feature.
#
# Pre-bundle data/parks.osm to make the workshop fully offline-capable.
if [ -f "${BUNDLED_PARKS}" ] && [ "$(stat -c%s "${BUNDLED_PARKS}" 2>/dev/null || stat -f%z "${BUNDLED_PARKS}")" -gt 1000 ]; then
  echo "[1b] Using pre-bundled parks.osm ($(du -h "${BUNDLED_PARKS}" | cut -f1))."
  PARKS_OSM="${BUNDLED_PARKS}"
else
  echo "[1b] Downloading green space polygons from Overpass (targeted query)..."
  PARKS_QUERY='[out:xml][timeout:60];(way["leisure"~"^(park|garden|nature_reserve)$"]('"${OVERPASS_BBOX}"');relation["leisure"~"^(park|garden|nature_reserve)$"]('"${OVERPASS_BBOX}"');way["landuse"~"^(forest|recreation_ground)$"]('"${OVERPASS_BBOX}"');relation["landuse"~"^(forest|recreation_ground)$"]('"${OVERPASS_BBOX}"'););(._;>;);out body;'

  curl -s -A "workshop/1.0" -X POST \
    --data-urlencode "data=${PARKS_QUERY}" \
    "https://overpass-api.de/api/interpreter" \
    -o "${DOWNLOADED_PARKS}"

  PARKS_SIZE=$(stat -c%s "${DOWNLOADED_PARKS}" 2>/dev/null || stat -f%z "${DOWNLOADED_PARKS}")
  if [ "${PARKS_SIZE}" -lt 1000 ]; then
    echo "      WARNING: Parks download failed — falling back to generic OSM file."
    echo "      Some parks may be missing. Pre-bundle data/parks.osm to fix this."
    PARKS_OSM="${OSM}"
  else
    echo "      Downloaded: $(du -h "${DOWNLOADED_PARKS}" | cut -f1)."
    PARKS_OSM="${DOWNLOADED_PARKS}"
  fi
fi

# ── Step 2: Load OSM layers into PostGIS ─────────────────────────────────────
# ogr2ogr is GDAL's universal format converter. Here it reads .osm files
# and writes tables into PostGIS.
#
# Key flags:
#   -f PostgreSQL        output format: write to a PostGIS database
#   -nln workshop.X      table name to create (schema.tablename)
#   -nlt POINT/...       geometry type to store
#   -t_srs EPSG:4326     store in WGS84 lon/lat (standard for web maps)
#   -overwrite           replace the table if it already exists (safe to re-run)
#   --config OSM_CONFIG_FILE   tells GDAL which OSM tags to keep as columns
echo "[2/4] Loading OSM data into PostGIS..."

# Points layer: amenities, shops → poi_osm
ogr2ogr -f PostgreSQL "${PG}" "${OSM}" points \
  -nln workshop.poi_osm \
  -nlt POINT \
  -t_srs EPSG:4326 \
  -overwrite \
  --config OSM_CONFIG_FILE "${OSMCONF}"
echo "      poi_osm loaded."

# Lines layer: roads, paths, cycleways → roads_osm
ogr2ogr -f PostgreSQL "${PG}" "${OSM}" lines \
  -nln workshop.roads_osm \
  -nlt MULTILINESTRING \
  -t_srs EPSG:4326 \
  -overwrite \
  --config OSM_CONFIG_FILE "${OSMCONF}"
echo "      roads_osm loaded."

# Multipolygons layer from the targeted parks download → parks_osm
# All features here are green spaces (filtered by the Overpass query).
# analysis.sql will read from this table to build the parks analysis layer.
ogr2ogr -f PostgreSQL "${PG}" "${PARKS_OSM}" multipolygons \
  -nln workshop.parks_osm \
  -nlt MULTIPOLYGON \
  -t_srs EPSG:4326 \
  -overwrite \
  --config OSM_CONFIG_FILE "${OSMCONF}"
echo "      parks_osm loaded."

# ── Step 3: Create indexes and views ─────────────────────────────────────────
echo "[3/4] Creating indexes and views..."
psql -f /init/02_views.sql
echo "      Done."

# ── Step 4: Run the liveability analysis ─────────────────────────────────────
echo "[4/4] Running liveability analysis..."
psql -f /sql/analysis.sql
echo "      Done."

echo ""
echo "========================================="
echo " All data loaded. Stack is ready!"
echo " Open http://localhost:13000"
echo "========================================="
