# Stage 7. Data files for the web page in docs/. The page itself is docs/index.html.
source("R/00_setup.R")
ind <- st_read("outputs/bengaluru_wards.gpkg", "indicators", quiet = TRUE)
est <- read.csv("outputs/ward_estimates.csv")
w <- ind |> left_join(select(est, new_id, est_area, est_built, err_area_pct, err_built_pct), by = "new_id") |>
  transmute(id = new_id, name = ward_name, pop = pop_official, ea = est_area, eb = est_built,
            xa = round(err_area_pct, 1), xb = round(err_built_pct, 1), tree = tree_pct,
            built = round(built_pct, 1), dens = density_per_km2) |>
  st_simplify(dTolerance = 5, preserveTopology = TRUE) |> st_transform(4326)
# Round to 5 decimals (about 1 m) here, then keep only the polygon parts, because
# rounding can turn a very thin corner into a stray line.
st_geometry(w) <- st_as_sfc(st_as_binary(st_set_precision(st_geometry(w), 1e5)), crs = 4326)
w <- fix_shapes(w)
stopifnot(nrow(w) == 369, all(st_geometry_type(w) == "MULTIPOLYGON"))
tmp <- tempfile(fileext = ".geojson")
st_write(w, tmp, "wards", quiet = TRUE)
writeLines(paste0("const WARDS = ", paste(readLines(tmp, warn = FALSE), collapse = ""), ";"), "docs/wards.js", useBytes = TRUE)
file.copy("outputs/crosswalk_198_to_369.csv", "docs/crosswalk_198_to_369.csv", overwrite = TRUE)
mb <- file.size("docs/wards.js") / 1e6; cat("docs/wards.js:", round(mb, 2), "MB\n"); stopifnot(mb < 2)
