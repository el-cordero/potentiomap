# Draw a potentiometric-surface map

Draws a surface with optional contours, observations, and
hydraulic-gradient arrows, on the current device or straight to a PNG.
Low heads are blue and high heads are red. Well labels that would
overprint an earlier label are skipped, so a crowded map stays readable.

## Usage

``` r
ps_quicklook(
  surface,
  contours = NULL,
  points = NULL,
  file = NULL,
  title = "Potentiometric surface",
  label_points = TRUE,
  width = 1600,
  height = 1200,
  res = 180,
  contour_units = NULL,
  label_contours = TRUE,
  overwrite = TRUE,
  arrows = NULL,
  col = grDevices::hcl.colors(64, "RdYlBu", rev = TRUE),
  ...
)
```

## Arguments

- surface:

  One-layer `SpatRaster`.

- contours:

  Optional contour `SpatVector` or contour result.

- points:

  Optional observation points.

- file:

  Optional PNG path. No file is written when `NULL`.

- title:

  Plot title.

- label_points:

  Label points with `Name` and `Z` when available.

- width, height, res:

  Positive PNG dimensions and resolution.

- contour_units:

  Optional units appended to contour labels.

- label_contours:

  Draw contour labels.

- overwrite:

  Overwrite `file` when it exists.

- arrows:

  Optional result of
  [`ps_flow_arrows()`](https://el-cordero.github.io/potentiomap/reference/ps_flow_arrows.md),
  or its `arrows` layer.

- col:

  Surface colors, ordered from low to high head.

- ...:

  Additional arguments passed to
  [`terra::plot()`](https://rspatial.github.io/terra/reference/plot.html)
  for the surface, such as `range` to share one color scale between
  maps.

## Value

Invisibly returns `file`.

## Examples

``` r
data("synthetic_wells")
pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
                      "well_id", "EPSG:26916")
surface <- ps_interpolate(pts, methods = "IDW", grid_res = 100)$IDW
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
ps_quicklook(
  surface, contours = ps_contours(surface), points = pts,
  arrows = ps_flow_arrows(surface, endpoint_action = "shorten"),
  title = "Synthetic IDW"
)
#> Warning: 1 hydraulic-gradient arrow endpoint(s) failed validation under `endpoint_action = "shorten"`.
```
