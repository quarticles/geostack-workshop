# The Geospatial Stack
## "Is Timișoara a Liveable City?" — FOSS4G Europe 2026 · Quarticle

A 90-minute hands-on workshop using PostGIS, QGIS, GeoServer, and Leaflet to analyse urban liveability from OpenStreetMap data.

- **Student handbook:** `docs/handbook.html`
- **Presenter notes:** `docs/presenter-notes.html`
- **Pre-workshop setup:** `SETUP.md`

---

## Stack

| Service   | Image                                  | URL / Port                           |
|-----------|----------------------------------------|--------------------------------------|
| PostGIS   | imresamu/postgis:17-3.6-bookworm       | localhost:15432                      |
| pgAdmin   | dpage/pgadmin4:9.19                    | http://localhost:15050               |
| GeoServer | docker.osgeo.org/geoserver:2.28.2      | http://localhost:18080/geoserver     |
| GDAL      | ghcr.io/osgeo/gdal:ubuntu-small-3.13.1 | loads the OSM data, then exits       |
| analysis  | imresamu/postgis:17-3.6-bookworm       | runs the SQL analysis, then exits    |
| nginx     | nginx:1.31.10-alpine                   | http://localhost:13000               |

Credentials — pgAdmin: `workshop@foss4g.eu` / `workshop` · GeoServer: `admin` / `geoserver` · PostGIS: `geouser` / `geopass`

---

## The OSM data (instructor)

The workshop ships its data: `data/timisoara.osm.pbf`, a ~3 MB OpenStreetMap
extract of Timișoara. No internet is needed at startup, so the public Overpass
API can't rate-limit the room.

To rebuild it with fresher data (needs [osmium](https://osmcode.org/osmium-tool/)):

```bash
curl -LO https://download.geofabrik.de/europe/romania-latest.osm.pbf
osmium extract -b 21.17,45.71,21.30,45.80 -s smart -S types=multipolygon \
  -f pbf,add_metadata=false -o data/timisoara.osm.pbf romania-latest.osm.pbf
```

`-s smart` keeps complete outlines for parks that cross the bounding box edge.

Data © OpenStreetMap contributors, available under the [ODbL](https://opendatacommons.org/licenses/odbl/).

## Block 3 catch-up

If a student falls behind in GeoServer, one command does every Block 3 step:

```bash
docker compose exec geoserver bash /workshop/publish.sh
```

---

## Repository structure

```
geostack/
├── docker-compose.yml
├── README.md                   ← this file
├── SETUP.md                    ← student pre-workshop checklist
│
├── data/
│   └── timisoara.osm.pbf       ← OSM extract, loaded at startup
│
├── init/                       ← auto-run by PostGIS on first start
│   ├── 01_setup.sql
│   └── 02_views.sql
│
├── gdal/
│   ├── load.sh
│   └── osmconf.ini
│
├── sql/
│   ├── explore.sql             ← Block 1 student queries
│   └── analysis.sql            ← liveability analysis (auto-run by "analysis")
│
├── web/
│   └── index.html              ← Leaflet web map (Block 4)
│
├── geoserver/
│   ├── publish.sh              ← Block 3 catch-up (one command)
│   └── styles/
│       ├── parks.sld
│       ├── services.sld
│       └── hotspots.sld
│
├── pgadmin/
│   └── servers.json
│
└── docs/
    ├── handbook.html
    ├── presenter-notes.html
    ├── slides.html
    ├── resources.md
    └── .archive/
```

---

Code: MIT · Materials: CC BY 4.0 · © 2026 Quarticle
