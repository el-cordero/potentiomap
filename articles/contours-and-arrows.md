# Contours and arrows

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)

surface <- ps_interpolate(wells, methods = "TPS", grid_res = 50,
                          mask = ps_sample_aoi())$TPS
```

## Contours

Give an interval, or list the exact levels you need.

``` r

contours <- ps_contours(surface, interval = 1)
exact <- ps_contours(surface, levels = c(166, 168.5, 171))
```

If you ask for a level the surface never reaches, you get a warning. A
contour never goes missing silently.

## Dash the uncertain parts

Hand-drawn maps use dashed contours where data are thin.
[`ps_contour_support()`](https://el-cordero.github.io/potentiomap/reference/ps_contour_support.md)
does the same by rule, using distance to the nearest well.

``` r

classed <- suppressWarnings(ps_contour_support(
  contours, points = wells, surface = surface,
  supported_distance = 350, approximate_distance = 700
))
plot(classed, label_levels = TRUE, col = "#1f5f8b", lwd = 2)
terra::points(wells, pch = 21, bg = "white")
```

![Contours drawn solid near wells, dashed farther away, and dotted
beyond, with wells shown as
points.](contours-and-arrows_files/figure-html/support-contours-1.png)

Solid means within 350 m of a well, dashed within 700 m, and dotted
beyond that. A line outside the ring of wells is never drawn solid. The
distances are your call, so put them in the legend or caption. To scale
them to your network, set
`distance_reference = "median_nearest_neighbor"` and give multiples of
the typical well spacing.

These classes describe data coverage, not probability. For probability,
see [How far to trust a
map](https://el-cordero.github.io/potentiomap/articles/trust.html).

## Gradient arrows

``` r

flow <- ps_flow_arrows(surface, res_factor = 6, scale = 150, endpoint_action = "shorten")
ps_quicklook(surface, contours = contours, points = wells, arrows = flow,
             label_points = FALSE, title = "Hydraulic gradient")
```

![Potentiometric surface with contours and arrows pointing from high
head in the southwest to low head in the
northeast.](contours-and-arrows_files/figure-html/arrows-1.png)

- `res_factor` sets spacing: one arrow every 6 cells here.
- `scale` sets length. It only changes how the arrows look.
- `endpoint_action = "shorten"` trims any arrow whose tip would leave
  the map or land on higher head.

``` r

flow$validation_summary[, c("arrows_generated", "downhill_pass", "shortened")]
#>   arrows_generated downhill_pass shortened
#> 1               93            93         4
```

The gradient itself is in `flow$raster$igrad`, as metres of drop per
metre. If your heads are in feet and your map is in metres, name the
unit when you [prepare the
data](https://el-cordero.github.io/potentiomap/articles/prepare-data.html)
and the conversion is handled.

``` r

signif(terra::global(flow$raster$igrad, quantile, na.rm = TRUE), 2)
#>           X0.  X25.   X50.   X75.  X100.
#> igrad 0.00045 0.002 0.0024 0.0032 0.0056
```

Arrows show the direction of the modeled gradient. Real flow also
depends on hydraulic conductivity, porosity, and anisotropy, so don’t
read them as velocity or as paths a contaminant would follow.

## Smoothing

[`ps_smooth_surface()`](https://el-cordero.github.io/potentiomap/reference/ps_smooth_surface.md)
averages neighboring cells to calm jagged contours.

``` r

smoothed <- ps_smooth_surface(surface, window_size = 5)
max(abs(terra::values(smoothed - surface)), na.rm = TRUE)
#> [1] 0.2039
```

That number is the largest change in head, in metres. Smoothing is for
looks, so keep the original and say in the caption that you smoothed.
