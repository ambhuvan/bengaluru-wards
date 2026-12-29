# Stage 4. Estimate new ward population two ways and compare with official figures.
source("R/00_setup.R")
old <- st_read("data/clean/wards.gpkg", "old_wards", quiet = TRUE)
new <- st_read("data/clean/wards.gpkg", "new_wards", quiet = TRUE)
x <- readRDS("data/clean/overlaps_all.rds")
cw <- read.csv("outputs/crosswalk_198_to_369.csv")
pop <- st_drop_geometry(old)[c("old_id", "pop_2011")]
off <- st_drop_geometry(new)[c("new_id", "corporation", "assembly", "ward_name", "pop_official")]

estimate <- function(w) off |> left_join(
  w |> left_join(pop, by = "old_id") |> group_by(new_id) |>
    summarise(est_area = sum(pop_2011 * weight_area), est_built = sum(pop_2011 * weight_built)),
  by = "new_id")
e <- estimate(cw)
stopifnot(!anyNA(e), abs(sum(e$est_area) - sum(pop$pop_2011)) < 1, abs(sum(e$est_built) - sum(pop$pop_2011)) < 1)

# Two simple baselines. New wards have similar populations, so giving every ward
# the average is a fair test of whether the crosswalk helps. The city average needs
# only the census total. The corporation average needs the official new totals.
e <- e |> mutate(est_flat_city = sum(pop$pop_2011) / n()) |> group_by(corporation) |>
  mutate(est_flat_corp = mean(pop_official)) |> ungroup()

score <- function(est, o) { p <- 100 * (est - o) / o; data.frame(
  median_ape = median(abs(p)), mean_ape = mean(abs(p)),
  wards_within_10pct = sum(abs(p) <= 10), wards_over_50pct = sum(abs(p) > 50),
  correlation = if (sd(est) > 0) cor(est, o) else NA, total_estimate = sum(est),
  percent_of_census_kept = 100 * sum(est) / sum(pop$pop_2011)) }
acc <- bind_rows(area = score(e$est_area, e$pop_official), built_up = score(e$est_built, e$pop_official),
  same_average_everywhere = score(e$est_flat_city, e$pop_official),
  corporation_average = score(e$est_flat_corp, e$pop_official), .id = "method") |>
  mutate(across(where(is.numeric), \(v) round(v, 3)))
# The baselines do not move people between wards, so "kept" does not apply.
acc$percent_of_census_kept[3:4] <- NA
write.csv(acc, "outputs/accuracy_summary.csv", row.names = FALSE)

# Is the gap between methods larger than chance? Nearby wards are alike, so
# resample whole assembly constituencies (28), not single wards, 5000 times.
groups <- split(seq_len(nrow(e)), e$assembly)
boot <- function(x1, x2, f) { set.seed(369); quantile(replicate(5000, {
  i <- unlist(groups[sample(length(groups), replace = TRUE)]); f(x1[i]) - f(x2[i]) }), c(.025, .975), names = FALSE) }
ape <- function(est, o) 100 * abs(est / o - 1)
ea <- ape(e$est_area, e$pop_official); eb <- ape(e$est_built, e$pop_official); ef <- ape(e$est_flat_city, e$pop_official)
bm <- boot(ea, eb, median); ba <- boot(ea, eb, mean)
cmp <- data.frame(measure = c("built-up better, wards", "area better, wards", "city average better than built-up, wards",
    "fall in median error, points", "fall in median error, low 95", "fall in median error, high 95",
    "fall in mean error, points", "fall in mean error, low 95", "fall in mean error, high 95"),
  value = round(c(sum(eb < ea), sum(ea < eb), sum(ef < eb), median(ea) - median(eb), bm, mean(ea) - mean(eb), ba), 3))
write.csv(cmp, "outputs/method_comparison.csv", row.names = FALSE)

