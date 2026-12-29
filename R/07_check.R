# Stage 9. Check outputs, and check that numbers in the text match outputs.
source("R/00_setup.R")
ok <- function(what, test) { cat(if (isTRUE(test)) "PASS " else "FAIL ", what, "\n"); isTRUE(test) }
cw <- read.csv("outputs/crosswalk_198_to_369.csv"); est <- read.csv("outputs/ward_estimates.csv")
acc <- read.csv("outputs/accuracy_summary.csv"); cmp <- read.csv("outputs/method_comparison.csv")
cen <- read_census(RAW$census)
sa <- tapply(cw$weight_area, cw$old_id, sum); sb <- tapply(cw$weight_built, cw$old_id, sum)
gp <- "outputs/bengaluru_wards.gpkg"
r <- c(ok("198 old wards in crosswalk", length(sa) == 198),
  ok("369 new wards in crosswalk", length(unique(cw$new_id)) == 369),
  ok("area shares add up to 1", all(abs(sa - 1) < 1e-9)), ok("built-up shares add up to 1", all(abs(sb - 1) < 1e-9)),
  ok("no negative shares", all(cw$weight_area >= 0, cw$weight_built >= 0)),
  ok("population kept, area", abs(sum(est$est_area) - sum(cen$Population)) < 200),
  ok("population kept, built-up", abs(sum(est$est_built) - sum(cen$Population)) < 200),
  ok("median error recomputed", abs(median(abs(100 * (est$est_built / est$pop_official - 1))) - acc$median_ape[2]) < 0.01),
  ok("GeoPackage layers", setequal(st_layers(gp)$name, c("old_wards", "new_wards", "indicators", "errors"))),
  ok("GeoPackage shapes valid", all(st_is_valid(st_read(gp, "errors", quiet = TRUE)))),
  ok("web map has 369 polygon wards", { t <- paste(readLines("docs/wards.js", warn = FALSE), collapse = "")
    lengths(regmatches(t, gregexpr('"type": "(Multi)?Polygon"', t))) == 369 && !grepl("GeometryCollection|LineString", t) }),
  ok("web map under 2 MB", file.size("docs/wards.js") < 2e6),
  ok("web crosswalk is the same file", tools::md5sum("docs/crosswalk_198_to_369.csv")[[1]] == tools::md5sum("outputs/crosswalk_198_to_369.csv")[[1]]))
p1 <- function(v) sprintf("%.1f%%", v); big <- function(v) format(v, big.mark = ",", trim = TRUE)
g <- function(k) cmp$value[cmp$measure == k]
oc <- read.csv("outputs/other_counts_test.csv"); ind <- read.csv("outputs/ward_indicators.csv")
wr <- read.csv("outputs/worst_10_wards.csv"); sz <- read.csv("outputs/error_by_ward_size.csv")
al <- read.csv("outputs/alignment_check.csv")
o <- function(k, m) p1(oc$median_ape[oc$count == k & oc$method == m])
md <- p1(acc$median_ape); mn <- p1(acc$mean_ape); wins <- paste(g("built-up better, wards"), "of 369")
rng <- paste(sprintf("%.1f", g("fall in median error, low 95")), c("to", "and"), sprintf("%.1f", g("fall in median error, high 95")))
sc <- c(o("SC", "built_up"), o("SC", "same_average_everywhere")); st <- c(o("ST", "built_up"), o("ST", "same_average_everywhere"))
s20 <- with(al, pct_within_10m[abs(east_m) + abs(north_m) == 20 & (east_m == 0 | north_m == 0)])
z0 <- p1(al$pct_within_10m[al$east_m == 0 & al$north_m == 0])
r <- c(r, ok("maps line up best with no shift", al$pct_within_10m[al$east_m == 0 & al$north_m == 0] == max(al$pct_within_10m)))
# Whole table rows are checked, so a number in the wrong row fails.
need <- list(
  "README.md" = c(paste0("| Plain area | ", md[1], " | ", mn[1], " |"), paste0("| Built-up land | ", md[2], " | ", mn[2], " |"),
    paste0("same average for every ward | ", md[3], " | ", mn[3], " |"), paste0("corporation | ", md[4], " | ", mn[4], " |"),
    wins, paste(sc, collapse = " against "), paste(st, collapse = " against "),
    paste(big(min(est$pop_official)), "to", big(max(est$pop_official))),
  "docs/index.html" = c(paste0("<td>Plain area</td><td>", md[1]), paste0("<td>Built-up land</td><td>", md[2]),
    paste0("<td>Same average for every ward</td><td>", md[3])),
  "DECISIONS.md" = c(rng[1], z0, paste(p1(min(s20)), "and", p1(max(s20)))),
  "EMAIL_LINE.md" = c(paste("from", md[1], "to", md[2]), md[3]),
  "START_HERE.md" = c(md[1:3], wins, paste(sc, collapse = " against "), paste(st, collapse = " against ")),
  "LEARN.md" = c(paste("from", md[1], "to", md[2]), rng[2], sc, paste0(max(ind$tree_pct), "%")),
  "INTERVIEW.md" = c(paste("from", md[1], "to", md[2]), md[3], wins, rng[2], sc, st, z0,
    big(wr$people_per_built_km2[1]), big(wr$sister_wards_median[1]),
    paste0(round(sz$median_error_built[4]), "% too high"), paste0(-round(sz$median_error_built[1]), "% too low")))
for (f in names(need)) if (file.exists(f)) {
  t <- paste(readLines(f, warn = FALSE), collapse = " ")
  for (n in unique(need[[f]])) r <- c(r, ok(paste(f, "contains", n), grepl(n, t, fixed = TRUE)))
}
for (f in c(list.files(".", "\\.md$"), "docs/index.html")) if (file.exists(f))
  r <- c(r, ok(paste(f, "has no em dash"), !any(grepl("\u2014", readLines(f, warn = FALSE, encoding = "UTF-8")))))
if (!all(r)) stop(sum(!r), " check(s) failed")
cat("All", length(r), "checks passed\n")
