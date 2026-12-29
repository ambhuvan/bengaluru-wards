# Progress

To carry on from here: run `Rscript run_all.R` in this folder. It rebuilds every output and runs the checks.

| Stage | State | Script or file |
|---|---|---|
| 1 Setup and data check | done | `R/01_download_check.R`, `DATA_LOG.md` |
| 2 Standardise | done | `R/02_standardise.R`, `outputs/mismatches.csv` |
| 3 Crosswalk | done | `R/03_crosswalk.R`, `outputs/crosswalk_198_to_369.csv` |
| 4 Test | done | `R/04_test.R`, `outputs/accuracy_summary.csv` |
| 5 Indicators | done | `R/05_indicators.R`, `outputs/bengaluru_wards.gpkg` |
| 6 QGIS guide | done | `QGIS_GUIDE.md` |
| 7 README and web page | done | `README.md`, `docs/`, `R/06_web.R` |
| 8 Private files | done, not in git | listed in `.gitignore` |
| 9 Rebuild and review | done | `run_all.R`, `R/07_check.R` |

**Review.** A separate AI reviewer recomputed the main results from the raw files and got the same answers. Fixed after the review: a circular explanation of the worst errors, a wrong statement about the city average, no test on unbalanced counts (SC and ST added), a weak alignment check, a chance check that treated nearby wards as independent, and missing credits.

**Next, for the project owner.** Make the QGIS maps with `QGIS_GUIDE.md`, push to GitHub, and turn on GitHub Pages for `/docs`. The OpenCity licences are confirmed, see `DATA_LOG.md`.
