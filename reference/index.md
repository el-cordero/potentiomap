# Package index

## The main workflow

Most maps need only these, in this order.

- [`ps_make_points()`](https://el-cordero.github.io/potentiomap/reference/ps_make_points.md)
  : Turn a table of heads into map points
- [`ps_potentiometric_points()`](https://el-cordero.github.io/potentiomap/reference/ps_potentiometric_points.md)
  : Turn depth to water into map points
- [`ps_interpolate()`](https://el-cordero.github.io/potentiomap/reference/ps_interpolate.md)
  : Interpolate a potentiometric surface
- [`plot(`*`<potentiomap_result>`*`)`](https://el-cordero.github.io/potentiomap/reference/plot.potentiomap_result.md)
  : Plot an interpolation result
- [`ps_contours()`](https://el-cordero.github.io/potentiomap/reference/ps_contours.md)
  : Draw contours at an interval or chosen levels
- [`ps_flow_arrows()`](https://el-cordero.github.io/potentiomap/reference/ps_flow_arrows.md)
  : Generate hydraulic-gradient arrows
- [`ps_export_surfaces()`](https://el-cordero.github.io/potentiomap/reference/ps_export_surfaces.md)
  : Export surfaces, contours, and maps

## Prepare records

Check a table of measurements, pick one round, and separate aquifers.

- [`ps_check_observations()`](https://el-cordero.github.io/potentiomap/reference/ps_check_observations.md)
  : Check groundwater observation records
- [`ps_select_event()`](https://el-cordero.github.io/potentiomap/reference/ps_select_event.md)
  : Select a groundwater monitoring event
- [`ps_screen_groups()`](https://el-cordero.github.io/potentiomap/reference/ps_screen_groups.md)
  : Assign or validate monitoring-well screen groups
- [`ps_metadata()`](https://el-cordero.github.io/potentiomap/reference/ps_metadata.md)
  : See the units and datum attached to points

## Choose and tune a method

Test methods on your own wells and inspect the variogram behind kriging.

- [`ps_validate()`](https://el-cordero.github.io/potentiomap/reference/ps_validate.md)
  : Test interpolation methods on held-out wells
- [`ps_compare_methods()`](https://el-cordero.github.io/potentiomap/reference/ps_compare_methods.md)
  : Rank methods by validation error
- [`ps_validation_plot()`](https://el-cordero.github.io/potentiomap/reference/ps_validation_plot.md)
  : Plot validation errors
- [`ps_tune_interpolation()`](https://el-cordero.github.io/potentiomap/reference/ps_tune_interpolation.md)
  : Tune the settings of one method
- [`ps_variogram()`](https://el-cordero.github.io/potentiomap/reference/ps_variogram.md)
  : Calculate an empirical groundwater-head variogram
- [`ps_variogram_compare()`](https://el-cordero.github.io/potentiomap/reference/ps_variogram_compare.md)
  : Compare fitted variogram models
- [`ps_anisotropy()`](https://el-cordero.github.io/potentiomap/reference/ps_anisotropy.md)
  : Explore directional anisotropy in hydraulic head
- [`ps_land_surface_benefit()`](https://el-cordero.github.io/potentiomap/reference/ps_land_surface_benefit.md)
  : Check whether land surface is worth adding to a map

## Judge the map

Data coverage, model uncertainty, and disagreement between methods.

- [`ps_prediction_support()`](https://el-cordero.github.io/potentiomap/reference/ps_prediction_support.md)
  : Find where wells support the map
- [`plot(`*`<potentiomap_support>`*`)`](https://el-cordero.github.io/potentiomap/reference/plot.potentiomap_support.md)
  : Plot prediction support
- [`ps_surface_uncertainty()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_uncertainty.md)
  : Map the uncertainty of a surface
- [`ps_contour_uncertainty()`](https://el-cordero.github.io/potentiomap/reference/ps_contour_uncertainty.md)
  : Show where a contour could be
- [`ps_method_disagreement()`](https://el-cordero.github.io/potentiomap/reference/ps_method_disagreement.md)
  : Map disagreement among interpolation methods
- [`ps_surface_ensemble()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_ensemble.md)
  : Combine compatible potentiometric surfaces
- [`ps_surface_sensitivity()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_sensitivity.md)
  : Compare maps made with different settings
- [`ps_diagnostics()`](https://el-cordero.github.io/potentiomap/reference/ps_diagnostics.md)
  : Extract interpolation diagnostics

## Draw and refine

Map drawing, dashed contours, arrow checks, and smoothing.

- [`ps_quicklook()`](https://el-cordero.github.io/potentiomap/reference/ps_quicklook.md)
  : Draw a potentiometric-surface map
- [`ps_contour_support()`](https://el-cordero.github.io/potentiomap/reference/ps_contour_support.md)
  : Split contours into solid, dashed, and dotted sections
- [`plot(`*`<potentiomap_contour_support>`*`)`](https://el-cordero.github.io/potentiomap/reference/plot.potentiomap_contour_support.md)
  : Plot classified contour support
- [`ps_validate_arrows()`](https://el-cordero.github.io/potentiomap/reference/ps_validate_arrows.md)
  : Validate hydraulic-gradient arrow endpoints
- [`ps_arrow_vertices()`](https://el-cordero.github.io/potentiomap/reference/ps_arrow_vertices.md)
  : Extract arrow base or tip points
- [`ps_smooth_surface()`](https://el-cordero.github.io/potentiomap/reference/ps_smooth_surface.md)
  : Smooth a potentiometric surface raster

## Compare over time and depth

- [`ps_head_change()`](https://el-cordero.github.io/potentiomap/reference/ps_head_change.md)
  : Map head change between two events
- [`ps_compare_surfaces()`](https://el-cordero.github.io/potentiomap/reference/ps_compare_surfaces.md)
  : Compare two potentiometric surfaces
- [`ps_vertical_gradient()`](https://el-cordero.github.io/potentiomap/reference/ps_vertical_gradient.md)
  : Calculate a vertical hydraulic gradient
- [`ps_depth_to_water_surface()`](https://el-cordero.github.io/potentiomap/reference/ps_depth_to_water_surface.md)
  : Calculate depth to a water-table or potentiometric surface
- [`ps_surface_profile()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_profile.md)
  : Read surface values along a line
- [`ps_cross_section()`](https://el-cordero.github.io/potentiomap/reference/ps_cross_section.md)
  : Build a cross-section

## Evaluate a well network

- [`ps_well_influence()`](https://el-cordero.github.io/potentiomap/reference/ps_well_influence.md)
  : Measure how much each well shapes the map
- [`ps_network_thinning()`](https://el-cordero.github.io/potentiomap/reference/ps_network_thinning.md)
  : Test the map with fewer wells
- [`ps_candidate_network()`](https://el-cordero.github.io/potentiomap/reference/ps_candidate_network.md)
  : Rank candidate sites for new wells

## Many groups or regions

- [`ps_interpolate_grouped()`](https://el-cordero.github.io/potentiomap/reference/ps_interpolate_grouped.md)
  : Interpolate grouped groundwater observations
- [`ps_interpolate_regions()`](https://el-cordero.github.io/potentiomap/reference/ps_interpolate_regions.md)
  : Map separate regions independently
- [`ps_split_domain()`](https://el-cordero.github.io/potentiomap/reference/ps_split_domain.md)
  : Check region polygons for overlaps and gaps

## Export and report

- [`ps_export_contour_support()`](https://el-cordero.github.io/potentiomap/reference/ps_export_contour_support.md)
  : Export classified contour-support products
- [`ps_export_style()`](https://el-cordero.github.io/potentiomap/reference/ps_export_style.md)
  : Write QGIS and SLD style files
- [`ps_report()`](https://el-cordero.github.io/potentiomap/reference/ps_report.md)
  : Write an HTML or Word report

## Example data

Made-up data used in the guides.

- [`synthetic_anisotropic_points`](https://el-cordero.github.io/potentiomap/reference/synthetic_anisotropic_points.md)
  : Synthetic anisotropic head points
- [`synthetic_candidate_sites`](https://el-cordero.github.io/potentiomap/reference/synthetic_candidate_sites.md)
  : Synthetic candidate monitoring sites
- [`synthetic_covariates`](https://el-cordero.github.io/potentiomap/reference/synthetic_covariates.md)
  : Synthetic surface shapes and hydrogeologic covariates
- [`synthetic_dem`](https://el-cordero.github.io/potentiomap/reference/synthetic_dem.md)
  : Synthetic DEM raster
- [`synthetic_events`](https://el-cordero.github.io/potentiomap/reference/synthetic_events.md)
  : Synthetic repeated groundwater-monitoring events
- [`synthetic_nested_wells`](https://el-cordero.github.io/potentiomap/reference/synthetic_nested_wells.md)
  : Synthetic nested monitoring wells
- [`synthetic_regions`](https://el-cordero.github.io/potentiomap/reference/synthetic_regions.md)
  : Two synthetic interpolation compartments
- [`synthetic_surface_points`](https://el-cordero.github.io/potentiomap/reference/synthetic_surface_points.md)
  : Synthetic surface elevation measurement points
- [`synthetic_transect`](https://el-cordero.github.io/potentiomap/reference/synthetic_transect.md)
  : Synthetic cross-section transect
- [`synthetic_validation_points`](https://el-cordero.github.io/potentiomap/reference/synthetic_validation_points.md)
  : Synthetic independent validation points
- [`synthetic_wells`](https://el-cordero.github.io/potentiomap/reference/synthetic_wells.md)
  : Synthetic groundwater monitoring wells
- [`ps_sample_aoi()`](https://el-cordero.github.io/potentiomap/reference/ps_sample_aoi.md)
  : Make the sample area-of-interest polygon

## Result objects and conditions

- [`potentiomap_result`](https://el-cordero.github.io/potentiomap/reference/potentiomap_result.md)
  : Structured potentiometric-surface result
- [`ps_surfaces()`](https://el-cordero.github.io/potentiomap/reference/ps_surfaces.md)
  : Extract interpolated surfaces
- [`potentiomap_conditions`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_input_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_metadata_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_crs_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_arrow_endpoint_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_uk_instability_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_kriging_convergence_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_tps_gcv_boundary_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_contour_level_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_contour_support_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_contour_support_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_contour_threshold_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_contour_uncertainty_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_support_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_export_error`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_metadata_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  [`potentiomap_surface_estimate_warning`](https://el-cordero.github.io/potentiomap/reference/potentiomap_conditions.md)
  : potentiomap condition classes
- [`potentiomap-package`](https://el-cordero.github.io/potentiomap/reference/potentiomap-package.md)
  [`potentiomap`](https://el-cordero.github.io/potentiomap/reference/potentiomap-package.md)
  : Build potentiometric surfaces and hydraulic-gradient arrows
