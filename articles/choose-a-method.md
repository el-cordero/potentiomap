# Choose a method

There is no best interpolation method. There is a best-supported choice
for your wells and your purpose, and you can show how you reached it.
This guide compares the four built-in methods, tests them, and tunes
one.

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)
```

## The four methods

| Method | What it does | Watch for |
|:---|:---|:---|
| `"TPS"` thin-plate spline | Fits one smooth, flexible sheet | Can overshoot beyond the wells |
| `"IDW"` inverse distance | Averages wells, weighting near ones more | Bullseyes around wells; never exceeds measured heads |
| `"OK"` ordinary kriging | Weights wells by a fitted variogram | Needs enough well pairs to fit one |
| `"UK"` universal kriging | Kriging around a curved regional trend | Trend can run away at the edges |

``` r

fits <- ps_interpolate(
  wells, methods = c("TPS", "IDW", "OK", "UK"),
  grid_res = 75, mask = ps_sample_aoi(), return = "result"
)
```

``` r

shared <- range(sapply(fits$surfaces, terra::minmax))
par(mfrow = c(2, 2))
for (m in names(fits$surfaces)) {
  plot(fits, method = m, interval = 1, range = shared, title = m)
}
```

![Four maps of the same wells. TPS, OK, and UK give similar smooth
contours. IDW shows closed contours around individual
wells.](choose-a-method_files/figure-html/four-maps-1.png)

All four agree on the overall slope. IDW draws rings around single
wells, which is a feature of the method and not of the aquifer.

## Test them on your own wells

Hide some wells, predict them from the rest, and measure the miss. That
is cross-validation, and
[`ps_validate()`](https://el-cordero.github.io/potentiomap/reference/ps_validate.md)
runs it.

``` r

loo <- ps_validate(wells, design = "loocv", prediction_mode = "direct")
ps_compare_methods(loo, metric = "rmse")$ranking[, c("method", "me", "mae", "rmse", "rank")]
#>   method        me    mae   rmse rank
#> 1    IDW -0.053579 0.5662 0.7881    4
#> 2     OK -0.007262 0.2307 0.3258    3
#> 3    TPS -0.027507 0.1972 0.2464    1
#> 4     UK -0.058078 0.2261 0.3213    2
```

Leaving out one well at a time asks: *how well do I predict a gap inside
my network?* Leaving out whole blocks asks a harder question: *how well
do I predict an area with no wells?*

``` r

blocks <- ps_validate(wells, design = "spatial_block", folds = 5,
                      prediction_mode = "direct", seed = 1)
ps_compare_methods(blocks, metric = "rmse")$ranking[, c("method", "rmse", "rank")]
#>   method   rmse rank
#> 1    IDW 1.4768    4
#> 2     OK 0.6637    3
#> 3    TPS 0.2560    1
#> 4     UK 0.2909    2
```

Here the error of IDW and ordinary kriging roughly doubles, because
neither knows about the regional slope once the nearby wells are gone.
Use the design that matches how the map will be used, and report which
one you used.

Then look at where the errors are:

``` r

two <- ps_validate(wells, methods = c("TPS", "IDW"), design = "loocv",
                   prediction_mode = "direct")
ps_validation_plot(two, "residual_map")
```

![Maps of leave-one-out errors for TPS and IDW. IDW errors are larger
and clustered by sign, while TPS errors are smaller and
mixed.](choose-a-method_files/figure-html/residuals-1.png)

Circles grow with the size of the miss. Open circles are wells outside
the ring of the others. Same-colored clusters mean the method is missing
something systematic.

## Tune one method

[`ps_tune_interpolation()`](https://el-cordero.github.io/potentiomap/reference/ps_tune_interpolation.md)
tries settings and scores each the same way.

``` r

tuned <- ps_tune_interpolation(
  wells, method = "IDW",
  candidates = list(idw_power = c(1, 2, 3), idw_nmax = c(6, 12)),
  inner_design = "loocv", metric = "rmse", grid_res = 100
)
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
tuned$candidates[, c("idw_power", "idw_nmax", "metric", "selected")]
#>   idw_power idw_nmax metric selected
#> 1         1        6 0.6461    FALSE
#> 2         2        6 0.6163    FALSE
#> 3         3        6 0.6166    FALSE
#> 4         1       12 0.6997    FALSE
#> 5         2       12 0.6229    FALSE
#> 6         3       12 0.6097     TRUE
```

The winning score is flattering, because the same wells picked the
setting and graded it. Set `outer_design = "kfold"` to grade the whole
procedure on wells it never saw.

## Settings that matter

- **`grid_res`**: cell size. Halving it quadruples the cells and adds no
  information. A fifth of your typical well spacing is a sensible start.
- **`mask`**: your study area. Without one, the map fills a rectangle
  around the wells.
- **`idw_power`, `idw_nmax`**: higher power means more local. `idw_nmax`
  limits how many nearby wells count. By default all of them do.
- **`tps_lambda`**: smoothing. Larger values stop honoring each well
  exactly.
- **`kr_cutoff`, `kr_width`**: variogram distance and lag, used with
  `kr_auto_cutoff = FALSE`.

For variograms, direction, and covariates, see [Kriging in
detail](https://el-cordero.github.io/potentiomap/articles/kriging.html).
