# Rebuild everything from data/raw. Run from the project folder:
#   Rscript run_all.R
# It first deletes generated files in data/clean, outputs and docs. It never touches data/raw.
stopifnot(file.exists("R/00_setup.R"))
unlink(c("data/clean", "outputs"), recursive = TRUE)
unlink(c("docs/wards.js", "docs/crosswalk_198_to_369.csv"))
for (s in c("01_download_check", "02_standardise", "03_crosswalk", "04_test",
            "05_indicators", "06_web", "07_check")) {
  cat("\n=====", s, "=====\n")
  if (system2(file.path(R.home("bin"), "Rscript"), paste0("R/", s, ".R")) != 0) stop(s, " failed")
}
writeLines(capture.output({ suppressPackageStartupMessages({ library(sf); library(terra)
  library(exactextractr); library(dplyr); library(ggplot2) }); sessionInfo() }), "outputs/session_info.txt")
