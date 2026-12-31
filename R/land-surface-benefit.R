#' Check whether land surface is worth adding to a map
#'
#' Estimates, from the wells and land-surface elevation alone, how much kriging
#' with land surface should improve on kriging of heads only. It needs no map of
#' head, so it can be run before one is drawn.
#'
#' Four quantities are calculated.
#'
#' * `head_rise` is the rise in head per unit rise in land surface, *b*. Each well
#'   is paired with its nearest neighbor, and a line through the origin is fitted
#'   to the differences in head and in land surface over all pairs. A value of 1
#'   means that head rises as much as the land and 0 means that it ignores it.
#' * `unsampled_relief` is the relief that the wells miss, *U*. Land surface at each
#'   test well is predicted by ordinary kriging from the other wells, with every
#'   well inside the exclusion distance withheld. *U* is the root mean square error
#'   of these predictions.
#' * `head_scatter` is the variation in head that land surface does not explain,
#'   *s*. It comes from all pairs of wells about one well spacing apart, as the
#'   square root of half the mean squared value of (head difference minus *b*
#'   times land-surface difference).
#' * `expected_ratio` is `sqrt(1 + (b * U / s)^2)`, *F*, the expected error of
#'   kriging heads only divided by that of kriging with land surface.
#'
#' A ratio near 1 means that land surface is not expected to help. The ratio is a
#' screening value and not a test. It assumes that the unsampled relief and the
#' scatter are independent, it describes places inside the network, and it says
#' nothing about terrain that no well represents, such as ridges above the highest
#' well. Check a promising result on withheld wells, and use land surface only
#' where there is a physical reason for the link.
#'
#' @param points Groundwater-head points with a `Z` column and projected
#'   coordinates, with one well at each location.
#' @param land_surface Land-surface elevation, as a one-layer `SpatRaster` in the
#'   same coordinate system or as the name of a numeric column in `points`. It must
#'   have the same unit and vertical datum as head.
#' @param spacing Average well spacing in map units. The default is the square root
#'   of the area of the convex hull divided by the number of wells.
#' @param exclusion Distance within which wells are withheld around each test well,
#'   as a multiple of `spacing`.
#' @param pair_range Shortest and longest distance between the pairs of wells used
#'   for the scatter, as multiples of `spacing`.
#' @param maximum_tests Largest number of test wells. More are sampled at random.
#' @param minimum_training Fewest wells that must remain for a well to be tested. A
#'   tested well must also lie inside the convex hull of the wells that remain.
#' @param test_wells Optional names of the wells to test, in place of a sample.
#' @param nmax Largest number of wells used for each prediction of land surface.
#' @param seed Seed for the sample of test wells.
#' @param progress Optional callback `(index, total, run_id, status)`.
#' @return A `potentiomap_land_surface_benefit` with a one-row `summary`, the
#'   `neighbor_pairs` behind *b*, the `relief_tests` behind *U*, settings and
#'   captured conditions. `as.data.frame()` returns the summary.
#' @export
#' @seealso [ps_interpolate()] to krige with land surface through `trend` and
#'   `covariates`, and [ps_validate()] to test methods on withheld wells.
#' @examples
#' data("synthetic_wells")
#' pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
#'                       "well_id", "EPSG:26916", head_unit = "m")
#' # A made-up land surface with ridges between the wells.
#' xy <- terra::crds(pts)
#' pts$land <- pts$Z + 8 + 3 * sin(xy[, 1] / 300)
#' benefit <- ps_land_surface_benefit(pts, "land", minimum_training = 10)
#' benefit$summary
ps_land_surface_benefit <- function(points, land_surface, spacing = NULL,
                                    exclusion = 1, pair_range = c(0.65, 1.35),
                                    maximum_tests = 150, minimum_training = 20,
                                    test_wells = NULL, nmax = 300, seed = 1,
                                    progress = NULL) {
  call <- match.call()
  if (!is.null(spacing)) .validate_number(spacing, "spacing", lower = 0)
  .validate_number(exclusion, "exclusion", lower = 0, inclusive = TRUE)
  if (!is.numeric(pair_range) || length(pair_range) != 2L || any(!is.finite(pair_range)) ||
      pair_range[1] < 0 || pair_range[1] >= pair_range[2]) {
    .ps_abort("`pair_range` must be two increasing nonnegative numbers.", "potentiomap_input_error")
  }
  .validate_integer(maximum_tests, "maximum_tests", lower = 0)
  .validate_integer(minimum_training, "minimum_training", lower = 2)
  .validate_integer(nmax, "nmax", lower = 0); .validate_integer(seed, "seed", lower = 0)
  pts <- .ps_standard_points(points); .require_projected(pts, "points")
  vals <- terra::values(pts); xy <- terra::crds(pts); head <- vals$Z; n <- nrow(pts)
  if (n < 3L) .ps_abort("At least three wells are required.", "potentiomap_input_error")
  if (any(!is.finite(head))) .ps_abort("Every well needs a finite head.", "potentiomap_input_error")
  if (anyDuplicated(xy)) {
    .ps_abort("Some wells share a location. Keep one well at each location.", "potentiomap_input_error")
  }
  land <- .ps_land_at_wells(pts, land_surface)
  if (is.null(spacing)) {
    hull <- sf::st_convex_hull(sf::st_multipoint(xy))
    spacing <- sqrt(as.numeric(sf::st_area(sf::st_sfc(hull))) / n)
    if (!is.finite(spacing) || spacing <= 0) {
      .ps_abort("The wells lie on one line, so supply `spacing`.", "potentiomap_input_error")
    }
  }
  notes <- list()
  note <- function(text) {
    notes[[length(notes) + 1L]] <<- .ps_condition(text, "potentiomap_land_surface_warning", "warning")
    .ps_warn(text, "potentiomap_land_surface_warning")
  }
  above <- sum(head > land)
  if (above > n / 2) {
    note(sprintf("Head is above land surface at %d of %d wells. Check that both use the same unit and vertical datum.", above, n))
  }

  distance <- as.matrix(stats::dist(xy)); diag(distance) <- Inf
  nearest <- apply(distance, 1L, which.min)
  pairs <- unique(cbind(pmin(seq_len(n), nearest), pmax(seq_len(n), nearest)))
  neighbor <- data.frame(
    well_1 = vals$Name[pairs[, 1]], well_2 = vals$Name[pairs[, 2]],
    distance = distance[pairs], head_difference = head[pairs[, 1]] - head[pairs[, 2]],
    land_difference = land[pairs[, 1]] - land[pairs[, 2]], stringsAsFactors = FALSE
  )
  if (sum(neighbor$land_difference^2) <= 0) {
    .ps_abort("Land surface does not differ between neighboring wells.", "potentiomap_input_error")
  }
  rise <- sum(neighbor$head_difference * neighbor$land_difference) / sum(neighbor$land_difference^2)

  apart <- which(distance > pair_range[1] * spacing & distance < pair_range[2] * spacing &
                   upper.tri(distance), arr.ind = TRUE)
  left_over <- (head[apart[, 1]] - head[apart[, 2]]) - rise * (land[apart[, 1]] - land[apart[, 2]])
  scatter <- if (nrow(apart)) sqrt(mean(left_over^2) / 2) else NA_real_
  if (!nrow(apart)) note("No pairs of wells lie within `pair_range`, so the scatter and the ratio are missing.")

  land_points <- pts; vals$Z <- land; terra::values(land_points) <- vals
  remaining <- function(i) setdiff(which(distance[i, ] > exclusion * spacing), i)
  eligible <- function(i) {
    left <- remaining(i)
    length(left) >= minimum_training &&
      .ps_holdout_support(land_points[left], land_points[i], land[i])$inside_training_hull
  }
  if (is.null(test_wells)) {
    .ps_local_rng(); set.seed(seed)
    tested <- integer()
    for (i in sample.int(n)) {
      if (length(tested) >= maximum_tests) break
      if (eligible(i)) tested <- c(tested, i)
    }
    tested <- sort(tested)
  } else {
    tested <- match(as.character(test_wells), vals$Name)
    if (!length(tested) || anyNA(tested) || anyDuplicated(tested)) {
      .ps_abort("`test_wells` must be unique names of wells in `points`.", "potentiomap_input_error")
    }
    few <- vapply(tested, function(i) length(remaining(i)) < minimum_training, logical(1))
    if (any(few)) {
      .ps_abort(sprintf("%d of the `test_wells` leave fewer than %d wells.", sum(few), minimum_training),
                "potentiomap_input_error")
    }
  }
  captured <- list()
  tests <- lapply(seq_along(tested), function(k) {
    i <- tested[k]; left <- remaining(i); id <- sprintf("run_%05d", k)
    .ps_progress(progress, k, length(tested), id, "started")
    run <- .ps_capture_run(.ps_direct_predict(land_points[left], land_points[i], "OK",
                                              list(kriging_control = list(nmax = nmax))))
    found <- c(run$warnings, if (!is.null(run$error)) list(run$error))
    if (length(found)) captured[[length(captured) + 1L]] <<- .ps_condition_rows(found, "ps_land_surface_benefit", method = "OK", run_id = id)
    predicted <- if (is.null(run$error)) run$value$predicted else NA_real_
    .ps_progress(progress, k, length(tested), id, if (is.finite(predicted)) "success" else "failed")
    data.frame(well = vals$Name[i], x = xy[i, 1], y = xy[i, 2], land_surface = land[i],
               predicted_land_surface = predicted, wells_left = length(left),
               nearest_distance = min(distance[i, left]), stringsAsFactors = FALSE)
  })
  tests <- if (length(tests)) do.call(rbind, tests) else data.frame()
  rownames(tests) <- NULL
  used <- if (nrow(tests)) is.finite(tests$predicted_land_surface) else logical()
  relief <- if (any(used)) sqrt(mean((tests$predicted_land_surface - tests$land_surface)[used]^2)) else NA_real_
  if (!any(used)) {
    note("No well could be tested, so the unsampled relief and the ratio are missing. Lower `minimum_training` only if the network is small.")
  } else if (any(!used)) {
    note(sprintf("Land surface could not be predicted at %d of %d test wells.", sum(!used), length(used)))
  }
  ratio <- if (is.finite(scatter) && is.finite(relief)) sqrt(1 + (rise * relief / scatter)^2) else NA_real_

  summary <- data.frame(wells = n, spacing = spacing, head_rise = rise, unsampled_relief = relief,
                        head_scatter = scatter, expected_ratio = ratio,
                        neighbor_pairs = nrow(neighbor), spacing_pairs = nrow(apart), test_wells = sum(used))
  conditions <- do.call(rbind, c(list(.ps_condition_rows(notes, "ps_land_surface_benefit")), captured))
  .ps_new_result(list(neighbor_pairs = neighbor, relief_tests = tests),
                 "potentiomap_land_surface_benefit", call,
                 settings = list(land_surface = if (is.character(land_surface)) land_surface else "raster",
                                 exclusion = exclusion, pair_range = pair_range,
                                 maximum_tests = maximum_tests, minimum_training = minimum_training,
                                 test_wells = test_wells, nmax = nmax),
                 metadata = .ps_surface_metadata(pts), conditions = conditions,
                 warnings = vapply(notes, conditionMessage, character(1)),
                 summary = summary, seed = seed)
}

.ps_land_at_wells <- function(points, land_surface) {
  if (inherits(land_surface, "SpatRaster")) {
    r <- .as_surface(land_surface, "land_surface"); .require_crs(r, "land_surface")
    if (!.same_crs(points, r)) {
      .ps_abort("`points` and `land_surface` must use the same CRS.", "potentiomap_crs_error")
    }
    land <- terra::extract(r, points, method = "bilinear")[[2]]
  } else {
    column <- .ps_scalar_character(land_surface, "land_surface")
    if (!column %in% names(points)) {
      .ps_abort(sprintf("Column `%s` was not found in `points`.", column), "potentiomap_input_error")
    }
    land <- terra::values(points)[[column]]
    if (!is.numeric(land)) .ps_abort(sprintf("Column `%s` must be numeric.", column), "potentiomap_input_error")
  }
  missing <- sum(!is.finite(land))
  if (missing) {
    .ps_abort(sprintf("Land surface is missing at %d of %d wells.", missing, length(land)),
              "potentiomap_input_error")
  }
  as.numeric(land)
}

#' @export
as.data.frame.potentiomap_land_surface_benefit <- function(x, ...) x$summary
