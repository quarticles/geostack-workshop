# The Geospatial Stack
## "Is Timișoara a Liveable City?" — FOSS4G Europe 2026 · Quarticle

A 90-minute hands-on workshop: analyse urban liveability in Timișoara from
OpenStreetMap data with PostGIS, QGIS, GeoServer and Leaflet.

| You are… | Start here |
|---|---|
| A participant, before the workshop | [`SETUP.md`](SETUP.md) — install, pull images, test |
| A participant, during the workshop | [`docs/handbook.html`](docs/handbook.html) — the four blocks, step by step |
| The instructor | this file |

## Quick start

```bash
git clone https://github.com/quarticles/geostack-workshop.git
cd geostack-workshop
docker compose up -d
docker compose run --rm check     # one ✓ line per service, then "Ready."
```

No internet is needed after the images are pulled: the OSM data ships in `data/`.

## Stack

| Service   | Image                                  | URL / Port                        | Login |
|-----------|----------------------------------------|-----------------------------------|-------|
| PostGIS   | imresamu/postgis:17-3.6-bookworm       | localhost:15432                   | `geouser` / `geopass`, db `geoworkshop` |
| pgAdmin   | dpage/pgadmin4:9.19                    | http://localhost:15050            | none — opens straight away |
| GeoServer | docker.osgeo.org/geoserver:2.28.2      | http://localhost:18080/geoserver  | `admin` / `geoserver` |
| Web map   | nginx:1.31.10-alpine                   | http://localhost:13000            | none |
| gdal      | ghcr.io/osgeo/gdal:ubuntu-small-3.13.1 | loads the OSM data, then exits    | |
| analysis  | imresamu/postgis:17-3.6-bookworm       | runs the SQL analysis, then exits | |
| check     | imresamu/postgis:17-3.6-bookworm       | on demand: `docker compose run --rm check` | |

`alpine:3.20` also runs once at startup to fix the pgAdmin password-file permissions.

## Instructor notes

**Block 3 catch-up.** If someone falls behind in GeoServer, one command does
every Block 3 step (workspace, store, styles, layers) so they can do Block 4:

```bash
docker compose exec geoserver bash /workshop/publish.sh
```

**Start over.** `docker compose down -v` wipes the database and GeoServer config;
`docker compose up -d` rebuilds everything in about a minute.

**The OSM data.** `data/timisoara.osm.pbf` is a ~3 MB extract cut from the
Geofabrik Romania file. To rebuild it with fresher data (needs
[osmium](https://osmcode.org/osmium-tool/)):

```bash
curl -LO https://download.geofabrik.de/europe/romania-latest.osm.pbf
osmium extract -b 21.17,45.71,21.30,45.80 -s smart -S types=multipolygon \
  -f pbf,add_metadata=false -o data/timisoara.osm.pbf romania-latest.osm.pbf
```

`-s smart` keeps complete outlines for parks that cross the bounding-box edge.

## Repository structure

```
geostack-workshop/
├── docker-compose.yml          ← the whole stack
├── SETUP.md                    ← participant pre-workshop checklist
├── data/timisoara.osm.pbf      ← OSM extract, loaded at startup
├── gdal/                       ← load.sh + osmconf.ini (OSM → PostGIS)
├── init/                       ← 01_setup.sql (first start), 02_views.sql (views)
├── sql/
│   ├── analysis.sql            ← liveability analysis (run automatically)
│   └── explore.sql             ← Block 1 queries
├── geoserver/
│   ├── styles/*.sld            ← parks, services, hotspots
│   └── publish.sh              ← Block 3 catch-up
├── web/index.html              ← Leaflet web map (Block 4)
├── pgadmin/                    ← pre-configured connection
├── tools/check.sh              ← "is my stack ready?"
└── docs/                       ← handbook + resources
```

---

Code: MIT · Materials: CC BY 4.0 · © 2026 Quarticle
Data © OpenStreetMap contributors, [ODbL](https://opendatacommons.org/licenses/odbl/).