# A second test with counts that are NOT balanced across the new wards: Scheduled
# Caste (SC) and Scheduled Tribe (ST) population, using the same weights.
od <- st_drop_geometry(old); nd <- st_drop_geometry(new)
other <- bind_rows(lapply(c("sc", "st"), \(k) {
  z <- cw |> mutate(v = od[[paste0(k, "_2011")]][match(old_id, od$old_id)]) |> group_by(new_id) |>
    summarise(a = sum(v * weight_area), b = sum(v * weight_built))
  z <- z[match(e$new_id, z$new_id), ]; o <- nd[[paste0(k, "_official")]][match(e$new_id, nd$new_id)]
  stopifnot(all(o > 0))
  p <- list(area = ape(z$a, o), built_up = ape(z$b, o),
            same_average_everywhere = ape(rep(sum(od[[paste0(k, "_2011")]]) / 369, 369), o),
            corporation_average = ape(ave(o, e$corporation), o))
  bind_rows(lapply(names(p), \(m) { g <- if (m == "built_up") c(NA, NA) else boot(p[[m]], p$built_up, median)
    data.frame(count = toupper(k), method = m, median_ape = median(p[[m]]), mean_ape = mean(p[[m]]),
               built_up_gain_low95 = g[1], built_up_gain_high95 = g[2]) })) })) |>
  mutate(across(where(is.numeric), \(v) round(v, 3)))
write.csv(other, "outputs/other_counts_test.csv", row.names = FALSE)

# Does the sliver cut-off change the answer?
sens <- bind_rows(lapply(c(0, .001, .005, .01, .02, .05), \(k) {
  s <- estimate(x |> filter(!(area_share < k & new_share < k)) |> group_by(old_id) |>
    mutate(weight_area = overlap_m2 / sum(overlap_m2), weight_built = built_m2 / sum(built_m2)) |> ungroup())
  data.frame(cutoff = k, area = score(s$est_area, s$pop_official)[1:2], built = score(s$est_built, s$pop_official)[1:2]) }))
write.csv(round(sens, 3), "outputs/sensitivity_cutoff.csv", row.names = FALSE)

# Facts that help explain errors: share of the new ward covered by old wards,
# how many old wards feed it, and the largest contributor.
why <- x |> group_by(new_id) |> summarise(old_cover_pct = 100 * sum(new_share)) |>
  left_join(cw |> left_join(pop, by = "old_id") |> mutate(p = pop_2011 * weight_built) |>
    group_by(new_id) |> summarise(n_old = n(), main_old = old_name[which.max(p)],
      main_old_id = old_id[which.max(p)], main_old_pop = pop_2011[which.max(p)],
      main_old_share_built = 100 * weight_built[which.max(p)],
      main_share_of_estimate = 100 * max(p) / sum(p)), by = "new_id")
est <- e |> select(-est_flat_city, -est_flat_corp, -assembly) |>
  mutate(err_area_pct = 100 * (est_area / pop_official - 1), err_built_pct = 100 * (est_built / pop_official - 1)) |>
  left_join(why, by = "new_id") |>
  mutate(across(c(est_area, est_built), round), across(where(is.double) & !c(est_area, est_built), \(v) round(v, 2)))
write.csv(est, "outputs/ward_estimates.csv", row.names = FALSE)

# Errors by corporation
by_corp <- est |> group_by(corporation) |> summarise(wards = n(),
  median_ape_area = median(abs(err_area_pct)), median_ape_built = median(abs(err_built_pct)),
  median_ape_corporation_average = median(100 * abs(mean(pop_official) / pop_official - 1))) |>
  mutate(across(where(is.double), \(v) round(v, 2)))
write.csv(by_corp, "outputs/accuracy_by_corporation.csv", row.names = FALSE)

# Do errors follow ward size? Signed error in four equal groups by area.
size <- est |> mutate(area_km2 = km2(new)[match(new_id, new$new_id)], size_group = ntile(area_km2, 4)) |>
  group_by(size_group) |> summarise(wards = n(), smallest_km2 = min(area_km2), largest_km2 = max(area_km2),
    median_error_area = median(err_area_pct), median_error_built = median(err_built_pct)) |>
  mutate(across(where(is.double), \(v) round(v, 2)))
write.csv(size, "outputs/error_by_ward_size.csv", row.names = FALSE)

