# Plot prediction support

Maps where a surface is backed by nearby observations and where it is
extrapolated or otherwise limited.

## Usage

``` r
# S3 method for class 'potentiomap_support'
plot(x, points = TRUE, main = "Prediction support", ...)
```

## Arguments

- x:

  A `potentiomap_support` result from
  [`ps_prediction_support()`](https://el-cordero.github.io/potentiomap/reference/ps_prediction_support.md).

- points:

  Draw the observations.

- main:

  Plot title.

- ...:

  Additional arguments passed to
  [`terra::plot()`](https://rspatial.github.io/terra/reference/plot.html).

## Value

Invisibly returns `x`.

## Examples

``` r
data("synthetic_wells")
pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
                      "well_id", "EPSG:26916")
surface <- ps_interpolate(pts, methods = "IDW", grid_res = 200)$IDW
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
plot(ps_prediction_support(pts, surface = surface, max_distance = 700))
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
```
