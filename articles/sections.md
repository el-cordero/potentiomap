# Depth maps and cross-sections

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)

land <- terra::rast(synthetic_dem)
head_surface <- ps_interpolate(wells, methods = "TPS", template = land)$TPS
```

Using the land-surface raster as the `template` puts both layers on the
same grid.

## Depth to water

``` r

depth <- ps_depth_to_water_surface(head_surface, land, surface_type = "water_table")
terra::plot(depth$depth, main = "Depth to water (m)",
            col = hcl.colors(64, "Earth", rev = TRUE))
```

![Map of depth to water across the example area, in
metres.](sections_files/figure-html/depth-map-1.png)

``` r

depth$summary[, c("minimum_depth", "maximum_depth", "negative_cells")]
#>   minimum_depth maximum_depth negative_cells
#> 1         10.56         24.61              0
```

Negative depth means modeled head is above land. That can be a spring or
an artesian area, or a sign of mixed datums, so cells are kept and
counted for you to check.

For a confined aquifer, use `surface_type = "potentiometric"`. The map
then shows depth to the potentiometric surface, which is not where you
would first meet water.

## A cross-section

Draw a line, and list any wells to project onto it. Screen elevations
need an explicit note that they are elevations and not depths.

``` r

line <- terra::vect(synthetic_transect, geom = "wkt", crs = "EPSG:26916")
nests <- terra::vect(synthetic_nested_wells, geom = c("x", "y"), crs = "EPSG:26916")
attr(nests, "screen_vertical_reference") <- "absolute_elevation"

section <- ps_cross_section(
  line, head_surface, land_surface = land, wells = nests,
  screen_top = "screen_top", screen_bottom = "screen_bottom", well_id = "nest_id",
  maximum_well_offset = 400, step = 50
)
plot(section, main = "Section T-01", col = "#1f5f8b", lwd = 2)
legend("right", c("Head", "Land surface", "Screen"), lty = c(1, 2, 1),
       lwd = c(2, 1, 2), col = c("#1f5f8b", "black", "black"), bty = "n")
```

![Cross-section with land surface, potentiometric surface, and vertical
bars for well screens along the
line.](sections_files/figure-html/section-1.png)

Wells farther than 400 m from the line are left out, and the offset of
each one shown is recorded in `section$wells`. A well 300 m off the line
may not represent the ground beneath it. The section shows only what you
supply and does not invent geology.

To read values along a line without drawing, use
[`ps_surface_profile()`](https://el-cordero.github.io/potentiomap/reference/ps_surface_profile.md):

``` r

profile <- ps_surface_profile(line, list(head = head_surface, land = land), step = 500)
profile$profile[, c("chainage", "head", "land")]
#>   chainage  head  land
#> 1      0.0 173.2 187.6
#> 2    493.3 172.0 188.4
#> 3    986.6 170.9 188.5
#> 4   1479.9 170.4 187.7
#> 5   1972.6 170.0 186.5
#> 6   2465.9 169.0 185.1
#> 7   2959.2 167.3 184.1
#> 8   3452.5 165.2 183.9
```
