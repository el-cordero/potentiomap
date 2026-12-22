#' Find where wells support the map
#'
#' Classifies raster cells using the training-point convex hull, distance to the
#' nearest observation, an optional maximum distance, mask membership, and
#' finite prediction availability. The convex hull is a training-network
#' geometry, not an aquifer boundary. Predictions are described, not removed.
#'
#' Distance calculations require projected coordinates by default. An explicit
#' override reports that longitude/latitude degrees are not linear ground units.
#'
#' @param points Training observations as a point `SpatVector`, `sf` object, or
#'   object readable by `terra::vect()`.
#' @param surface Optional one-layer prediction `SpatRaster`.
#' @param template Optional one-layer template when `surface` is not supplied.
#' @param mask Optional polygon mask used to classify cells.
#' @param max_distance Optional positive distance threshold in projected map
#'   units.
#' @param allow_geographic Allow longitude/latitude calculations with a classed
#'   warning. The default is `FALSE`.
#'
#' @return A `potentiomap_support` list containing `rasters`, a reason-code
#'   `lookup` table, a cell-level `records` table, `summary`, the standardized
#'   training `points`, and `call`.
#'   Stable support classes are `supported`, `outside_training_hull`,
#'   `beyond_maximum_distance`, `outside_mask`, `prediction_unavailable`, and
#'   `multiple_limitations`.
#' @export
#'
#' @examples
#' data("synthetic_wells")
#' pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
#'                       "well_id", "EPSG:26916")
#' surface <- ps_interpolate(pts, methods = "IDW", grid_res = 200)$IDW
#' support <- ps_prediction_support(pts, surface = surface,
#'                                  max_distance = 1000)
#' support$summary
ps_prediction_support <- function(points, surface = NULL, template = NULL,
                                  mask = NULL, max_distance = NULL,
                                  allow_geographic = FALSE) {
  call <- match.call()
  pts <- .as_points(points)
  .require_projected(pts, "points", allow_geographic)
  if (nrow(pts) < 1L) {
    .ps_abort("At least one observation is required.", "potentiomap_input_error")
  }
  if (!is.null(max_distance)) {
    .validate_number(max_distance, "max_distance", lower = 0)
  }
  r <- if (!is.null(surface)) .as_surface(surface) else if (!is.null(template)) {
    .as_surface(template, "template")
  } else {
    .ps_abort("Supply `surface` or `template`.", "potentiomap_input_error")
  }
  .require_crs(r, "surface or template")
  if (!.same_crs(pts, r)) {
    .ps_abort("`points` and the raster must use the same CRS.",
              "potentiomap_crs_error")
  }
  base <- r
  terra::values(base) <- NA_real_
  hull <- terra::convHull(pts)
  hull_r <- terra::rasterize(hull, base, field = 1, background = 0,
                             touches = TRUE)
  names(hull_r) <- "inside_training_hull"

  nearest <- terra::distance(base, pts)
  names(nearest) <- "nearest_observation_distance"
  nearest_values <- terra::values(nearest, mat = FALSE)

  if (is.null(mask)) {
    mask_r <- base
    terra::values(mask_r) <- 1
  } else {
    m <- tryCatch(if (inherits(mask, "SpatVector")) mask else terra::vect(mask),
                  error = function(e) .ps_abort(
                    "`mask` must be a polygon object readable by terra.",
                    "potentiomap_input_error",
                    data = list(parent_message = conditionMessage(e))
                  ))
    if (terra::geomtype(m) != "polygons") {
      .ps_abort("`mask` must contain polygon geometry.", "potentiomap_input_error")
    }
    if (!.same_crs(m, r)) {
      .ps_abort("`mask` and the raster must use the same CRS.",
                "potentiomap_crs_error")
    }
    mask_r <- terra::rasterize(m, base, field = 1, background = 0,
                               touches = TRUE)
  }
  names(mask_r) <- "inside_mask"

  finite_r <- base
  finite_prediction <- if (is.null(surface)) rep(TRUE, terra::ncell(base)) else {
    is.finite(terra::values(r, mat = FALSE))
  }
  terra::values(finite_r) <- as.integer(finite_prediction)
  names(finite_r) <- "finite_prediction"

  distance_r <- base
  within_distance <- if (is.null(max_distance)) {
    rep(TRUE, terra::ncell(base))
  } else {
    is.finite(nearest_values) & nearest_values <= max_distance
  }
  terra::values(distance_r) <- as.integer(within_distance)
  names(distance_r) <- "within_maximum_distance"

  inside_hull <- terra::values(hull_r, mat = FALSE) == 1
  inside_mask <- terra::values(mask_r, mat = FALSE) == 1
  limits <- cbind(
    outside_training_hull = !inside_hull,
    beyond_maximum_distance = !within_distance,
    outside_mask = !inside_mask,
    prediction_unavailable = !finite_prediction
  )
  limits[is.na(limits)] <- TRUE
  # Sixteen combinations at most, so label each pattern once.
  pattern <- as.integer(limits %*% c(1, 2, 4, 8)) + 1L
  patterns <- lapply(0:15, function(k) colnames(limits)[bitwAnd(k, c(1L, 2L, 4L, 8L)) > 0L])
  support_class <- vapply(patterns, function(x) {
    if (!length(x)) "supported" else if (length(x) == 1L) x else "multiple_limitations"
  }, character(1))[pattern]
  reasons <- vapply(patterns, function(x) {
    if (!length(x)) "supported" else paste(x, collapse = ";")
  }, character(1))[pattern]
  stable_classes <- c(
    "supported", "outside_training_hull", "beyond_maximum_distance",
    "outside_mask", "prediction_unavailable", "multiple_limitations"
  )
  code <- match(support_class, stable_classes)
  class_r <- base
  terra::values(class_r) <- code
  names(class_r) <- "support_class_code"
  lookup <- data.frame(code = seq_along(stable_classes),
                       support_class = stable_classes,
                       stringsAsFactors = FALSE)
  records <- data.frame(
    cell = seq_len(terra::ncell(base)),
    inside_training_hull = inside_hull,
    nearest_observation_distance = nearest_values,
    within_maximum_distance = within_distance,
    inside_mask = inside_mask,
    finite_prediction = finite_prediction,
    support_class = support_class,
    support_reason = reasons,
    stringsAsFactors = FALSE
  )
  counts <- table(factor(support_class, levels = stable_classes))
  summary <- data.frame(
    support_class = stable_classes,
    cells = as.integer(counts),
    percent = 100 * as.integer(counts) / nrow(records),
    stringsAsFactors = FALSE
  )
  out <- list(
    rasters = c(hull_r, nearest, distance_r, mask_r, finite_r, class_r),
    lookup = lookup,
    records = records,
    summary = summary,
    max_distance = max_distance,
    points = pts,
    call = call
  )
  class(out) <- "potentiomap_support"
  out
}

