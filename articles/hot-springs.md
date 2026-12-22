# Case study: Hot Springs, Arkansas

Real wells are less tidy than synthetic ones. This study maps 36 wells
in the Stanley Shale east of Hot Springs, Arkansas, measured by the USGS
in July and August 2017.

The data come from USGS release
[10.5066/F7TD9WK0](https://doi.org/10.5066/F7TD9WK0), which supports
[Scientific Investigations Map 3444](https://doi.org/10.3133/sim3444).
Download the [prepared
table](https://el-cordero.github.io/potentiomap/downloads/usgs_hot_springs_stanley_shale_2017.csv)
and the [script that built
it](https://el-cordero.github.io/potentiomap/downloads/prepare_usgs_hot_springs.R).

``` r

usgs <- read.csv("usgs_hot_springs_stanley_shale_2017.csv",
                 colClasses = c(site_id = "character"))
```

``` r

range(as.Date(usgs$measurement_date))
#> [1] "2017-07-24" "2017-08-01"
range(usgs$groundwater_elevation_ft_navd88)
#> [1] 443 672
```

The measurements took nine days, close enough to a snapshot for this
purpose. Heads span about 230 ft, so expect steep gradients.

## Load and project

Coordinates are longitude and latitude on NAD83, and heads are feet
above NAVD 88.

``` r

raw <- terra::vect(usgs, geom = c("longitude_nad83", "latitude_nad83"), crs = "EPSG:4269")
wells <- ps_make_points(
  terra::project(raw, "EPSG:26915"),
  value = "groundwater_elevation_ft_navd88", name_col = "site_id",
  head_unit = "ft", vertical_datum = "NAVD 88"
)
area <- terra::buffer(terra::convHull(wells), 350)
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
```

The buffered outline only limits the drawing. It is not an aquifer
boundary.

## Test the methods first

``` r

test <- ps_validate(wells, design = "loocv", prediction_mode = "direct")
ps_compare_methods(test, "rmse")$ranking[, c("method", "me", "mae", "rmse", "rank")]
#>   method      me   mae  rmse rank
#> 1    IDW  0.5478 26.06 36.39    1
#> 2     OK  0.4359 26.80 39.37    3
#> 3    TPS 13.3737 28.70 83.27    4
#> 4     UK  6.2928 25.63 37.92    2
```

This is the most useful table in the study. IDW and both kriging methods
miss by about 26 ft on average. The thin-plate spline, which did best on
the tidy synthetic wells, does worst here. Its average miss is similar,
but its RMSE is twice as large, which means something is missed very
badly. The next map shows where.

``` r

pair <- suppressWarnings(ps_validate(wells, methods = c("TPS", "OK"), design = "loocv",
                                     prediction_mode = "direct"))
ps_validation_plot(pair, "residual_map")
```

![Leave-one-out errors for TPS and ordinary kriging. The largest TPS
circle is the isolated northern
well.](hot-springs_files/figure-html/hot-springs-residuals-1.png)

``` r

worst <- pair$predictions[order(-abs(pair$predictions$residual)), ]
head(worst[, c("method", "record_id", "residual", "nearest_training_distance")], 4)
#>    method       record_id residual nearest_training_distance
#> 47    TPS 343447092594601   477.50                      4040
#> 58     OK 343259092581501  -138.67                      1106
#> 57    TPS 343259092581501   -92.53                      1106
#> 48     OK 343447092594601   -87.12                      4040
```

One well is off by 478 ft. It stands 4 km from its nearest neighbor, and
the spline carried a local slope all the way out to it. Kriging missed
the same well by 87 ft. We’ll map with ordinary kriging.

## Map it

``` r

result <- ps_interpolate(
  wells, methods = c("OK", "TPS"), grid_res = 50, mask = area, return = "result"
)
plot(result, method = "OK", interval = 50, arrows = TRUE,
     title = "Stanley Shale, summer 2017 (ft above NAVD 88)")
```

![Potentiometric map of the Stanley Shale near Hot Springs with 50-foot
contours, 36 wells, and gradient
arrows.](hot-springs_files/figure-html/hot-springs-map-1.png)

A 50 ft interval suits the size of the errors. Ten-foot contours would
look better and mean less. The pale area in the north is kriging falling
back toward the average where there are no wells. It isn’t evidence of
flat water levels.

## See where it holds up

``` r

spread <- ps_method_disagreement(result, gradient = FALSE)
terra::plot(spread$rasters$range, main = "Difference between TPS and kriging (ft)",
            col = hcl.colors(64, "Purples 3", rev = TRUE))
terra::points(wells, pch = 21, bg = "white")
```

![Difference between thin-plate spline and kriging maps, small near
wells and largest in the empty northern
part.](hot-springs_files/figure-html/hot-springs-disagreement-1.png)

The two maps differ by more than 150 ft in the empty northern half,
where one well anchors a large area. Near the clustered wells they
agree. Show the north as approximate, or trim it off.

## Gradient in proper units

Heads are in feet and the grid is in metres. Because the head unit was
declared, the gradient comes out as a plain ratio:

``` r

gradient <- ps_flow_arrows(result$surfaces$OK, endpoint_action = "none")$raster$igrad
signif(terra::global(gradient, quantile, na.rm = TRUE), 2)
#>           X0.   X25.  X50.  X75. X100.
#> igrad 1.1e-05 0.0087 0.014 0.022 0.081
```

## What this is not

The USGS map used more wells, geologic structure, streams, and expert
judgment. This example shows a workflow. It does not replace the
published interpretation.
