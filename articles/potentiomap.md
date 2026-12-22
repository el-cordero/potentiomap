# Get started

This guide takes a table of wells to a finished potentiometric map. It
uses 32 made-up wells that ship with the package, so you can paste every
line and get the same result. It takes about five minutes.

[Install the package](https://el-cordero.github.io/potentiomap/) first,
then load it:

``` r

library(potentiomap)
```

## 1. Start with a table of wells

You need coordinates, a groundwater elevation, and a name for each well.

``` r

head(synthetic_wells[, c("well_id", "x", "y", "gw_elevation")], 4)
#>   well_id      x       y gw_elevation
#> 1   MW-01 502849 4641228        166.7
#> 2   MW-02 502914 4642016        165.5
#> 3   MW-03 500994 4640210        171.4
#> 4   MW-04 502600 4642407        165.7
```

[`ps_make_points()`](https://el-cordero.github.io/potentiomap/reference/ps_make_points.md)
turns the table into map points. Say which columns to use, which
coordinate system the coordinates are in, and what unit the heads are
in.

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)
```

The coordinate system must be projected, such as UTM or State Plane.
Longitude and latitude won’t work, because distances in degrees are not
distances on the ground. If you measured depth to water instead of
elevation, see [Prepare your
data](https://el-cordero.github.io/potentiomap/articles/prepare-data.html).

## 2. Interpolate a surface

``` r

result <- ps_interpolate(
  wells,
  methods = "TPS",
  grid_res = 50,
  mask = ps_sample_aoi(),
  return = "result"
)
#> Warning: TPS GCV selected lambda 1.81248e-05 at a search boundary; inspect sensitivity
#> and prediction support.
```

- `methods = "TPS"` fits a thin-plate spline. You can also use `"IDW"`,
  `"OK"`, and `"UK"`, or several at once.
- `grid_res` is the cell size in map units, here 50 m.
- `mask` trims the map to your study area.

The warning is worth reading. The spline chose the least smoothing it
was allowed, so this surface follows the wells very closely. That suits
clean data like these. With noisy field data, check whether it follows
measurement error.

## 3. Draw the map

``` r

plot(result, arrows = TRUE)
```

![Map of a potentiometric surface, red where head is high in the
southwest and blue where it is low in the northeast, with one-metre
contours, 32 wells, and arrows pointing toward lower
head.](potentiomap_files/figure-html/first-map-1.png)

Head falls from the southwest (red) to the northeast (blue). The arrows
point down the modeled gradient, and longer arrows mean a steeper
gradient. They don’t show groundwater velocity or travel time.

## 4. See where the map is well supported

A map fills every cell, including cells far from any well. Prediction
support shows which parts your wells actually back up.

``` r

support <- ps_prediction_support(
  wells,
  surface = result$surfaces$TPS,
  max_distance = 600
)
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
plot(support)
```

![Map classing cells as supported, outside the wells, or too far from a
well. Most of the area inside the ring of wells is
supported.](potentiomap_files/figure-html/support-map-1.png)

The 600 m limit is a choice made for this example. Pick one that suits
your site and say so in your report.

## 5. Export for GIS

``` r

files <- ps_export_surfaces(
  result,
  out_dir = file.path(tempdir(), "potentiomap"),
  out_stub = "site",
  points = wells,
  vector_format = "gpkg"
)
basename(unlist(files[1, c("raster", "contours", "quicklook")]))
#> [1] "site_TPS_surface.tif"   "site_TPS_contours.gpkg" "site_TPS_quicklook.png"
```

You now have a GeoTIFF surface, GeoPackage contours, and a PNG map.

## Where to go next

| You want to | Read |
|:---|:---|
| Use depth to water, feet, or a DEM | [Prepare your data](https://el-cordero.github.io/potentiomap/articles/prepare-data.html) |
| Pick an interpolation method and defend it | [Choose a method](https://el-cordero.github.io/potentiomap/articles/choose-a-method.html) |
| Control contours and arrows | [Contours and arrows](https://el-cordero.github.io/potentiomap/articles/contours-and-arrows.html) |
| Put uncertainty on the map | [How far to trust a map](https://el-cordero.github.io/potentiomap/articles/trust.html) |
| See it on real USGS data | [Hot Springs case study](https://el-cordero.github.io/potentiomap/articles/hot-springs.html) |