# Ten worst wards. The method assumes one density on the built-up land of an old
# ward. These columns show how far the official figures are from that. They describe
# the error. They do not explain it, because density uses the official population.
lc <- rast("data/clean/worldcover_32643.tif")
bk <- exact_extract(lc == 50, new, "sum", progress = FALSE) / 1e4
dens <- setNames(new$pop_official / bk, new$new_id)
worst <- est |> arrange(desc(abs(err_built_pct))) |> head(10)
worst$people_per_built_km2 <- round(dens[worst$new_id])
worst$sister_wards_median <- vapply(worst$new_id, \(i) {
  o <- cw$old_id[cw$new_id == i & cw$weight_built >= .05]
  s <- setdiff(unique(cw$new_id[cw$old_id %in% o & cw$weight_built >= .05]), i)
  round(median(dens[s])) }, 0)
worst$density_comparison <- with(worst, sprintf(
  "%s. Official figures imply %s people per km2 of built-up land here and %s (median) in other new wards cut from the same old wards.",
  ifelse(err_built_pct > 0, "Too high", "Too low"),
  format(people_per_built_km2, big.mark = ",", trim = TRUE), format(sister_wards_median, big.mark = ",", trim = TRUE)))
write.csv(worst, "outputs/worst_10_wards.csv", row.names = FALSE)

# Scatter plot
lab <- c(area = "By plain area", built = "By built-up land")
long <- bind_rows(transmute(est, pop_official, est = est_area, err = err_area_pct, m = lab["area"]),
                  transmute(est, pop_official, est = est_built, err = err_built_pct, m = lab["built"])) |>
  mutate(m = factor(m, lab))
note <- acc[1:2, ] |> mutate(m = factor(lab, lab),
  t = sprintf("Median error %.1f%%\nMean error %.1f%%", median_ape, mean_ape))
top <- max(long$est) * 1.03
p <- ggplot(long, aes(pop_official, est)) +
  geom_abline(colour = "grey45", linetype = 2) +
  geom_point(alpha = .55, size = 1.5, colour = "#2a78d6") +
  geom_text(data = note, aes(x = 13500, y = top, label = t), hjust = 0, vjust = 1, size = 3.4, lineheight = 1) +
  facet_wrap(~m) + scale_x_continuous(labels = scales::comma, breaks = c(15000, 20000, 25000, 30000)) +
  scale_y_continuous(labels = scales::comma, limits = c(0, top)) +
  labs(x = "Official 2011 population of new ward", y = "Estimated population",
       title = "Estimated and official population, 369 new wards", subtitle = "Dashed line: estimate equals official figure",
       caption = CREDIT) +
  theme_minimal(base_size = 11) + theme(plot.caption = element_text(size = 7), panel.grid.minor = element_blank(), panel.spacing = unit(1.6, "lines"), strip.text = element_text(face = "bold"))
ggsave("outputs/scatter_estimates.png", p, width = 9, height = 5, dpi = 160, bg = "white")

# Error map: negative means the estimate is too low
brk <- c(-Inf, -50, -25, -10, 10, 25, 50, Inf)
lb <- c("Below -50", "-50 to -25", "-25 to -10", "-10 to 10", "10 to 25", "25 to 50", "Above 50")
col <- setNames(c("#184f95", "#5598e7", "#b7d3f6", "#f0efec", "#f5b5b4", "#e34948", "#8f1f1f"), lb)
md <- bind_rows(mutate(new, err = est$err_area_pct[match(new_id, est$new_id)], m = lab["area"]),
                mutate(new, err = est$err_built_pct[match(new_id, est$new_id)], m = lab["built"])) |>
  mutate(m = factor(m, lab), band = cut(err, brk, lb))
g <- ggplot(md) + geom_sf(aes(fill = band), colour = "grey55", linewidth = .1, show.legend = TRUE) +
  facet_wrap(~m) + scale_fill_manual(values = col, drop = FALSE, name = "Error, %") +
  labs(title = "Error in estimated population by new ward", subtitle = "Blue: estimate too low. Red: estimate too high.",
       caption = CREDIT) +
  theme_void(base_size = 11) + theme(plot.caption = element_text(size = 7), strip.text = element_text(face = "bold", margin = margin(b = 4)),
    plot.margin = margin(8, 8, 8, 8), plot.subtitle = element_text(margin = margin(4, 0, 8, 0)))
ggsave("outputs/map_errors.png", g, width = 10, height = 5.6, dpi = 160, bg = "white")
print(acc); print(cmp); print(round(sens, 2)); print(as.data.frame(by_corp)); print(other); print(as.data.frame(size))
