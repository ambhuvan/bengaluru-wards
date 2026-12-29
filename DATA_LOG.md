# Data log

All files were downloaded on 29 December 2026. The checks below are from `outputs/data_check.csv`, written by `R/01_download_check.R`. Files in `data/raw` are never edited.

## 1. Old wards: `BBMP_oldWards.geojson`
- Source: https://raw.githubusercontent.com/datameet/Municipal_Spatial_Data/master/Bangalore/BBMP_oldWards.geojson
- Page: https://github.com/datameet/Municipal_Spatial_Data (folder Bangalore). Downloaded by script.
- Licence: Creative Commons Attribution-ShareAlike 2.5 India, as stated in the folder's Readme.md.
- 198 rows, 14 columns, WGS 84 longitude and latitude (CRS84 in the file).
- SHA-256: `06263e1a1e72fc58844a635c0b95e490962321e8489b476f2379771ce5128633`
- No invalid shapes, duplicate numbers, duplicate names or missing values. Total area 711.59 km².
- Problem: the `POP_TOTAL` column adds up to 5,840,155, not the Census 2011 total. It is probably from the 2001 census, but the file does not say. Not used.
- Problem: `AREA_SQ_KM` is 34,535 for ward 164. Areas were measured from the shapes instead.
- The other file in that folder, `BBMP.geojson`, has 243 wards from 2022 and is not the right one.

## 2. New wards with population: `gba-369-wards-december-2025.kml`
- Source: https://data.opencity.in/dataset/863209cb-4ced-4f51-b5c5-156939c50922/resource/9013d656-8051-4e2d-9648-46efd0d86d3d/download/gba-369-wards-december-2025.kml
- Page: https://data.opencity.in/dataset/gba-wards-delimitation-2025
- Downloaded by hand in a browser on 29 December 2026. The site refused downloads by script (HTTP 403).
- Licence: "Other (Public Domain)", as listed by OpenCity on the file's page: https://data.opencity.in/dataset/gba-wards-delimitation-2025/resource/9013d656-8051-4e2d-9648-46efd0d86d3d. Read by the project owner in a browser, because the site refuses scripts.
- 369 rows, 29 columns, WGS 84 (EPSG:4326).
- SHA-256: `b61575248b0492a65d7fb06773c11a21b0e46539f4dff46f1b3021894c146c28`
- 8 invalid shapes in the file's own coordinates, fixed in Stage 2. No missing values in the fields used. No duplicate names. Total area 717.21 km².
- 72 ward numbers are used in more than one corporation. Corporation plus number is unique.
- Population (`TOT_P`) adds up to 8,402,887.
- `low_range` and `high_range` hold one pair of values per corporation. 367 of 369 wards fall inside them. They look like the size limits used to draw the wards, but the file does not explain them.
- `SC_P` adds up to 957,269 and `ST_P` to 154,172. The census file has 960,327 and 154,938.
- In 125 wards, male plus female does not equal the total. The largest gap is 3,896. `TOT_P` was used as published.

## 3. Census 2011 by old ward: `83390055-d933-420f-82b7-608e139336c2.csv`
- Source: https://data.opencity.in/dataset/023a1c0c-1901-4eb1-b1bf-66a900485099/resource/269cdf01-dae5-4736-8f4d-72a8e57fa3a9/download/83390055-d933-420f-82b7-608e139336c2.csv
- Page: https://data.opencity.in/dataset/bengaluru-census-2011
- Downloaded by hand in a browser on 29 December 2026, for the same reason.
- Licence: "Other (Public Domain)", as listed by OpenCity on the file's page: https://data.opencity.in/dataset/bengaluru-census-2011/resource/269cdf01-dae5-4736-8f4d-72a8e57fa3a9. Read by the project owner in a browser.
- 198 rows, 12 columns, no CRS (a table).
- SHA-256: `06a1b1d6c4641c79373fa29c812f7e0746e626bd8b7c0249c97dc7ac7b1e0116`
- No duplicate numbers, duplicate names or missing values. Population adds up to 8,443,675.

## 4. Land cover: `worldcover_2021_v200_bengaluru_window.tif`
- Source: https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_N12E075_Map.tif
- Only the window 77.44 to 77.80 E, 12.81 to 13.16 N was read, by script.
- Licence: CC BY 4.0. Credit: © ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium.
- 4,200 rows, 4,320 columns, 1 band, EPSG:4326. Classes found: 10, 20, 30, 40, 50, 60, 80, 90.
- SHA-256: `3e8b3886eea5aa278849ea431be6b6b1381b50d7b4fcbef11b01d916306d5f61`. If the file is downloaded again, the hash may change with the GDAL version even though the pixels are the same.

## Comparing the files
- **Population:** the new ward total is 40,788 lower than the census total, or 0.48%. They are close enough to be the same census, so Stage 4 compares raw counts. The reason for the gap is not known.
- **Area:** 8.28 km² of old ward land is outside the new wards, and 13.9 km² of new ward land is outside the old wards. One patch of 8.8 km² in the south, in Talagattapura (South-052), makes up most of the second figure.

## Web page library
Leaflet 1.9.4 from https://unpkg.com/leaflet@1.9.4/, BSD 2-Clause licence, copied to `docs/vendor`. The background map tiles are from OpenStreetMap.
