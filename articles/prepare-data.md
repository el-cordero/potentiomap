# Prepare your data

Most wrong potentiometric maps come from the input table: mixed units, a
missed measuring-point offset, or coordinates in the wrong system. This
guide covers the common ways to load water levels and the checks that
catch those mistakes.

## If you have groundwater elevations

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)
wells$Z[1:4]
#> [1] 166.7 165.5 171.4 165.7
```

The prepared points always hold head in a column called `Z` and the well
name in `Name`. The function also accepts `sf` and `terra` points, which
already know their coordinate system:

``` r

wells_sf <- sf::st_as_sf(synthetic_wells, coords = c("x", "y"), crs = 26916)
from_sf <- ps_make_points(wells_sf, value = "gw_elevation", name_col = "well_id",
                          head_unit = "m")
identical(from_sf$Z, wells$Z)
#> [1] TRUE
```

## If you have depth to water

Groundwater elevation is land-surface elevation minus depth to water.
[`ps_potentiometric_points()`](https://el-cordero.github.io/potentiomap/reference/ps_potentiometric_points.md)
does that sum. The land surface can come from three places.

**A column in the same table**, usually from a survey. This is the best
option.

``` r

from_column <- ps_potentiometric_points(
  synthetic_wells,
  x = "x", y = "y", depth_col = "depth_to_water",
  surface_col = "surface_elevation", name_col = "well_id",
  crs = "EPSG:26916", depth_unit = "m", surface_unit = "m"
)
```

**A DEM.** Any error in the DEM goes straight into your heads.

``` r

from_dem <- ps_potentiometric_points(
  synthetic_wells,
  x = "x", y = "y", depth_col = "depth_to_water",
  surface = synthetic_dem, name_col = "well_id",
  crs = "EPSG:26916", depth_unit = "m", surface_unit = "m"
)
summary(from_dem$Z - from_column$Z)
#>     Min.  1st Qu.   Median     Mean  3rd Qu.     Max. 
#> -0.05177 -0.01715  0.01033  0.00925  0.03533  0.07924
```

**A separate table of surveyed points.** Points are matched to wells by
name. Wells without a match get an estimate from nearby points, and you
get a warning saying how many.

``` r

from_points <- ps_potentiometric_points(
  synthetic_wells,
  x = "x", y = "y", depth_col = "depth_to_water",
  surface = synthetic_surface_points, surface_col = "surface_elevation",
  name_col = "well_id", surface_name_col = "point_id",
  crs = "EPSG:26916", depth_unit = "m", surface_unit = "m"
)
#> Warning: Land-surface elevation for 32 of 32 well(s) was not matched by name and was
#> estimated by IDW from the separate surface points. That estimate carries directly into
#> groundwater elevation.
summary(from_points$Z - from_column$Z)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#> -2.0264 -0.1511  0.0363  0.1253  0.3938  1.1252
```

These points share no names with the wells, so all 32 elevations were
estimated, and some heads are off by as much as 2 m. That is why the
function warns.

### Measured from the top of casing?

If depth was measured from the casing, give the casing height above land
surface. The function adds it before subtracting depth.

``` r

from_casing <- ps_potentiometric_points(
  synthetic_wells,
  x = "x", y = "y", depth_col = "depth_to_water",
  surface_col = "surface_elevation", name_col = "well_id",
  crs = "EPSG:26916", depth_unit = "m", surface_unit = "m",
  surface_reference = "measuring_point", measuring_point_offset = 0.75
)
unique(round(from_casing$Z - from_column$Z, 2))
#> [1] 0.75
```

One offset applies to every well in the call. If casing heights differ,
add them to the elevation column first.

## Units

Metres and international feet are supported. Name the unit you have and
the unit you want:

``` r

in_feet <- ps_make_points(
  synthetic_wells, "x", "y", "gw_elevation", "well_id", "EPSG:26916",
  head_unit = "m", output_unit = "ft"
)
c(metres = wells$Z[1], feet = in_feet$Z[1])
#> metres   feet 
#>  166.7  546.8
```

Naming the unit matters even if you don’t convert. Heads in feet on a
metre grid are common in the US, and the package needs both units to get
the hydraulic gradient right.

The vertical datum is recorded if you give it
(`vertical_datum = "NAVD 88"`) but it is never converted. Convert mixed
NGVD 29 and NAVD 88 records before you start.

## Coordinates

Setting a coordinate system says what your numbers already mean. It
doesn’t convert them. For longitude and latitude, load them as what they
are, then project:

``` r

raw <- terra::vect(my_table, geom = c("longitude", "latitude"), crs = "EPSG:4269")
utm <- terra::project(raw, "EPSG:26916")
wells <- ps_make_points(utm, value = "head_ft", name_col = "site", head_unit = "ft")
```

## Missing values and duplicate locations

Rows with a missing coordinate or head are dropped with a warning. Use
`invalid_action = "error"` to stop instead.

Two records at the same location stop the interpolation, because the
right fix depends on why they are there. Nested wells in different units
should be mapped separately. Repeat readings can be combined on purpose:

``` r

repeated <- rbind(synthetic_wells, transform(synthetic_wells[1, ], gw_elevation = 166.9))
points <- ps_make_points(repeated, "x", "y", "gw_elevation", "well_id", "EPSG:26916",
                         head_unit = "m")
averaged <- ps_interpolate(points, methods = "IDW", grid_res = 100,
                           duplicate_action = "mean")
#> Warning: Combined 1 duplicate-coordinate observation(s) using `mean`.
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
```

Next: [check records, events, and
screens](https://el-cordero.github.io/potentiomap/articles/check-records.html),
or go straight to [choosing a
method](https://el-cordero.github.io/potentiomap/articles/choose-a-method.html).
