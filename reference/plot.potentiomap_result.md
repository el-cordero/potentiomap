# Plot an interpolation result

Draws a finished map from a structured result in one call: surface,
contours, observations, and optionally hydraulic-gradient arrows.

## Usage

``` r
# S3 method for class 'potentiomap_result'
plot(
  x,
  method = NULL,
  interval = NULL,
  arrows = FALSE,
  label_points = FALSE,
  title = NULL,
  ...
)
```

## Arguments

- x:

  A `potentiomap_result`.

- method:

  Method to draw. Defaults to the first.

- interval:

  Contour interval, or `NULL` for a readable interval chosen from the
  surface range. Use `NA` to omit contours.

- arrows:

  Draw checked hydraulic-gradient arrows.

- label_points:

  Label the observations.

- title:

  Plot title.

- ...:

  Additional arguments passed to
  [`ps_quicklook()`](https://el-cordero.github.io/potentiomap/reference/ps_quicklook.md).

## Value

Invisibly returns `x`.

## Examples

``` r
data("synthetic_wells")
pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
                      "well_id", "EPSG:26916")
result <- ps_interpolate(pts, methods = "IDW", grid_res = 100,
                         return = "result")
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
plot(result)
```
