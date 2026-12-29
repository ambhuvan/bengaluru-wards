# Shared settings and small helpers. Every other script sources this file.
# Run all scripts from the project folder.
suppressPackageStartupMessages({
  library(sf); library(terra); library(exactextractr)
  library(dplyr); library(ggplot2)
})
sf_use_s2(FALSE)
options(dplyr.summarise.inform = FALSE, scipen = 999)

CRS_M <- 32643          # UTM zone 43N, units are metres
SLIVER <- 0.01          # cut-off for tiny overlaps, see DECISIONS.md

CREDIT <- "Sources: new wards and Census 2011, OpenCity. Old wards, DataMeet (CC BY-SA 2.5 India). Land cover, © ESA WorldCover project 2021 /\nContains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium (CC BY 4.0)."

RAW <- list(
  old    = "data/raw/BBMP_oldWards.geojson",
  new    = "data/raw/gba-369-wards-december-2025.kml",
  census = "data/raw/83390055-d933-420f-82b7-608e139336c2.csv",
  cover  = "data/raw/worldcover_2021_v200_bengaluru_window.tif")

for (d in c("data/raw", "data/clean", "outputs", "docs"))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)

# The KML stores its fields in ExtendedData/SchemaData. The basic GDAL KML
# driver reads shapes but not those fields, so read them from the text.
# Placemark order is the same in both, and the count is checked.
read_new_wards <- function(path) {
  shapes <- st_zm(st_read(path, quiet = TRUE))
  txt <- paste(readLines(path, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  pm <- regmatches(txt, gregexpr("(?s)<Placemark.*?</Placemark>", txt, perl = TRUE))[[1]]
  stopifnot(length(pm) == nrow(shapes))
  field <- function(k) vapply(pm, function(p) {
    m <- regmatches(p, regexpr(paste0('(?s)(?<=SimpleData name="', k, '">).*?(?=</SimpleData>)'),
                               p, perl = TRUE))
    if (length(m)) trimws(gsub("&amp;", "&", m, fixed = TRUE)) else NA_character_
  }, "", USE.NAMES = FALSE)
  keep <- c("Corporation", "ward_id", "ward_name", "ward_name_kn", "Assembly",
            "TOT_P", "TOT_M", "TOT_F", "SC_P", "ST_P", "low_range", "high_range")
  att <- as.data.frame(setNames(lapply(keep, field), keep))
  st_sf(att, geometry = st_geometry(shapes))
}

read_census <- function(path)
  read.csv(path, check.names = FALSE, strip.white = TRUE, fileEncoding = "UTF-8-BOM")

# Fix invalid shapes and keep only the polygon parts.
fix_shapes <- function(x) {
  x <- st_make_valid(x)
  if (any(st_geometry_type(x) == "GEOMETRYCOLLECTION")) x <- st_collection_extract(x, "POLYGON")
  st_cast(x, "MULTIPOLYGON")
}
km2 <- function(x) as.numeric(st_area(x)) / 1e6
