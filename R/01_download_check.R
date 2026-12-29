# Stage 1. Download what can be downloaded, then check every raw file.
# Writes outputs/data_check.csv. Raw files that already exist are not touched.
source("R/00_setup.R")

URLS <- c(
  old = "https://raw.githubusercontent.com/datameet/Municipal_Spatial_Data/master/Bangalore/BBMP_oldWards.geojson",
  cover = "https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_N12E075_Map.tif")

for (k in c("new", "census")) if (!file.exists(RAW[[k]]))
  stop(RAW[[k]], " is missing. Download it by hand, see DATA_LOG.md.")

if (!file.exists(RAW$old)) {
  tmp <- paste0(RAW$old, ".part")
  for (i in 1:3) if (tryCatch(download.file(URLS["old"], tmp, quiet = TRUE, mode = "wb") == 0,
                              error = function(e) FALSE)) break
  stopifnot(file.exists(tmp)); file.rename(tmp, RAW$old)
}
if (!file.exists(RAW$cover)) {
  # Read only the Bengaluru window of the 3 x 3 degree tile.
  setGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN", "EMPTY_DIR")
  tile <- rast(paste0("/vsicurl/", URLS["cover"]))
  writeRaster(crop(tile, ext(77.44, 77.80, 12.81, 13.16)), RAW$cover,
              datatype = "INT1U", gdal = "COMPRESS=DEFLATE")
}

old <- st_read(RAW$old, quiet = TRUE); new <- read_new_wards(RAW$new)
cen <- read_census(RAW$census); cov <- rast(RAW$cover)
new_p <- as.numeric(new$TOT_P)
new_key <- paste(new$Corporation, new$ward_id)
old_m <- st_make_valid(st_transform(old, CRS_M)); new_m <- st_make_valid(st_transform(new, CRS_M))
uo <- st_union(old_m); un <- st_union(new_m)
sex_gap <- abs(as.numeric(new$TOT_M) + as.numeric(new$TOT_F) - new_p)

chk <- function(item, value) data.frame(check = item, value = as.character(value))
res <- bind_rows(
  chk("old wards: rows", nrow(old)), chk("old wards: columns", ncol(old) - 1),
  chk("old wards: CRS", st_crs(old)$input),
  chk("old wards: invalid shapes", sum(!st_is_valid(old))),
  chk("old wards: duplicate numbers", sum(duplicated(old$WARD_NO))),
  chk("old wards: duplicate names", sum(duplicated(old$WARD_NAME))),
  chk("old wards: missing values", sum(is.na(st_drop_geometry(old)))),
  chk("old wards: area km2", round(sum(km2(old_m)), 2)),
  chk("old wards: POP_TOTAL column sum (not used)", sum(old$POP_TOTAL)),
  chk("new wards: rows", nrow(new)),
  chk("new wards: columns", length(grep("<SimpleField ", readLines(RAW$new, warn = FALSE)))),
  chk("new wards: CRS", st_crs(new)$input),
  chk("new wards: invalid shapes", sum(!st_is_valid(new))),
  chk("new wards: ward numbers used more than once across the city", sum(table(new$ward_id) > 1)),
  chk("new wards: duplicate corporation + number", sum(duplicated(new_key))),
  chk("new wards: duplicate names", sum(duplicated(new$ward_name))),
  chk("new wards: missing values in fields used", sum(is.na(st_drop_geometry(new)) | st_drop_geometry(new) == "")),
  chk("new wards: male + female differs from total", sum(sex_gap > 0)),
  chk("new wards: largest male + female gap", max(sex_gap)),
  chk("new wards: inside the low_range to high_range of their corporation",
      sum(new_p >= as.numeric(new$low_range) & new_p <= as.numeric(new$high_range))),
  chk("SC population, new wards and census", paste(sum(as.numeric(new$SC_P)), sum(cen$`SC Population`))),
  chk("ST population, new wards and census", paste(sum(as.numeric(new$ST_P)), sum(cen$`ST Population`))),
  chk("new wards: area km2", round(sum(km2(new_m)), 2)),
  chk("new wards: population", sum(new_p)),
  chk("census: rows", nrow(cen)), chk("census: columns", ncol(cen)),
  chk("census: duplicate numbers", sum(duplicated(cen$`Ward Num`))),
  chk("census: duplicate names", sum(duplicated(cen$`Ward Name`))),
  chk("census: missing values", sum(is.na(cen) | cen == "")),
  chk("census: population", sum(cen$Population)),
  chk("population gap, new minus census", sum(new_p) - sum(cen$Population)),
  chk("population gap, percent of census", round(100 * (sum(new_p) / sum(cen$Population) - 1), 2)),
  chk("old land outside new wards km2", round(km2(st_difference(uo, un)), 2)),
  chk("new land outside old wards km2", round(km2(st_difference(un, uo)), 2)),
  chk("land cover: rows", nrow(cov)), chk("land cover: columns", ncol(cov)),
  chk("land cover: CRS", paste0("EPSG:", crs(cov, describe = TRUE)$code)),
  chk("land cover: classes", paste(freq(cov)$value, collapse = " ")))
for (f in RAW) res <- bind_rows(res, chk(paste("sha256", basename(f)), as.character(
  sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE)))))
write.csv(res, "outputs/data_check.csv", row.names = FALSE)
stopifnot(nrow(old) == 198, nrow(new) == 369, nrow(cen) == 198)
print(res, right = FALSE)
