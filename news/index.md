# Changelog

## potentiomap (development version)

- New
  [`ps_land_surface_benefit()`](https://el-cordero.github.io/potentiomap/reference/ps_land_surface_benefit.md)
  estimates how much kriging with land surface should improve on kriging
  of heads only. It uses the wells and land-surface elevation, so it can
  be run before any map is drawn. The “Kriging in detail” guide shows
  how to read it.

## potentiomap 0.3.0

This release improves accuracy, speeds up large maps, and adds new plots
and guides. Some corrections change results. If you used a feature
listed under “Results that change”, re-run that part of your analysis.

### Results that change

- `idw_nmax` now limits the number of wells used for each IDW
  prediction. In 0.1.0 and 0.2.0 it was accepted and ignored, so **every
  IDW map used all wells** whatever value was given. The default is now
  `NULL` (all wells), which reproduces earlier default maps. A report
  that says “at most 15 neighbors” based on an earlier version describes
  a setting that was not applied.
- [`ps_variogram_compare()`](https://el-cordero.github.io/potentiomap/reference/ps_variogram_compare.md)
  and
  [`ps_anisotropy()`](https://el-cordero.github.io/potentiomap/reference/ps_anisotropy.md)
  now fit variogram models. In 0.2.0 every fit failed and was reported
  as “failed” or as weak directional evidence.
- [`ps_compare_methods()`](https://el-cordero.github.io/potentiomap/reference/ps_compare_methods.md)
  and
  [`ps_tune_interpolation()`](https://el-cordero.github.io/potentiomap/reference/ps_tune_interpolation.md)
  now rank `correlation` and `r_squared` from largest to smallest and
  `me` by absolute value. Rankings by these metrics were previously
  reversed or unreliable, so check any selection based on them.
- Hydraulic gradients are now dimensionless when the head unit differs
  from the map unit. Heads in feet on a metre grid gave gradients 3.28
  times too large. Declare the unit with `head_unit`.
- `ps_interpolate(value = )` is no longer ignored when unprepared points
  already have a `Z` column, such as land-surface elevation.
- [`ps_potentiometric_points()`](https://el-cordero.github.io/potentiomap/reference/ps_potentiometric_points.md)
  uses the `surface` you supply even when the well table has a column
  with the same name.
- Factor columns are read as their recorded numbers and not as level
  codes.

### Ambiguous input now stops

- A `measuring_point_offset` without `surface_reference` is an error. It
  was silently dropped before.
- Declaring only one of `depth_unit` and `surface_unit`, or an
  `output_unit` without the input unit, is an error. Units could be
  mixed before.
- Land-surface elevations estimated from other points now give a
  warning.

### Fixed

- [`ps_surface_uncertainty()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_uncertainty.md)
  works on masked surfaces, on results with several methods, and with
  `exceedance_levels` for splines.
- [`ps_cross_section()`](https://el-cordero.github.io/potentiomap/reference/ps_cross_section.md)
  no longer fails when every well is within the offset limit.
- [`ps_surface_profile()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_profile.md)
  joins connected line parts and refuses disconnected ones. It used only
  the first part before.
- [`ps_select_event()`](https://el-cordero.github.io/potentiomap/reference/ps_select_event.md)
  lists excluded records when nothing falls in the window.
- `ps_tune_interpolation(search = "random")` samples candidates
  (`n_candidates`).
- [`ps_validation_plot()`](https://el-cordero.github.io/potentiomap/reference/ps_validation_plot.md)
  draws real maps for `residual_map` and `fold_map`, and its `metric`
  plot respects `methods` and `support_subset`.
- QML styles load in QGIS with their colors, support classes, and
  arrowheads.
- Contour-support legends are no longer cut off.
- Dropped-record counts include every preparation step.
- Functions with a `seed` no longer change your random-number stream,
  and solver messages no longer fill the console during validation.

### New

- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for
  interpolation results and prediction support.
- [`ps_quicklook()`](https://el-cordero.github.io/potentiomap/reference/ps_quicklook.md)
  draws arrows, skips overlapping labels, and accepts `col`.
- `ps_flow_arrows(head_unit = )` and
  `ps_surface_uncertainty(simulation_nmax = )`.
- Reports include maps and formatted tables.

### Faster

- On a 241,000-cell grid, arrows take about 10 seconds (was nearly 4
  minutes) and ensembles under a second (was 20 seconds). Conditional
  simulation uses a local neighborhood of 40 by default.

### Documentation

- The website and guides were rewritten: 15 guides replace 45 articles,
  and old links redirect.

## potentiomap 0.2.0

CRAN release: 2026-07-18

### Observation preparation and quality checks

- Added
  [`ps_check_observations()`](https://el-cordero.github.io/potentiomap/reference/ps_check_observations.md),
  [`ps_select_event()`](https://el-cordero.github.io/potentiomap/reference/ps_select_event.md),
  and
  [`ps_screen_groups()`](https://el-cordero.github.io/potentiomap/reference/ps_screen_groups.md)
  with record-level issue, exclusion, ambiguity, and grouping manifests.

### Validation and tuning

- Added deterministic leave-one-out, random-fold, spatial-block,
  leave-cluster-out, user-fold, and independent validation through
  [`ps_validate()`](https://el-cordero.github.io/potentiomap/reference/ps_validate.md).
- Added design-specific method comparison, diagnostic plotting,
  exhaustive or reproducibly sampled candidate tuning, and optional
  nested validation.

### Variograms, anisotropy, and trends

- Added empirical and directional variograms, independent
  candidate-model fitting, exploratory anisotropy, explicit variogram
  models, neighborhoods, anisotropy, trends, and raster or table
  covariates for kriging.

### Support and uncertainty

- Added compatible-surface ensembles and method-disagreement products.
- Added retained kriging variance, conditional Gaussian simulation,
  supported TPS standard error, resampling sensitivity, and pointwise
  contour bands with explicit terminology and assumptions.
- Prediction-support products retain training-hull,
  observation-distance, mask, and finite-prediction information, and
  modeled contours can be split by user-defined support criteria without
  calling those classes confidence.

### Surface and event comparisons

- Added aligned surface comparisons, paired-event head change, and
  numeric or raster vertical hydraulic gradients with explicit sign
  conventions.
- Structured interpolation and contour results inventory diagnostics,
  conditions, requested methods or levels, and nonfinite outputs.

### Monitoring-network analysis

- Added conditional leave-one-well influence, reproducible network
  thinning, constrained sequential candidate ranking, and explicit
  parameter/grid sensitivity scenarios.

### Profiles, cross-sections, and depth products

- Added water-table or potentiometric depth surfaces, sampled surface
  profiles, and plot-ready cross-sections with well offsets and screen
  elevations.

### GIS and reporting

- Added validated open QML/SLD style export and offline HTML/DOCX
  technical reports from a package-owned template.
- Hydraulic-gradient arrows retain endpoint support checks and the
  explicit `endpoint_action = "none"` legacy geometry option.

### Documentation

- Added small deterministic fixtures, expanded function examples,
  integrated vignettes, website articles, scientific due diligence, and
  release audits.
- Rebuilt the hydrogeologist-facing README, package help, reference
  index, and Bootstrap 5 website configuration, with guidance for
  on-disk rasters and larger prediction grids.

### Compatibility

- Existing public functions remain exported, and
  [`ps_interpolate()`](https://el-cordero.github.io/potentiomap/reference/ps_interpolate.md)
  continues to return a named list of `SpatRaster` objects by default.
- Structured interpolation results now also retain exact template and
  method-fit objects needed by validation and model-conditional
  uncertainty.
- [`ps_contours()`](https://el-cordero.github.io/potentiomap/reference/ps_contours.md)
  still returns a `SpatVector` by default; structured interpolation and
  contour results remain opt-in.
- Existing public names and valid positional calls remain available,
  requested interpolation methods are not silently replaced, and
  universal kriging keeps the documented
  `uk_coordinate_scaling = "none"` compatibility option.
