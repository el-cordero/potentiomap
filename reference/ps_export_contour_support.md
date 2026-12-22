# Export classified contour-support products

Writes the classified line layer and optional CSV summaries. GeoPackage
is recommended because it preserves long field names more reliably than
a shapefile. The line_type field is a portable style suggestion; the
support class and reasons remain explicit attributes.

## Usage

``` r
ps_export_contour_support(
  x,
  out_dir,
  out_stub = "gw",
  vector_format = c("gpkg", "shapefile"),
  write_summary = TRUE,
  write_thresholds = TRUE,
  overwrite = TRUE
)
```

## Arguments

- x:

  A potentiomap_contour_support result.

- out_dir:

  Output directory.

- out_stub:

  Safe output filename prefix.

- vector_format:

  "gpkg" or "shapefile".

- write_summary, write_thresholds:

  Write CSV sidecars.

- overwrite:

  Overwrite existing files.

## Value

A data frame listing written products.

## Examples

``` r
data("synthetic_wells")
pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
                      "well_id", "EPSG:26916")
surface <- ps_interpolate(pts, methods = "IDW", grid_res = 150)$IDW
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
classified <- ps_contour_support(
  ps_contours(surface), points = pts, surface = surface,
  supported_distance = 400, approximate_distance = 900
)
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
#> Warning: The support classification contains disconnected single-cell regions; inspect raster resolution and thresholds.
files <- ps_export_contour_support(classified, tempdir(), "example")
basename(files$path)
#> [1] "example_contour_support.gpkg"          
#> [2] "example_contour_support_summary.csv"   
#> [3] "example_contour_support_thresholds.csv"
```
