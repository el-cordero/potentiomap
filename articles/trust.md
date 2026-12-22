# How far to trust a map

“How sure are you?” is three questions:

| Question | Tool | Units |
|:---|:---|:---|
| Are there wells nearby? | [`ps_prediction_support()`](https://el-cordero.github.io/potentiomap/reference/ps_prediction_support.md) | Classes you define |
| How uncertain is this model’s prediction? | [`ps_surface_uncertainty()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_uncertainty.md) | Head |
| Would another method say something else? | [`ps_method_disagreement()`](https://el-cordero.github.io/potentiomap/reference/ps_method_disagreement.md) | Head |

They can disagree. Report the one that answers the question you were
asked.

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)

aoi <- ps_sample_aoi()
fits <- ps_interpolate(wells, methods = c("OK", "TPS", "IDW"), grid_res = 75,
                       mask = aoi, return = "result")
```

## Are there wells nearby?

``` r

support <- ps_prediction_support(wells, surface = fits$surfaces$OK, max_distance = 500)
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
plot(support)
```

![Prediction support classes, with most of the area inside the wells
supported and the edges
limited.](trust_files/figure-html/coverage-1.png)

## How uncertain is this prediction?

Kriging gives a standard error for every cell.

``` r

kriged <- ps_surface_uncertainty(fits, approach = "kriging_variance")
terra::plot(kriged$standard_deviation, main = "Kriging standard error (m)",
            col = hcl.colors(64, "YlOrBr", rev = TRUE))
terra::points(wells, pch = 21, bg = "white")
```

![Map of kriging standard error, small near wells and largest along the
western edge.](trust_files/figure-html/kriging-error-1.png)

The error is low near wells and grows into the gaps. It assumes the
fitted variogram is right and knows nothing about survey errors, wrong
datums, or mixed aquifers. The true uncertainty is larger.

## Where could a contour really be?

A contour line looks exact. This shows the band where the 168 m contour
could plausibly sit.

``` r

band <- ps_contour_uncertainty(kriged, levels = 168, probability = 0.9,
                               method = "gaussian_pointwise", accept_gaussian = TRUE)
level <- band$levels[["168"]]
terra::plot(terra::ifel(level$pointwise_band, 1, NA), col = "#9fc3d6", legend = FALSE,
            main = "Where the 168 m contour could be (90%, cell by cell)")
terra::lines(level$central_contour, lwd = 2, col = "#1f5f8b")
terra::points(wells, pch = 21, bg = "white")
```

![A shaded band around the 168 metre contour, narrow between closely
spaced wells and wider in the
gaps.](trust_files/figure-html/contour-band-1.png)

The 90% applies to each cell on its own, not to the whole line at once.

## Chance of exceeding a level

Simulation draws many equally likely surfaces, which answers questions
such as “how likely is head above 170 m here?”

``` r

simulated <- ps_surface_uncertainty(
  fits, method = "OK", approach = "conditional_simulation",
  nsim = 100, exceedance_levels = 170, seed = 1
)
terra::plot(simulated$exceedance, main = "Chance that head is above 170 m",
            col = hcl.colors(64, "Blues 3", rev = TRUE), range = c(0, 1))
```

![Map of the probability that head exceeds 170 metres, near one in the
west and near zero in the east, with a narrow
transition.](trust_files/figure-html/exceedance-1.png)

## Would another method agree?

``` r

spread <- ps_method_disagreement(fits)
terra::plot(spread$rasters$range, main = "Highest minus lowest of three methods (m)",
            col = hcl.colors(64, "Purples 3", rev = TRUE))
terra::points(wells, pch = 21, bg = "white")
```

![Map of the range among three interpolated surfaces, small near wells
and larger toward the
edges.](trust_files/figure-html/disagreement-1.png)

``` r

spread$pairwise_summary[, c("method_a", "method_b", "mean_absolute_head_difference")]
#>   method_a method_b mean_absolute_head_difference
#> 1       OK      TPS                        0.1844
#> 2       OK      IDW                        0.6004
#> 3      TPS      IDW                        0.7597
```

Where methods differ, the map depends on your choice of method more than
on your data. Agreement is weaker evidence than it looks, since all
methods share the same wells and the same gaps.

## Does one setting drive the result?

[`ps_surface_sensitivity()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_sensitivity.md)
reruns the map under different settings and measures the change.

``` r

check <- ps_surface_sensitivity(
  wells, "IDW", scenarios = data.frame(idw_power = c(2, 1, 3), grid_res = 100)
)
check$comparisons[, c("scenario_id", "mean_absolute_difference", "maximum_absolute_difference")]
#>     scenario_id mean_absolute_difference maximum_absolute_difference
#> 1 scenario_0001                   0.0000                      0.0000
#> 2 scenario_0002                   0.6099                      1.7651
#> 3 scenario_0003                   0.2791                      0.8738
```
