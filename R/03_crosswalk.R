# Stage 3. Overlap old and new wards and turn overlaps into weights.
source("R/00_setup.R")
old <- st_read("data/clean/wards.gpkg", "old_wards", quiet = TRUE)
new <- st_read("data/clean/wards.gpkg", "new_wards", quiet = TRUE)
built <- rast("data/clean/worldcover_32643.tif") == 50

ov <- suppressWarnings(st_intersection(
  mutate(old, old_area = as.numeric(st_area(old)))[c("old_id", "old_area")],
  mutate(new, new_area = as.numeric(st_area(new)))[c("new_id", "new_area")]))
ov <- ov[st_dimension(ov) == 2, ]
ov <- suppressWarnings(st_collection_extract(ov, "POLYGON")) |>
  group_by(old_id, new_id, old_area, new_area) |> summarise() |> ungroup()
ov$overlap_m2 <- as.numeric(st_area(ov))
# Each 10 m cell is 100 m2. Cells on an edge count by the part inside.
ov$built_m2 <- exact_extract(built, ov, "sum", progress = FALSE) * 100

x <- st_drop_geometry(ov) |>
  group_by(old_id) |>
  mutate(area_share = overlap_m2 / old_area, built_share = built_m2 / sum(built_m2)) |>
  ungroup() |> mutate(new_share = overlap_m2 / new_area)
stopifnot(!anyNA(x$built_share))

# A sliver is under the cut-off for BOTH wards. A small piece of a big old ward
# that is a real part of a small new ward is kept.
weights_at <- function(x, cut) x |>
  filter(!(area_share < cut & new_share < cut)) |>
  group_by(old_id) |>
  mutate(weight_area = overlap_m2 / sum(overlap_m2), weight_built = built_m2 / sum(built_m2)) |>
  ungroup()
cw <- weights_at(x, SLIVER)

sums <- cw |> group_by(old_id) |> summarise(a = sum(weight_area), b = sum(weight_built))
stopifnot(nrow(sums) == 198, all(abs(sums$a - 1) < 1e-9), all(abs(sums$b - 1) < 1e-9),
          n_distinct(cw$new_id) == 369)

nm <- function(d, id, p) setNames(st_drop_geometry(d)[c(id, "ward_name")], c(id, p))
out <- cw |> left_join(nm(old, "old_id", "old_name"), by = "old_id") |>
  left_join(nm(new, "new_id", "new_name"), by = "new_id") |>
  transmute(old_id, old_name, new_id, new_name, overlap_m2 = round(overlap_m2, 1),
            built_m2 = round(built_m2, 1), area_share, built_share, weight_area, weight_built) |>
  arrange(old_id, desc(weight_area))
write.csv(out, "outputs/crosswalk_198_to_369.csv", row.names = FALSE)
saveRDS(x, "data/clean/overlaps_all.rds")

dropped <- anti_join(x, cw, by = c("old_id", "new_id"))
write.csv(data.frame(
  measure = c("overlaps found", "overlaps kept", "slivers dropped", "area of slivers km2",
              "largest sliver m2", "slivers as percent of overlap area"),
  value = c(nrow(x), nrow(cw), nrow(dropped), round(sum(dropped$overlap_m2) / 1e6, 3),
            round(max(dropped$overlap_m2)), round(100 * sum(dropped$overlap_m2) / sum(x$overlap_m2), 3))),
  "outputs/crosswalk_summary.csv", row.names = FALSE)
print(read.csv("outputs/crosswalk_summary.csv"))

# Are the two maps shifted against each other? Many old ward lines were reused in
# the new map. Put a point every 50 m on the old lines, slide the points, and count
# how many lie within 10 m of a new line. This only reports, it moves nothing.
lines <- function(d) st_cast(st_boundary(st_geometry(d)), "MULTILINESTRING")
near_new <- st_union(st_buffer(lines(new), 10))
pts <- st_line_sample(st_cast(lines(old), "LINESTRING"), density = 1 / 50)
xy <- st_coordinates(pts[!st_is_empty(pts)])[, 1:2]
pts <- st_as_sf(as.data.frame(xy), coords = c("X", "Y"), crs = CRS_M)$geometry
sh <- expand.grid(east_m = c(-40, -20, -10, 0, 10, 20, 40), north_m = c(-40, -20, -10, 0, 10, 20, 40))
sh$pct_within_10m <- mapply(function(a, b) round(100 * mean(lengths(
  st_intersects(st_set_crs(pts + c(a, b), CRS_M), near_new)) > 0), 1), sh$east_m, sh$north_m)
sh <- arrange(sh, desc(pct_within_10m))
write.csv(sh, "outputs/alignment_check.csv", row.names = FALSE)
print(head(sh, 6)); print(filter(sh, abs(east_m) == 20 | abs(north_m) == 20) |> head(3))
