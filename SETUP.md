# Pre-workshop setup
## "Is Timișoara a Liveable City?" — FOSS4G Europe 2026

The setup steps are in the workbook, **chapter 0**:
**https://quarticles.github.io/geostack-workshop/#ch0**

Please do them **at home**: they download about 2 GB.

Short version, if you already know Docker:

```bash
git clone https://github.com/quarticles/geostack-workshop.git
cd geostack-workshop
docker compose up -d
docker compose run --rm check     # ends with "Ready."
```

Also install [QGIS](https://qgis.org/download/) (Long Term Release).
