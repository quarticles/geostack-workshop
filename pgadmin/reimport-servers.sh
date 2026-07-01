#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# pgadmin/reimport-servers.sh
# Wraps the official pgAdmin entrypoint to force a fresh servers.json import
# on every container start.
#
# pgAdmin's own /entrypoint.sh only imports servers.json once — guarded by
# `if [ ! -f pgadmin4.db ]`. Any volume created before a servers.json fix (or
# from an earlier failed attempt) keeps its stale, possibly-broken server
# config forever, since restarting the container never re-imports. Re-running
# the import here with --replace on every start keeps the server config
# (including the pgpass PassFile path) always in sync with the repo.
# ─────────────────────────────────────────────────────────────────────────────
set -e

if [ -f /var/lib/pgadmin/pgadmin4.db ] && [ -f /pgadmin4/servers.json ]; then
  echo "[reimport-servers] Re-importing servers.json..."
  (cd /pgadmin4 && /venv/bin/python3 setup.py load-servers /pgadmin4/servers.json --replace)
fi

exec /entrypoint.sh
