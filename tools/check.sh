#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# tools/check.sh — is my workshop stack ready?
# Prints one line per check: ✓ (ok) or ✗ (with what to do next).
#
# Run it from the workshop folder (same command on Windows, macOS, Linux):
#   docker compose run --rm check
#
# It runs inside a small container on the workshop network, so it reaches
# the services by name (postgis, geoserver, pgadmin, nginx).
# ─────────────────────────────────────────────────────────────────────────────
FAILED=0
pass() { printf '  \342\234\223 %s\n' "$1"; }
fail() { printf '  \342\234\227 %s\n      \342\206\222 %s\n' "$1" "$2"; FAILED=1; }

# http <host> <port> <path> — prints the response (status line + body).
# Uses bash's built-in /dev/tcp so the container needs no curl.
http() {
  { exec 3<>"/dev/tcp/$1/$2"; } 2>/dev/null || return 1
  printf 'GET %s HTTP/1.0\r\nHost: %s\r\n\r\n' "$3" "$1" >&3
  timeout 20 cat <&3
  exec 3<&-
}
status() { http "$@" | head -1 | cut -d' ' -f2; }

sql() { psql -Atqc "$1" 2>/dev/null; }

echo ""
echo "Workshop stack check"
echo ""

# 1. Database reachable
if sql "select 1" | grep -q 1; then
  pass "PostGIS is running"
else
  fail "PostGIS is not reachable" "run: docker compose up -d   then wait a minute"
fi

# 2. Data loaded + analysis finished
read -r parks services zones < <(sql "select (select count(*) from workshop.parks),
  (select count(*) from workshop.services),
  (select count(*) from workshop.liveability_hotspots)" | tr '|' ' ')
if [ "${zones:-0}" = 3 ]; then
  pass "Data loaded: ${parks} parks, ${services} services, 3 liveability zones"
else
  fail "Analysis has not finished" "wait a minute, then see: docker compose logs --tail 20 analysis"
fi

# 3. Web pages answer
code=$(status pgadmin 80 /)
case "$code" in 2*|3*) pass "pgAdmin    http://localhost:15050" ;;
  *) fail "pgAdmin is not answering yet" "it takes ~1 minute on first start; run this check again" ;; esac

caps=$(http geoserver 8080 '/geoserver/ows?service=WMS&request=GetCapabilities')
if echo "$caps" | grep -q WMS_Capabilities; then
  pass "GeoServer  http://localhost:18080/geoserver"
else
  fail "GeoServer is not answering yet" "it takes 1–2 minutes to start; run this check again"
fi

code=$(status nginx 80 /)
case "$code" in 2*) pass "Web map    http://localhost:13000" ;;
  *) fail "Web map is not answering" "it starts after GeoServer; run this check again" ;; esac

# 4. Block 3 done? (only informative — before Block 3 this is expected)
[ -z "$caps" ] && { echo ""; echo "Not ready yet — see the arrows above."; exit 1; }
missing=""
for layer in parks services liveability_hotspots; do
  echo "$caps" | grep -q "<Name>workshop:$layer</Name>" || missing="$missing $layer"
done
if [ -z "$missing" ]; then
  pass "GeoServer layers published (Block 3 done)"
else
  printf '  \342\200\242 GeoServer layers not published yet:%s\n' "$missing"
  printf '      \342\206\222 that is expected before Block 3. To catch up:\n'
  printf '        docker compose exec geoserver bash /workshop/publish.sh\n'
fi

echo ""
if [ "$FAILED" = 0 ]; then echo "Ready."; else echo "Not ready yet — see the arrows above."; fi
exit "$FAILED"
