# Kriging in detail

Kriging weights wells using a variogram, a curve showing how differences
in head grow with distance. If the variogram is poor, so is the map.
This guide shows how to look at it before trusting the result.

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)
```

## Look at the variogram

``` r

v <- ps_variogram(wells, cutoff = 2500, width = 250)
head(v$empirical[, c("np", "dist", "gamma")])
#>   np   dist   gamma
#> 1 12  148.7 0.05525
#> 2 33  391.1 0.37015
#> 3 43  622.3 0.99909
#> 4 53  893.6 1.21401
#> 5 46 1124.3 2.67938
#> 6 62 1385.0 3.51166
```

`np` is the number of well pairs behind each point. Below about 30 pairs
the point is shaky, and with 32 wells the short distances always are.

``` r

models <- suppressWarnings(ps_variogram_compare(v, models = c("Sph", "Exp", "Gau")))
models$ranking[, c("model", "status", "singular", "weighted_sse", "nugget", "partial_sill", "range")]
#>   model  status singular weighted_sse  nugget partial_sill range
#> 1   Sph success    FALSE    5.623e-04 0.01291        39.32 19730
#> 2   Exp success    FALSE    1.759e-03 0.50219       150.34 45690
#> 3   Gau success    FALSE    4.015e-05 0.04134        19.31  3161
```

``` r

colors <- c(Sph = "#1f5f8b", Exp = "#c0504d", Gau = "#2f7f79")
plot(v$empirical$dist, v$empirical$gamma, pch = 21, bg = "white",
     cex = sqrt(v$empirical$np) / 4, xlim = c(0, 2500), ylim = c(0, max(v$empirical$gamma) * 1.1),
     xlab = "Distance between wells (m)", ylab = "Semivariance (m\u00b2)")
for (fit in models$fits) {
  line <- gstat::variogramLine(fit$fitted, maxdist = 2500)
  lines(line$dist, line$gamma, col = colors[fit$model], lwd = 2)
}
legend("topleft", names(colors), col = colors, lwd = 2, bty = "n")
```

![Semivariance rising steadily with distance and never levelling off,
with three fitted model
curves.](kriging_files/figure-html/variogram-plot-1.png)

This variogram keeps climbing and never levels off. The fitted ranges
are far longer than the distances in the data, so they mean nothing on
their own. That is the signature of a regional slope, which water levels
nearly always have. Either accept that ordinary kriging is only
describing local behavior, or model the slope with universal kriging.

## Model the slope

With `"UK"`, the default trend is a smooth curved surface. You can
choose a simpler one with a formula.

``` r

trended <- ps_interpolate(
  wells, methods = "UK", grid_res = 75, mask = ps_sample_aoi(), return = "result"
)
d <- ps_diagnostics(trended, "UK")
round(c(observed_range = d$observed_range, predicted_range = d$predicted_range,
        condition_number = d$condition_number), 1)
#>   observed_range  predicted_range condition_number 
#>              7.4             10.7              4.4
```

Compare the two ranges. If the predicted range is many times the
observed one, the trend has run away beyond the wells and the map should
not be used.

## Use something you know everywhere

If head follows land surface or distance to a river, that layer can
guide the map between wells. This is called external drift. The
covariate must cover every cell.

``` r

land <- terra::rast(
  synthetic_covariates[, c("x", "y", "land_surface")],
  type = "xyz", crs = "EPSG:26916"
)
inside <- wells[!is.na(terra::extract(land, wells)[[2]]), ]
grid <- terra::disagg(land, 2, method = "bilinear")
grid <- terra::trim(grid)
```

``` r

drift <- ps_interpolate(
  inside, methods = "UK", template = grid,
  trend = Z ~ land_surface, covariates = list(land_surface = grid),
  return = "result"
)
plot(drift, title = "Kriged head with land surface as a guide")
```

![Potentiometric surface kriged with land surface as a covariate,
falling from southwest to
northeast.](kriging_files/figure-html/drift-map-1.png)

Only do this when there is a physical reason for the link. A confined
aquifer may ignore topography completely.

[`ps_land_surface_benefit()`](https://el-cordero.github.io/potentiomap/reference/ps_land_surface_benefit.md)
checks this from the wells before you draw a map. The values must share
one unit and vertical datum.

``` r

benefit <- ps_land_surface_benefit(inside, land, minimum_training = 10)
benefit$summary[, c("head_rise", "unsampled_relief", "head_scatter", "expected_ratio")]
#>   head_rise unsampled_relief head_scatter expected_ratio
#> 1   0.06526          0.02968       0.6455              1
```

`head_rise` is how far head rises for each metre of land surface between
neighboring wells. `unsampled_relief` is the relief the wells miss and
`head_scatter` is the variation that land surface does not explain.
`expected_ratio` combines them into the expected error of kriging heads
only, divided by the error with land surface included.

The ratio is 1 here, so land surface should not improve this map.
Neighboring heads barely follow it, and the wells already describe its
shape. A ratio well above 1 is a reason to try land surface and then to
check it on withheld wells.

## Check for direction

Heads can be more alike along a valley than across it.

``` r

direction <- suppressWarnings(ps_anisotropy(wells, minimum_pairs = 20))
direction$summary[, c("major_continuity_direction", "minor_to_major_range_ratio", "usable_directions")]
#>   major_continuity_direction minor_to_major_range_ratio usable_directions
#> 1                          0                    0.09903                 4
```

Directions are degrees clockwise from north. Splitting 32 wells into
four directions leaves few pairs in each, and a regional slope can look
like direction, so treat this as a hint. It is never applied unless you
pass it with `anisotropy =`. If you do, check that it improves
[validation](https://el-cordero.github.io/potentiomap/articles/choose-a-method.md).

## When the fit warns you

“No convergence” means the automatic variogram fit stopped before
settling. The map is still drawn. Look at the variogram, try another
`kr_cutoff`, or supply your own model with
`variogram_model = gstat::vgm(...)`.
