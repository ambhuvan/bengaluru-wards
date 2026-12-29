# Decisions

1. **Old ward file.** Used `BBMP_oldWards.geojson`. `BBMP.geojson` in the same folder has 243 wards from 2022.
2. **OpenCity files downloaded by hand.** The site refuses scripts. Script 01 stops with a clear message if they are missing.
3. **Census CSV, not the population in the old ward file.** The population in the boundary file does not add up to the 2011 total.
4. **Raw counts compared, not shares.** The two totals are 0.48% apart. No scaling was applied, so this small gap is part of the measured error.
5. **KML fields read as text.** This computer's GDAL reads the shapes but not the fields. The script takes the fields from the file in the same order and checks the count.
6. **IDs.** Old wards are `OLD-001` to `OLD-198`. New wards are corporation plus number, such as `East-002`.
7. **Names.** Census rows are joined on ward number. Names are only a check. Two of 198 differ, both by small text differences.
8. **Land cover grid.** Reprojected to EPSG:32643 at 10 m with nearest neighbour, which keeps class codes whole. Cells on a boundary count by the part inside.
9. **Sliver cut-off: 1%.** An overlap is dropped only if it is under 1% of the old ward and also under 1% of the new ward. Using both protects a small piece of a large old ward that matters to a small new ward. This drops 887 of 1,659 overlaps but only 0.31% of the overlap area. Cut-offs from 0 to 5% give nearly the same errors (`outputs/sensitivity_cutoff.csv`).
10. **Rescaling.** After slivers are dropped, shares for each old ward are divided by their sum, so they add up to 1. People in the parts of old wards outside the new boundary are moved to the parts inside.
11. **New land outside the old city.** It gets no people, because there is no old ward to take them from. These wards stay in the test. The column `old_cover_pct` shows how much of each new ward the old wards cover. Eight are under 95%.
12. **Two baselines added.** One gives every ward the census total divided by 369. The other gives the average official figure in its corporation, so it needs data the crosswalk does not have. New wards have similar populations, so a small error alone does not show that the method works.
13. **SC and ST counts tested too.** They are in both files and are not balanced across the new wards, so they show whether the crosswalk helps where an average is a poor guess (`outputs/other_counts_test.csv`).
14. **Chance check.** Nearby wards are alike, so whole assembly constituencies (28) were resampled 5,000 times, not single wards. The fall in median error from area to built-up is 5.4 points, with a 95% range of 2.0 to 9.4.
15. **No shifting of boundaries.** 52.2% of points on old ward lines are within 10 m of a new line. Sliding the old map 20 m in any of the four main directions cuts this to between 22.2% and 26.5% (`outputs/alignment_check.csv`), so the maps already line up best as they are.
16. **Density uses the official 2011 population** and the full area of the ward, including lakes and parks.
17. **Raw files are committed** so that the project can be rebuilt. OpenCity lists its two files as public domain. The largest committed file is about 7 MB, well under the GitHub limit of 100 MB.
18. **`DATA_DICTIONARY.md` is in the main folder,** because `run_all.R` empties `outputs`.
19. **Leaflet is stored in `docs/vendor`** so the page does not depend on another site for its code. Map shapes are simplified by 5 m for the web page only.
