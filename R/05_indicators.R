# Stage 5. Indicators for each new ward and the final GeoPackage.
source("R/00_setup.R")
old <- st_read("data/clean/wards.gpkg", "old_wards", quiet = TRUE)
new <- st_read("data/clean/wards.gpkg", "new_wards", quiet = TRUE)
est <- read.csv("outputs/ward_estimates.csv")
lc <- rast("data/clean/worldcover_32643.tif")

pct <- function(code) 100 * exact_extract(lc == code, new, "mean", progress = FALSE)
ind <- new |> mutate(area_km2 = round(km2(new), 4),
  density_per_km2 = round(pop_official / km2(new)),
  built_pct = round(pct(50), 2), tree_pct = round(pct(10), 2)) |>
  select(new_id, corporation, ward_no, ward_name, pop_official, area_km2,
         density_per_km2, built_pct, tree_pct)
stopifnot(!anyNA(st_drop_geometry(ind)), all(ind$built_pct + ind$tree_pct <= 100.01))
err <- new |> select(new_id, corporation, ward_no, ward_name) |>
  left_join(select(est, new_id, pop_official, est_area, est_built, err_area_pct,
                   err_built_pct, old_cover_pct), by = "new_id")

out <- "outputs/bengaluru_wards.gpkg"
if (file.exists(out)) unlink(out)
st_write(mutate(old, area_km2 = round(km2(old), 4)), out, "old_wards", quiet = TRUE)
st_write(new, out, "new_wards", quiet = TRUE)
st_write(ind, out, "indicators", quiet = TRUE)
st_write(err, out, "errors", quiet = TRUE)
write.csv(st_drop_geometry(ind), "outputs/ward_indicators.csv", row.names = FALSE)
print(st_layers(out)); print(summary(st_drop_geometry(ind)[6:9]))
