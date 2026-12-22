# Custom methods and regions

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)
```

## Use your own interpolator

Write a function that takes the wells, a template raster, and a table of
cell centers. Return one number per cell, or a matching raster. This one
fits a flat sloping plane:

``` r

plane <- function(points, template, grid) {
  d <- data.frame(terra::crds(points), Z = points$Z)
  names(d) <- c("X", "Y", "Z")
  predict(lm(Z ~ X + Y, data = d), newdata = grid)
}

custom <- ps_interpolate(
  wells, methods = "plane", custom_methods = list(plane = plane),
  grid_res = 100, mask = ps_sample_aoi()
)
ps_quicklook(custom$plane, contours = ps_contours(custom$plane), points = wells,
             label_points = FALSE, title = "Best-fit plane")
```

![Potentiometric surface from a custom planar method, with straight
parallel contours.](extend_files/figure-html/plane-1.png)

A plane is also a handy sanity check. If it predicts nearly as well as
your main method, the wells support a regional slope and little more.

The result works with contours, arrows, export, and method comparison.
[`ps_validate()`](https://el-cordero.github.io/potentiomap/reference/ps_validate.md)
covers only the built-in methods.

## Map regions separately

If a fault or divide separates two parts of a site, wells on one side
should not influence the other. Supply the regions as polygons.

``` r

regions <- terra::vect(synthetic_regions, geom = "wkt", crs = "EPSG:26916")
split_map <- ps_interpolate_regions(
  wells, regions, region_id = "region_id", methods = "TPS", grid_res = 75
)
split_map$region_method_manifest[, c("region_id", "observation_count", "status")]
#>             region_id observation_count  status
#> 1 western_compartment                 7 success
#> 2 eastern_compartment                18 success

terra::plot(split_map$mosaic$TPS, col = hcl.colors(64, "RdYlBu", rev = TRUE),
            main = "Two regions, mapped independently")
terra::lines(regions, lwd = 2)
terra::points(wells, pch = 21, bg = "white")
```

![Two regions mapped independently, divided by a vertical
boundary.](extend_files/figure-html/regions-1.png)

Any step in head at the boundary comes from fitting each side alone.
Whether head really jumps there is a hydrogeologic question. Each region
needs at least five wells.

Use
[`ps_split_domain()`](https://el-cordero.github.io/potentiomap/reference/ps_split_domain.md)
first to check that regions don’t overlap or leave gaps.
