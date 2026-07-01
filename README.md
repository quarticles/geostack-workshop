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
| pgAdmin   | dpage/pgadmin4:latest                  | http://localhost:15050               |
| GeoServer | docker.osgeo.org/geoserver:2.28.2      | http://localhost:18080/geoserver     |
| GDAL      | ghcr.io/osgeo/gdal:ubuntu-small-3.13.1 | runs once at startup, then exits     |
| nginx     | nginx:alpine                           | http://localhost:13000               |

Credentials — pgAdmin: `workshop@foss4g.eu` / `workshop` · GeoServer: `admin` / `geoserver` · PostGIS: `geouser` / `geopass`

---

## Pre-load the OSM data (instructor — do this before the workshop)

Pre-baking `timisoara.osm` avoids Overpass rate-limiting when many students start the stack simultaneously.

```bash
# wget
wget -q "https://overpass-api.de/api/map?bbox=21.17,45.71,21.30,45.80" \
     -O data/timisoara.osm

# or curl (needs a User-Agent — Overpass rejects the default curl UA)
curl -L -A "workshop/1.0" \
     "https://overpass-api.de/api/map?bbox=21.17,45.71,21.30,45.80" \
     -o data/timisoara.osm
```

Place the file at `data/timisoara.osm`. The GDAL container picks it up automatically; if absent, it downloads at startup (internet required).

---

## Repository structure

```
geostack/
├── docker-compose.yml
├── README.md                   ← this file
├── SETUP.md                    ← student pre-workshop checklist
│
├── data/
│   └── timisoara.osm           ← place here before the workshop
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
│   └── analysis.sql            ← liveability analysis (auto-run)
│
├── web/
│   └── index.html              ← Leaflet web map (Block 4)
│
├── geoserver/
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
