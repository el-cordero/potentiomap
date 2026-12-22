# Each test pins a result that versions before 0.3.0 got wrong without an error.

manual_idw <- function(points, targets, power, nmax) {
  xy <- terra::crds(points)
  z <- terra::values(points)$Z
  apply(targets, 1, function(p) {
    d <- sqrt((xy[, 1] - p[1])^2 + (xy[, 2] - p[2])^2)
    near <- order(d)[seq_len(min(nmax, length(d)))]
    w <- d[near]^-power
    sum(w * z[near]) / sum(w)
  })
}

test_that("idw_nmax limits the neighborhood in maps and in validation", {
  p <- make_test_points()
  for (n in c(3, 8)) {
    r <- ps_interpolate(p, methods = "IDW", grid_res = 400, idw_nmax = n)$IDW
    xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
    expect_equal(terra::values(r, mat = FALSE), manual_idw(p, xy, 2, n),
                 tolerance = 1e-8)
  }
  everything <- ps_interpolate(p, methods = "IDW", grid_res = 400)$IDW
  xy <- terra::xyFromCell(everything, seq_len(terra::ncell(everything)))
  expect_equal(terra::values(everything, mat = FALSE),
               manual_idw(p, xy, 2, Inf), tolerance = 1e-8)

  v <- ps_validate(p, "IDW", "loocv", prediction_mode = "direct",
                   interpolation_control = list(idw_nmax = 4))
  expected <- vapply(seq_len(nrow(p)), function(i) {
    manual_idw(p[-i], terra::crds(p[i]), 2, 4)
  }, numeric(1))
  expect_equal(v$predictions$predicted, unname(expected), tolerance = 1e-8)
})

test_that("skill metrics rank from largest and bias ranks by magnitude", {
  tab <- data.frame(
    method = c("A", "B", "C"), design = "loocv", scope = "pooled",
    support_subset = "all", finite_coverage = 1, support_coverage = 1,
    correlation = c(0.99, 0.60, 0.80), me = c(-3, 0.1, 1), rmse = c(1, 3, 2)
  )
  by_r <- ps_compare_methods(tab, "correlation", select = TRUE)
  expect_equal(by_r$ranking$rank, c(1, 3, 2))
  expect_equal(by_r$selection, "A")
  expect_equal(by_r$ranking$tie_status, c("tied_best", "not_best", "not_best"))
  by_me <- ps_compare_methods(tab, "me", select = TRUE)
  expect_equal(by_me$selection, "B")
  expect_equal(ps_compare_methods(tab, "rmse", select = TRUE)$selection, "A")
  both <- ps_compare_methods(tab, c("correlation", "rmse"))
  expect_equal(both$ranking$pareto, c(TRUE, FALSE, FALSE))
})

test_that("tuning can maximize r_squared and random search samples rows", {
  p <- make_test_points()
  tuned <- ps_tune_interpolation(
    p, "IDW", list(idw_power = c(0.5, 2, 4)), inner_design = "kfold",
    inner_folds = 4, metric = "r_squared", refit = FALSE
  )
  best <- tuned$candidates
  expect_true(all(is.finite(best$metric)))
  expect_equal(best$metric[best$selected], max(best$metric))
  grid <- list(idw_power = seq(1, 4, 0.5), idw_nmax = c(5, 10))
  a <- ps_tune_interpolation(p, "IDW", grid, inner_design = "kfold",
                             inner_folds = 2, search = "random",
                             n_candidates = 4, refit = FALSE, seed = 5)
  b <- ps_tune_interpolation(p, "IDW", grid, inner_design = "kfold",
                             inner_folds = 2, search = "random",
                             n_candidates = 4, refit = FALSE, seed = 5)
  expect_equal(nrow(a$candidates), 4)
  expect_equal(a$candidates$idw_power, b$candidates$idw_power)
})

