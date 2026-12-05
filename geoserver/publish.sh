#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# geoserver/publish.sh — Block 3 catch-up
# Does every Block 3 step in one go: workspace, PostGIS store, the three
# styles and the three layers. Use it if you fell behind, so Block 4 works.
#
# Run it from the workshop folder (works on Windows, macOS and Linux):
#   docker compose exec geoserver bash /workshop/publish.sh
#
# Safe to run more than once: anything that already exists is skipped,
# and the styles are refreshed from the .sld files.
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

REST="http://localhost:8080/geoserver/rest"
AUTH="${GEOSERVER_ADMIN_USER:-admin}:${GEOSERVER_ADMIN_PASSWORD:-geoserver}"
STYLES="/workshop/styles"

# exists <path> — true if GET <path>.json returns 200
# (.json matters: a style URL without an extension answers 500, not 200)
exists() { [ "$(curl -s -o /dev/null -w '%{http_code}' -u "$AUTH" "$REST/$1.json")" = 200 ]; }

# send <method> <path> <content-type> <body or @file> — fails loudly on an HTTP error
send() {
  local code
  code=$(curl -s -o /tmp/publish.out -w '%{http_code}' -u "$AUTH" -X "$1" \
              -H "Content-Type: $3" --data-binary "$4" "$REST/$2")
  if [ "${code:0:1}" != 2 ]; then
    echo "ERROR: $1 $2 returned HTTP $code"; cat /tmp/publish.out; echo; exit 1
  fi
}

echo "[1/4] Workspace 'workshop'"
exists workspaces/workshop ||
  send POST workspaces application/json '{"workspace":{"name":"workshop"}}'

echo "[2/4] PostGIS store 'postgis'"
exists workspaces/workshop/datastores/postgis ||
  send POST workspaces/workshop/datastores application/json '{"dataStore":{"name":"postgis",
    "connectionParameters":{"entry":[
      {"@key":"dbtype","$":"postgis"},   {"@key":"host","$":"postgis"},
      {"@key":"port","$":"5432"},        {"@key":"database","$":"geoworkshop"},
      {"@key":"schema","$":"workshop"},  {"@key":"user","$":"geouser"},
      {"@key":"passwd","$":"geopass"}]}}}'

echo "[3/4] Styles parks, services, hotspots"
for style in parks services hotspots; do
  if exists "workspaces/workshop/styles/$style"; then
    send PUT  "workspaces/workshop/styles/$style" application/vnd.ogc.sld+xml "@$STYLES/$style.sld"
  else
    send POST "workspaces/workshop/styles?name=$style" application/vnd.ogc.sld+xml "@$STYLES/$style.sld"
  fi
done

echo "[4/4] Layers parks, services, liveability_hotspots"
for pair in parks:parks services:services liveability_hotspots:hotspots; do
  layer="${pair%%:*}"; style="${pair#*:}"
  exists "workspaces/workshop/datastores/postgis/featuretypes/$layer" ||
    send POST workspaces/workshop/datastores/postgis/featuretypes application/json \
      "{\"featureType\":{\"name\":\"$layer\"}}"
  send PUT "layers/workshop:$layer" application/json \
    "{\"layer\":{\"defaultStyle\":{\"name\":\"workshop:$style\"}}}"
done

echo ""
echo "Done. Open http://localhost:13000 — the web map should show all three layers."