#' @export
print.potentiomap_support <- function(x, ...) {
  cat("<potentiomap_support>\n")
  print(x$summary, row.names = FALSE)
  invisible(x)
}

#' Plot prediction support
#'
#' Maps where a surface is backed by nearby observations and where it is
#' extrapolated or otherwise limited.
#'
#' @param x A `potentiomap_support` result from [ps_prediction_support()].
#' @param points Draw the observations.
#' @param main Plot title.
#' @param ... Additional arguments passed to [terra::plot()].
#'
#' @return Invisibly returns `x`.
#' @export
#'
#' @examples
#' data("synthetic_wells")
#' pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
#'                       "well_id", "EPSG:26916")
#' surface <- ps_interpolate(pts, methods = "IDW", grid_res = 200)$IDW
#' plot(ps_prediction_support(pts, surface = surface, max_distance = 700))
plot.potentiomap_support <- function(x, points = TRUE,
                                     main = "Prediction support", ...) {
  .ps_scalar_logical(points, "points")
  colors <- c(
    supported = "#2f7f79", outside_training_hull = "#e3b56b",
    beyond_maximum_distance = "#cf7f4a", outside_mask = "#d9dee1",
    prediction_unavailable = "#f3f5f6", multiple_limitations = "#9b4a3c"
  )
  present <- x$summary$support_class[x$summary$cells > 0]
  labels <- c(
    supported = "Supported", outside_training_hull = "Outside wells",
    beyond_maximum_distance = "Too far from a well", outside_mask = "Outside mask",
    prediction_unavailable = "No prediction", multiple_limitations = "Several limits"
  )
  terra::plot(
    x$rasters[["support_class_code"]], type = "classes",
    levels = unname(labels[present]), col = unname(colors[present]),
    main = main, mar = c(3, 3, 2, 10), ...
  )
  if (points) terra::points(x$points, pch = 21, bg = "white", cex = 0.8)
  invisible(x)
}
