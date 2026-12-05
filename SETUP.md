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

## 4. Test your setup (once you have the workshop folder)

You will receive the `geostack/` workshop folder via USB stick or download link at the start of the workshop (or in advance if shared beforehand).

Once you have it, open a terminal **inside the `geostack/` folder** and run:

```
docker compose up -d
```

> **Windows:** open **PowerShell** or **Windows Terminal** (right-click inside the `geostack/` folder → *Open in Terminal*). Avoid the old Command Prompt — some commands behave differently there.

Each launch loads the Timișoara map data (shipped in the `data/` folder, no internet needed) and runs the liveability analysis automatically. **Wait 1–2 minutes**, then confirm the analysis completed:

```
docker compose logs --tail 5 analysis
```

You should see `ANALYSIS COMPLETE` at the end. This command works on Windows, macOS, and Linux.

### Verify all three services are running

Open these URLs in your browser:

| Service | URL | Username | Password |
|---------|-----|----------|----------|
| Web Map | http://localhost:13000 | — | — |
| pgAdmin | http://localhost:15050 | `workshop@foss4g.eu` | `workshop` |
| GeoServer | http://localhost:18080/geoserver | `admin` | `geoserver` |

**pgAdmin** is pre-configured — once you log in, the PostGIS database connection is already set up. No manual configuration needed.

If all three URLs load — you're ready. See you in Timișoara!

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
- [ ] Workshop folder `geostack/` on your machine

---

*© 2026 Quarticle · quarticle.ch · Materials: CC BY 4.0*
