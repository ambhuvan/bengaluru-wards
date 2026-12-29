# Moving Bengaluru ward data from 198 to 369 wards

**Question.** If we move 2011 population from the 198 old BBMP wards to the 369 new GBA wards, how close do we get to the official population of each new ward? Does weighting by built-up land beat weighting by plain area?

**Answer.** Built-up land beats plain area, but neither is accurate enough to trust for a single ward.

| Method | Median error | Mean error |
|---|---|---|
| Plain area | 24.5% | 29.6% |
| Built-up land | 19.2% | 23.5% |
| Baseline: same average for every ward | 13.0% | 15.1% |
| Baseline: average of the ward's corporation | 12.3% | 11.6% |

Error is the gap from the official figure in percent, ignoring the sign. Built-up was closer than area in 277 of 369 wards. Both simple averages did better, because the new wards have similar populations (13,969 to 29,905). For less even counts the crosswalk beat the city average: median error was 32.6% against 46.6% for Scheduled Caste population, and 26.6% against 35.7% for Scheduled Tribe population. All 8,443,675 people in the census are kept. The official new total is 8,402,887, only 0.48% lower, so raw counts were compared.

<img src="outputs/map_errors.png" alt="Map of errors by new ward for both methods" width="640">

**Method**
1. Check the files, fix invalid shapes, and put everything in EPSG:32643.
2. Give each ward a unique ID and join the census to old wards by number.
3. Overlap old and new wards, and drop slivers under 1% of both wards.
4. Share out each old ward's people by overlap area, and again by built-up land.
5. Compare both estimates with the official new ward population.

**Limitations**
- Population is from 2011 and land cover is from 2021, so later growth distorts the shares.
- Built-up land is not the same as homes, and building height is ignored. Large new wards tend to be too high and small ones too low.
- Boundary files may be slightly misaligned. Wards at the city edge do not match exactly: 13.9 km² of new ward land is outside the old wards.
- How the official new ward figures were made is not known.

**Run it.** Install R with `sf`, `terra`, `exactextractr`, `dplyr` and `ggplot2`, then run `Rscript run_all.R` here. For the web page, run `python3 -m http.server --directory docs` and open http://localhost:8000.

**Data.** Old wards: DataMeet, CC BY-SA 2.5 India (may also apply to the crosswalk). New wards and Census 2011: OpenCity, listed as public domain. Land cover: ESA WorldCover 2021, CC BY 4.0. Full credits are in [DATA_LOG.md](DATA_LOG.md). See also [DECISIONS.md](DECISIONS.md), [DATA_DICTIONARY.md](DATA_DICTIONARY.md) and [QGIS_GUIDE.md](QGIS_GUIDE.md).

