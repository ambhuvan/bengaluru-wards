# Stage 2. Clean shapes, one CRS, unique IDs, census joined to old wards.
source("R/00_setup.R")

old_raw <- st_read(RAW$old, quiet = TRUE)
new_raw <- read_new_wards(RAW$new)
cen <- read_census(RAW$census)

new <- new_raw |> st_transform(CRS_M) |> fix_shapes() |>
  mutate(ward_no = as.integer(ward_id),
         new_id = sprintf("%s-%03d", Corporation, ward_no),
         pop_official = as.integer(as.numeric(TOT_P)),
         sc_official = as.integer(as.numeric(SC_P)), st_official = as.integer(as.numeric(ST_P))) |>
  select(new_id, corporation = Corporation, ward_no, ward_name, ward_name_kn,
         assembly = Assembly, pop_official, sc_official, st_official) |> arrange(new_id)
stopifnot(nrow(new) == 369, !anyDuplicated(new$new_id), all(st_is_valid(new)))

squash <- function(x) gsub("[^a-z0-9]", "", tolower(x))
old <- old_raw |> st_transform(CRS_M) |> fix_shapes() |>
  mutate(ward_no = as.integer(WARD_NO), old_id = sprintf("OLD-%03d", ward_no)) |>
  left_join(transmute(cen, ward_no = `Ward Num`, census_name = `Ward Name`,
                      pop_2011 = Population, sc_2011 = `SC Population`,
                      st_2011 = `ST Population`), by = "ward_no")
stopifnot(nrow(old) == 198, !anyDuplicated(old$old_id), !anyNA(old$pop_2011), all(st_is_valid(old)))

a <- km2(old)
row <- function(file, id, field, v1, v2, how)
  if (length(id)) data.frame(file, id, field, value_found = as.character(v1),
                             compared_with = as.character(v2), resolution = how)
i <- which(trimws(old$WARD_NAME) != trimws(old$census_name))
same <- squash(old$WARD_NAME[i]) == squash(old$census_name[i])
j <- which(abs(old$AREA_SQ_KM / a - 1) > 0.05)
nr <- st_drop_geometry(new_raw); s <- as.numeric(nr$TOT_M) + as.numeric(nr$TOT_F)
k <- which(s != as.numeric(nr$TOT_P))
mis <- bind_rows(
  row("census vs old wards", old$old_id[i], "ward name", old$WARD_NAME[i], old$census_name[i],
      ifelse(same, "Same name, only case or punctuation differs. Matched on ward number.",
             "Same ward number and nearly the same name. Matched on number, kept the boundary file name.")),
  row("old wards", old$old_id[j], "AREA_SQ_KM", old$AREA_SQ_KM[j], round(a[j], 3),
      "File area is more than 5 percent from the area of the shape. Used the area of the shape."),
  row("old wards", "all 198", "POP_TOTAL sum", sum(old$POP_TOTAL), sum(old$pop_2011),
      "File population does not match Census 2011. Used the Census 2011 CSV."),
  row("new wards", sprintf("%s-%03d", nr$Corporation[k], as.integer(nr$ward_id[k])),
      "male + female vs total", s[k], as.numeric(nr$TOT_P[k]),
      "The published parts do not add up to the published total. Used the total, TOT_P."))
write.csv(mis, "outputs/mismatches.csv", row.names = FALSE)

old <- old |> select(old_id, ward_no, ward_name = WARD_NAME, pop_2011, sc_2011, st_2011) |> arrange(old_id)
st_write(old, "data/clean/wards.gpkg", "old_wards", delete_dsn = TRUE, quiet = TRUE)
st_write(new, "data/clean/wards.gpkg", "new_wards", quiet = TRUE)

# Land cover on a 10 m grid in the same CRS. Nearest neighbour keeps class codes.
project(rast(RAW$cover), paste0("EPSG:", CRS_M), res = 10, method = "near",
        filename = "data/clean/worldcover_32643.tif", overwrite = TRUE,
        datatype = "INT1U", gdal = "COMPRESS=DEFLATE")
print(table(mis$file, mis$field))