test_that("gradients are dimensionless when head and grid units differ", {
  data("synthetic_wells", package = "potentiomap", envir = environment())
  make <- function(unit) ps_make_points(
    synthetic_wells, "x", "y", "gw_elevation", "well_id", "EPSG:26916",
    head_unit = "m", output_unit = unit
  )
  gradient <- function(points, ...) {
    r <- ps_interpolate(points, methods = "IDW", grid_res = 200)$IDW
    terra::values(ps_flow_arrows(r, min_gradient = 0, endpoint_action = "none",
                                 ...)$raster$igrad, mat = FALSE)
  }
  expect_equal(gradient(make("ft")), gradient(make("m")), tolerance = 1e-6)
  expect_equal(gradient(make("m"), head_unit = "ft"),
               gradient(make("m")) * 0.3048, tolerance = 1e-6)
  plane <- make_plane("east")
  flow <- ps_flow_arrows(plane, endpoint_action = "none")
  expect_equal(stats::median(terra::values(flow$raster$igrad), na.rm = TRUE), 1,
               tolerance = 1e-6)
})

test_that("an explicit head column is not replaced by an unrelated Z field", {
  data("synthetic_wells", package = "potentiomap", envir = environment())
  raw <- terra::vect(transform(synthetic_wells, Z = surface_elevation),
                     geom = c("x", "y"), crs = "EPSG:26916")
  r <- ps_interpolate(raw, value = "gw_elevation", methods = "IDW",
                      grid_res = 300)$IDW
  expect_lte(max(terra::values(r)), max(synthetic_wells$gw_elevation))
  prepared <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
                             "well_id", "EPSG:26916", head_unit = "m",
                             output_unit = "ft")
  converted <- ps_interpolate(prepared, value = "gw_elevation",
                              methods = "IDW", grid_res = 300)$IDW
  expect_gt(min(terra::values(converted)), 500)
})

test_that("factor columns keep their recorded numbers", {
  data("synthetic_wells", package = "potentiomap", envir = environment())
  d <- transform(synthetic_wells, gw_elevation = factor(gw_elevation))
  p <- ps_make_points(d, "x", "y", "gw_elevation", crs = "EPSG:26916")
  expect_equal(p$Z, synthetic_wells$gw_elevation)
})

test_that("ambiguous units and offsets stop instead of biasing heads", {
  data("synthetic_wells", package = "potentiomap", envir = environment())
  depth <- function(...) ps_potentiometric_points(
    synthetic_wells, "x", "y", "depth_to_water",
    surface_col = "surface_elevation", crs = "EPSG:26916", ...
  )
  expect_error(depth(measuring_point_offset = 0.75),
               class = "potentiomap_metadata_error")
  expect_error(depth(depth_unit = "ft", output_unit = "m"),
               class = "potentiomap_metadata_error")
  expect_error(depth(output_unit = "ft"), class = "potentiomap_metadata_error")
  expect_warning(depth(measuring_point_offset = 0.75,
                       surface_reference = "land_surface"),
                 class = "potentiomap_metadata_warning")
  expect_error(ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
                              crs = "EPSG:26916", output_unit = "ft"),
               class = "potentiomap_metadata_error")
  raised <- depth(measuring_point_offset = 0.75,
                  surface_reference = "measuring_point")
  expect_equal(raised$Z, depth()$Z + 0.75)
})

test_that("unmatched land-surface elevations are disclosed", {
  data("synthetic_wells", "synthetic_surface_points", package = "potentiomap",
       envir = environment())
  expect_warning(ps_potentiometric_points(
    synthetic_wells, "x", "y", "depth_to_water",
    surface = synthetic_surface_points, surface_col = "surface_elevation",
    crs = "EPSG:26916"
  ), class = "potentiomap_surface_estimate_warning")
})

test_that("dropped-record counts cover every preparation stage", {
  data("synthetic_wells", package = "potentiomap", envir = environment())
  d <- synthetic_wells
  d$depth_to_water[1:2] <- NA
  d$surface_elevation[3] <- NA
  p <- suppressWarnings(ps_potentiometric_points(
    d, "x", "y", "depth_to_water", surface_col = "surface_elevation",
    crs = "EPSG:26916"
  ))
  drops <- attr(p, "dropped_records")
  expect_equal(drops$original_count, nrow(d))
  expect_equal(drops$retained_count, nrow(d) - 3L)
  expect_equal(drops$dropped_count, 3L)
  expect_named(drops$reason_counts,
               c("nonfinite_depth", "nonfinite_calculated_head"))
})

