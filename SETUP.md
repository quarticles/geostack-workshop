# Pre-Workshop Setup
## "Is Timișoara a Liveable City?" — The Geospatial Stack
### FOSS4G Europe 2026 · Timișoara, Romania

Please complete steps 1–3 **before you arrive at the workshop**.
They require an internet connection and about 2 GB of disk space.

Questions? **ionut.ungurianu@quarticle.ro**

---

## 1. Install Docker Desktop

Docker runs the entire workshop stack (PostGIS, GeoServer, pgAdmin, web map) with a single command — no individual installs needed.

| OS | Link |
|----|------|
| Windows / macOS | https://www.docker.com/products/docker-desktop |
| Linux | https://docs.docker.com/engine/install/ |

**Minimum requirements:** 8 GB RAM · 10 GB free disk space

After installing, open a terminal and verify both commands print a version number:

```
docker --version
docker compose version
```

---

## 2. Install QGIS (Long Term Release)

Download the **LTR** (Long Term Release) — the most stable version.

**https://qgis.org/download/** → select *Long Term Release (LTR)*

> **macOS:** After downloading, right-click QGIS.app → Open → Open Anyway to bypass Gatekeeper on first launch.

Open QGIS once to confirm it starts correctly.

Then install the **QuickMapServices** plugin for background basemaps:
*Plugins → Manage and Install Plugins → search "QuickMapServices" → Install*

---

## 3. Pull the Docker images

These images total around 2 GB. Downloading them at home means you can work even if conference Wi-Fi is slow.

On conference Wi-Fi this download can take more than 30 minutes, so please do it at home.

Open a terminal and run all six commands:

```
docker pull imresamu/postgis:17-3.6-bookworm
docker pull dpage/pgadmin4:9.19
docker pull docker.osgeo.org/geoserver:2.28.2
docker pull ghcr.io/osgeo/gdal:ubuntu-small-3.13.1
docker pull nginx:1.31.10-alpine
docker pull alpine:3.20
```

You can confirm the images are ready with:
```
docker images
```

---

## 4. Get the workshop folder and test it

Download the workshop folder — either way works:

- **With git:** `git clone https://github.com/quarticles/geostack-workshop.git`
- **Without git:** open https://github.com/quarticles/geostack-workshop → *Code* → *Download ZIP*, then unzip it.

Open a terminal **inside the `geostack-workshop` folder** and run:

```
docker compose up -d
```

> **Windows:** open **PowerShell** or **Windows Terminal** (right-click inside the `geostack-workshop` folder → *Open in Terminal*). Avoid the old Command Prompt — some commands behave differently there.

Each launch loads the Timișoara map data (shipped in the `data/` folder, no internet needed) and runs the liveability analysis automatically. **Wait 1–2 minutes**, then run the check:

```
docker compose run --rm check
```

You should see a ✓ line per service and `Ready.` at the end. If a line shows ✗, the arrow under it says what to do. The line *"GeoServer layers not published yet"* is expected — you publish them in Block 3.

### Open the three web pages

| Service | URL | Login |
|---------|-----|-------|
| Web Map | http://localhost:13000 | none |
| pgAdmin | http://localhost:15050 | none — opens straight away |
| GeoServer | http://localhost:18080/geoserver | `admin` / `geoserver` |

**pgAdmin** is pre-configured: in the left panel, *Servers → Workshop → geoworkshop (PostGIS)* is already connected to the database.

The web map shows only the basemap until you publish the layers in Block 3 — that's expected.

If all three pages load — you're ready. See you in Timișoara!

### PostGIS connection details (you'll need these in Block 2 · QGIS)

Keep these handy for the workshop:

| Parameter | Value |
|-----------|-------|
| Host | `localhost` |
| Port | `15432` |
| Database | `geoworkshop` |
| Schema | `workshop` |
| Username | `geouser` |
| Password | `geopass` |

---

## On the day

- [ ] Laptop fully charged + charger packed
- [ ] Docker Desktop installed and running
- [ ] QGIS (LTR) installed and tested
- [ ] Docker images pulled (step 3 above)
- [ ] Workshop folder `geostack-workshop` on your machine, `docker compose run --rm check` says `Ready.`

---

*© 2026 Quarticle · quarticle.ch · Materials: CC BY 4.0*
