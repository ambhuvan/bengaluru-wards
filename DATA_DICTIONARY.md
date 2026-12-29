# Data dictionary

## `outputs/bengaluru_wards.gpkg` (EPSG:32643)

**Layer `old_wards`**, 198 wards

| Column | Meaning |
|---|---|
| old_id | Unique ID, `OLD-` plus ward number |
| ward_no | Old BBMP ward number, 1 to 198 |
| ward_name | Name from the boundary file |
| pop_2011 | Census 2011 population |
| sc_2011, st_2011 | Census 2011 Scheduled Caste and Scheduled Tribe population |
| area_km2 | Area measured from the shape |

**Layer `new_wards`**, 369 wards

| Column | Meaning |
|---|---|
| new_id | Unique ID, corporation plus ward number |
| corporation | Central, East, North, South or West |
| ward_no | Number within the corporation. Not unique in the city |
| ward_name, ward_name_kn | Name in English and in Kannada |
| assembly | Assembly constituency |
| pop_official | Official population, `TOT_P` in the source file |
| sc_official, st_official | Official Scheduled Caste and Scheduled Tribe population, `SC_P` and `ST_P` |

**Layer `indicators`**, 369 wards. It repeats new_id, corporation, ward_no, ward_name and pop_official, and adds:

| Column | Meaning |
|---|---|
| area_km2 | Area measured from the shape |
| density_per_km2 | pop_official divided by area_km2. 2011 people |
| built_pct | Percent of land that is built-up, WorldCover 2021 class 50 |
| tree_pct | Percent of land that is tree cover, WorldCover 2021 class 10 |

**Layer `errors`**, 369 wards. It repeats new_id, corporation, ward_no, ward_name and pop_official, and adds:

| Column | Meaning |
|---|---|
| est_area | Estimated population, shared out by plain area |
| est_built | Estimated population, shared out by built-up land |
| err_area_pct, err_built_pct | 100 x (estimate - official) / official. Below 0 is too low |
| old_cover_pct | Percent of the new ward's land that lies inside old wards |

## `outputs/crosswalk_198_to_369.csv`
One row for each old and new ward pair that was kept.

| Column | Meaning |
|---|---|
| old_id, old_name, new_id, new_name | The pair |
| overlap_m2 | Area of the overlap |
| built_m2 | Built-up land in the overlap |
| area_share | overlap_m2 divided by the old ward's full area, before rescaling |
| built_share | built_m2 divided by the old ward's built-up land inside the new wards, before rescaling |
| weight_area | area_share rescaled to add up to 1 for each old ward |
| weight_built | built_share rescaled to add up to 1 for each old ward |

To move a count, multiply the old ward value by a weight, then add up by new_id. Do not use it this way for rates or averages.

## Other files in `outputs`

| File | Content |
|---|---|
| data_check.csv | Results of the Stage 1 checks, with file hashes |
| mismatches.csv | Each mismatch found and how it was resolved |
| crosswalk_summary.csv | Number of overlaps and slivers |
| alignment_check.csv | Percent of points on old ward lines within 10 m of a new line, when the old map is shifted east and north |
| accuracy_summary.csv | Error for both methods and both baselines |
| accuracy_by_corporation.csv | Median error in each corporation |
| method_comparison.csv | Built-up against area, with a 95% range from resampling assembly constituencies |
| sensitivity_cutoff.csv | Errors for different sliver cut-offs |
| other_counts_test.csv | The same test for SC and ST population. built_up_gain is how much lower the median error of the built-up method is, as a 95% range |
| error_by_ward_size.csv | Median signed error in four groups of wards, from smallest to largest |
| ward_estimates.csv | Estimates and errors for each new ward. Also n_old (old wards feeding it), main_old (the largest source) and main_old_id, its population, its share of built-up land that goes to this ward, and main_share_of_estimate (percent of the estimate from that source) |
| worst_10_wards.csv | The ten largest errors with built-up weights. people_per_built_km2 is official people per km² of built-up land. sister_wards_median is the same for other new wards cut from the same old wards. These describe the error but do not prove its cause |
| ward_indicators.csv | The indicators layer as a table |
| scatter_estimates.png, map_errors.png | Figures |
| session_info.txt | R and package versions |