test_that("uncertainty follows the mask and the requested method", {
  p <- make_test_points()
  mask <- terra::buffer(terra::convHull(p), -300)
  fit <- suppressWarnings(ps_interpolate(
    p, methods = c("TPS", "OK"), grid_res = 200, mask = mask, return = "result"
  ))
  footprint <- !is.na(terra::values(fit$surfaces$OK, mat = FALSE))
  variance <- ps_surface_uncertainty(fit, approach = "kriging_variance",
                                     exceedance_levels = 168)
  expect_equal(variance$method_manifest$method, "OK")
  expect_equal(!is.na(terra::values(variance$standard_deviation, mat = FALSE)),
               footprint)
  expect_named(variance$exceedance, "exceedance_X168")
  simulated <- ps_surface_uncertainty(fit, method = "OK", nsim = 4,
                                      approach = "conditional_simulation")
  expect_true(terra::compareGeom(simulated$central, fit$surfaces$OK))
  expect_equal(!is.na(terra::values(simulated$central, mat = FALSE)), footprint)
  tps <- ps_surface_uncertainty(fit, approach = "tps_standard_error",
                                exceedance_levels = c(166, 168))
  expect_equal(terra::nlyr(tps$exceedance), 2)
  expect_error(ps_surface_uncertainty(fit, method = "UK"),
               class = "potentiomap_uncertainty_error")
})

test_that("seeded functions leave the caller's random stream alone", {
  p <- expansion_points(12)
  set.seed(99)
  before <- .Random.seed
  ps_validate(p, "IDW", "kfold", folds = 3, prediction_mode = "direct")
  ps_network_thinning(p, retain = 0.7, method = "IDW", repeats = 1, grid_res = 400)
  ps_tune_interpolation(p, "IDW", list(idw_power = 2), inner_design = "kfold",
                        inner_folds = 2, refit = FALSE)
  expect_identical(.Random.seed, before)
})

test_that("direct validation does not print solver chatter", {
  p <- expansion_points(12)
  expect_output(
    suppressWarnings(ps_validate(p, c("TPS", "IDW", "OK"), "kfold", folds = 2,
                                 prediction_mode = "direct")), NA
  )
})

test_that("an empty event window reports every record as excluded", {
  d <- data.frame(well = c("A", "B"), time = c("2026-01-01", "2026-01-02"))
  ev <- ps_select_event(d, "well", "time", "2027-01-01", 3600)
  expect_equal(ev$summary$well_count, 0)
  expect_equal(ev$excluded$exclusion_reason, rep("outside_window", 2))
})

test_that("multipart transects are joined or refused, never truncated", {
  r <- make_plane("east", 40)
  joined <- terra::vect("MULTILINESTRING((2 2, 10 2),(10 2, 30 2))", crs = "EPSG:3857")
  profile <- ps_surface_profile(joined, list(head = r), n = 5)
  expect_equal(max(profile$profile$chainage), 28)
  split <- terra::vect("MULTILINESTRING((2 2, 10 2),(20 2, 30 2))", crs = "EPSG:3857")
  expect_error(ps_surface_profile(split, list(head = r), n = 5),
               class = "potentiomap_profile_error")
})

test_that("fast row statistics match the reference definitions", {
  set.seed(4)
  m <- matrix(rnorm(400), 100)
  m[sample(400, 90)] <- NA
  m[1, ] <- NA
  reference <- function(f) apply(m, 1, function(z) {
    z <- z[is.finite(z)]
    if (length(z)) f(z) else NA_real_
  })
  expect_equal(.ps_row_stat(m, "mean"), reference(mean))
  expect_equal(.ps_row_stat(m, "median"), reference(stats::median))
  expect_equal(.ps_row_stat(m, "min"), reference(min))
  expect_equal(.ps_row_stat(m, "max"), reference(max))
  expect_equal(.ps_row_stat(m, "sd"),
               reference(function(z) if (length(z) == 1) 0 else stats::sd(z)))
  expect_equal(.ps_row_stat(m, "mad"),
               reference(function(z) stats::mad(z, constant = 1)))
  for (q in c(0, 0.1, 0.5, 0.9, 1)) {
    expect_equal(.ps_row_stat(m, q),
                 reference(function(z) stats::quantile(z, q, names = FALSE)))
  }
})

test_that("contour-support QML declares categories QGIS can read", {
  file <- withr::local_tempfile(fileext = ".qml")
  ps_export_style(expansion_raster(), file, "qml", "contour_support")
  doc <- xml2::read_xml(file)
  categories <- xml2::xml_find_all(doc, ".//categories/category")
  expect_equal(xml2::xml_attr(categories, "value"),
               c("supported", "approximate", "unsupported"))
  styles <- xml2::xml_find_all(doc, ".//Option[@type='Map']/Option[@name='line_style']")
  expect_equal(xml2::xml_attr(styles, "value"), c("solid", "dash", "dot"))
})

