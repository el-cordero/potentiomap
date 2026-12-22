#' Structured potentiometric-surface result
#'
#' A `potentiomap_result` is the opt-in return from
#' `ps_interpolate(..., return = "result")`. It retains the ordinary named
#' surface list together with method diagnostics and processing context.
#'
#' Fields are:
#'
#' - `surfaces`: named `SpatRaster` list.
#' - `diagnostics`: method-attributed fit and prediction diagnostics.
#' - `method_parameters`: interpolation controls used for each method.
#' - `input_summary`: observation counts, metadata, and dropped records.
#' - `observation_count`: retained observation count.
#' - `dropped_records`: summary of excluded input records.
#' - `grid_geometry`: output dimensions, resolution, extent, and cell count.
#' - `crs`: output coordinate reference system.
#' - `mask_summary`: whether and how a mask was supplied.
#' - `support`: optional result from [ps_prediction_support()].
#' - `conditions`: captured warnings and messages by method.
#' - `package_version`: potentiomap version.
#' - `call`: original interpolation call.
#'
#' @name potentiomap_result
NULL

#' @export
print.potentiomap_result <- function(x, ...) {
  cat("<potentiomap_result>\n")
  cat("  observations:", x$observation_count, "\n")
  cat("  methods:", paste(names(x$surfaces), collapse = ", "), "\n")
  statuses <- vapply(x$diagnostics, function(z) z$return_status %||% "unknown",
                     character(1))
  cat("  status:", paste(paste0(names(statuses), "=", statuses),
                          collapse = ", "), "\n")
  if (!is.null(x$support)) cat("  prediction support: available\n")
  invisible(x)
}

#' @export
summary.potentiomap_result <- function(object, ...) {
  ranges <- lapply(object$surfaces, function(r) {
    z <- terra::values(r, mat = FALSE)
    z <- z[is.finite(z)]
    if (length(z)) c(minimum = min(z), maximum = max(z)) else c(minimum = NA, maximum = NA)
  })
  out <- list(
    observation_count = object$observation_count,
    methods = names(object$surfaces),
    surface_ranges = do.call(rbind, ranges),
    statuses = vapply(object$diagnostics,
                      function(z) z$return_status %||% "unknown", character(1)),
    condition_count = if (is.null(object$conditions)) 0L else nrow(object$conditions),
    support_summary = if (is.null(object$support)) NULL else object$support$summary
  )
  class(out) <- "summary.potentiomap_result"
  out
}

#' @export
print.summary.potentiomap_result <- function(x, ...) {
  cat("potentiomap interpolation summary\n")
  cat("  observations:", x$observation_count, "\n")
  cat("  methods:", paste(x$methods, collapse = ", "), "\n")
  print(x$surface_ranges)
  cat("  captured conditions:", x$condition_count, "\n")
  invisible(x)
}

#' Plot an interpolation result
#'
#' Draws a finished map from a structured result in one call: surface, contours,
#' observations, and optionally hydraulic-gradient arrows.
#'
#' @param x A `potentiomap_result`.
#' @param method Method to draw. Defaults to the first.
#' @param interval Contour interval, or `NULL` for a readable interval chosen
#'   from the surface range. Use `NA` to omit contours.
#' @param arrows Draw checked hydraulic-gradient arrows.
#' @param label_points Label the observations.
#' @param title Plot title.
#' @param ... Additional arguments passed to [ps_quicklook()].
#'
#' @return Invisibly returns `x`.
#' @export
#'
#' @examples
#' data("synthetic_wells")
#' pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
#'                       "well_id", "EPSG:26916")
#' result <- ps_interpolate(pts, methods = "IDW", grid_res = 100,
#'                          return = "result")
#' plot(result)
plot.potentiomap_result <- function(x, method = NULL, interval = NULL,
                                    arrows = FALSE, label_points = FALSE,
                                    title = NULL, ...) {
  method <- method %||% names(x$surfaces)[1]
  if (!is.character(method) || length(method) != 1L ||
      !method %in% names(x$surfaces)) {
    .ps_abort(sprintf("Method is not in this result; available: %s.",
                      paste(names(x$surfaces), collapse = ", ")),
              "potentiomap_input_error")
  }
  .ps_scalar_logical(arrows, "arrows")
  surface <- x$surfaces[[method]]
  if (is.null(interval)) {
    steps <- diff(pretty(terra::minmax(surface)[, 1], n = 8))
    interval <- if (length(steps) && steps[1] > 0) steps[1] else NA
  }
  contours <- if (is.na(interval)) NULL else ps_contours(surface, interval = interval)
  symbols <- if (arrows) {
    span <- max(terra::nrow(surface), terra::ncol(surface))
    flow <- ps_flow_arrows(surface, res_factor = max(1L, round(span / 12)),
                           scale = 1, endpoint_action = "none")
    gradient <- terra::values(flow$points)$igrad
    typical <- stats::median(gradient[is.finite(gradient)])
    if (is.finite(typical) && typical > 0) {
      suppressWarnings(ps_flow_arrows(
        surface, res_factor = max(1L, round(span / 12)), scale = 0.55 / typical,
        endpoint_action = "shorten"
      ))
    }
  }
  unit <- .ps_surface_metadata(x)$head_unit
  ps_quicklook(
    surface, contours = contours, points = x$fits[[method]]$points,
    title = title %||% paste0(method, " potentiometric surface",
                              if (!is.null(unit)) paste0(" (", unit, ")")),
    label_points = label_points, arrows = symbols, ...
  )
  invisible(x)
}

#' Extract interpolation diagnostics
#'
#' @param x A `potentiomap_result`.
#' @param method Optional method name. When omitted, all method diagnostics are
#'   returned.
#'
#' @return A named diagnostic list, or one method-specific list.
#' @export
#'
#' @examples
#' data("synthetic_wells")
#' pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
#'                       "well_id", "EPSG:26916")
#' result <- ps_interpolate(pts, methods = "IDW", grid_res = 150,
#'                          return = "result")
#' ps_diagnostics(result, "IDW")
ps_diagnostics <- function(x, method = NULL) {
  if (!inherits(x, "potentiomap_result")) {
    .ps_abort("`x` must be a potentiomap_result.", "potentiomap_input_error")
  }
  if (is.null(method)) return(x$diagnostics)
  if (!is.character(method) || length(method) != 1L ||
      !method %in% names(x$diagnostics)) {
    .ps_abort(sprintf("No diagnostics are available for method `%s`.", method),
              "potentiomap_input_error")
  }
  x$diagnostics[[method]]
}

#' Extract interpolated surfaces
#'
#' @param x A `potentiomap_result` or named list of `SpatRaster` surfaces.
#'
#' @return A named list of `terra::SpatRaster` objects.
#' @export
#'
#' @examples
#' data("synthetic_wells")
#' pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
#'                       "well_id", "EPSG:26916")
#' result <- ps_interpolate(pts, methods = "IDW", grid_res = 150,
#'                          return = "result")
#' ps_surfaces(result)
ps_surfaces <- function(x) {
  if (inherits(x, "potentiomap_result")) return(x$surfaces)
  if (is.list(x) && length(x) && all(vapply(x, inherits, logical(1), "SpatRaster"))) {
    return(x)
  }
  .ps_abort("`x` must be a potentiomap_result or named SpatRaster list.",
            "potentiomap_input_error")
}