test_that("map methods draw and metric plots honor their filters", {
  withr::local_pdf(NULL)
  p <- make_test_points(metadata = TRUE)
  fit <- suppressWarnings(ps_interpolate(p, methods = c("IDW", "TPS"),
                                         grid_res = 200, return = "result",
                                         support = TRUE))
  expect_invisible(plot(fit, arrows = TRUE, label_points = TRUE))
  expect_error(plot(fit, method = "OK"), class = "potentiomap_input_error")
  expect_invisible(plot(fit$support))
  v <- ps_validate(p, c("IDW", "OK"), "kfold", folds = 3, prediction_mode = "direct")
  expect_equal(ps_validation_plot(v, "metric", methods = "OK")$data$method, "OK")
  expect_true(all(c("x", "y") %in% names(v$predictions)))
  expect_silent(ps_validation_plot(v, "residual_map"))
  expect_silent(ps_validation_plot(v, "fold_map"))
})

test_that("variogram models are actually fitted", {
  # Exact exponential semivariances must return the generating parameters.
  h <- seq(100, 3000, by = 100)
  empirical <- data.frame(np = 50, dist = h, gamma = 0.1 + 4 * (1 - exp(-h / 600)),
                          dir.hor = 0, dir.ver = 0, id = "var1")
  compared <- ps_variogram_compare(empirical, c("Exp", "Sph"), select = TRUE,
                                   selection_metric = "weighted_sse")
  expect_equal(compared$ranking$status, c("success", "success"))
  best <- compared$ranking[1, ]
  expect_equal(c(best$nugget, best$partial_sill, best$range), c(0.1, 4, 600),
               tolerance = 0.01)
  expect_equal(compared$selection, best$candidate_id)
  suppressWarnings(expect_warning(
    ps_variogram_compare(transform(empirical, gamma = NA_real_), "Sph"),
    class = "potentiomap_variogram_warning"
  ))
})

test_that("anisotropy recovers a known direction of continuity", {
  # One random field can mislead any variogram, so judge several.
  major <- ratio <- numeric()
  xy <- expand.grid(X = seq(0, 950, 50), Y = seq(0, 950, 50))
  model <- gstat::vgm(1, "Sph", 600, nugget = 0.001, anis = c(0, 0.3))
  for (seed in 11:15) {
    withr::with_seed(seed, field <- gstat::krige(
      Z ~ 1, ~ X + Y, data = NULL, newdata = xy, model = model, nsim = 1,
      dummy = TRUE, beta = 100, nmax = 40, debug.level = 0
    ))
    p <- ps_make_points(data.frame(xy, head = field$sim1), "X", "Y", "head",
                        crs = "EPSG:26916")
    a <- suppressWarnings(ps_anisotropy(p, cutoff = 700, width = 70))
    major <- c(major, a$major_direction)
    ratio <- c(ratio, a$range_ratio)
  }
  expect_gte(sum(major == 0), 4)
  expect_lt(abs(stats::median(ratio) - 0.3), 0.15)
})

test_that("cross-sections keep every well when all are within the offset", {
  r <- make_plane("east", 40)
  line <- terra::vect("LINESTRING(2 20, 38 20)", crs = "EPSG:3857")
  near <- terra::vect(data.frame(x = c(10, 20), y = c(21, 19)), geom = c("x", "y"),
                      crs = "EPSG:3857")
  s <- ps_cross_section(line, r, wells = near, maximum_well_offset = 5)
  expect_equal(nrow(s$wells), 2)
  expect_equal(nrow(s$omitted_wells), 0)
})

test_that("a separate land-surface table wins over a same-named column", {
  data("synthetic_wells", "synthetic_surface_points", package = "potentiomap",
       envir = environment())
  higher <- transform(synthetic_surface_points,
                      surface_elevation = surface_elevation + 100)
  p <- suppressWarnings(ps_potentiometric_points(
    synthetic_wells, "x", "y", "depth_to_water", surface = higher,
    surface_col = "surface_elevation", name_col = "well_id",
    surface_name_col = "point_id", crs = "EPSG:26916"
  ))
  expect_gt(min(p$Z - synthetic_wells$gw_elevation), 90)
})
