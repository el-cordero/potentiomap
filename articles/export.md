# Export to GIS and reports

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)

result <- ps_interpolate(wells, methods = "TPS", grid_res = 50, mask = ps_sample_aoi(),
                         return = "result", support = TRUE)
out <- file.path(tempdir(), "site-map")
```

## Surfaces and contours

``` r

files <- ps_export_surfaces(
  result, out, out_stub = "site", contour_interval = 1, points = wells,
  vector_format = "gpkg", write_support = TRUE, write_diagnostics = TRUE
)
list.files(out)
#> [1] "site_diagnostics.csv"          "site_output_manifest.csv"     
#> [3] "site_prediction_support.tif"   "site_TPS_contour_manifest.csv"
#> [5] "site_TPS_contours.gpkg"        "site_TPS_quicklook.png"       
#> [7] "site_TPS_surface.tif"
```

| File | Contents |
|:---|:---|
| `*_surface.tif` | The head surface |
| `*_contours.gpkg` | Contours, with head in the `level` field |
| `*_quicklook.png` | A finished map |
| `*_prediction_support.tif` | Support layers |
| `*_diagnostics.csv`, `*_manifest.csv` | Settings, diagnostics, and contour levels |

Choose `"gpkg"` over the shapefile default. Shapefiles cut field names
to ten characters. Functions write files only where you tell them to.

## Classified contours and arrows

``` r

surface <- result$surfaces$TPS
classed <- suppressWarnings(ps_contour_support(
  ps_contours(surface), points = wells, surface = surface,
  supported_distance = 350, approximate_distance = 700
))
invisible(ps_export_contour_support(classed, out, "site"))

flow <- ps_flow_arrows(surface, res_factor = 6, scale = 150, endpoint_action = "shorten")
terra::writeVector(flow$arrows, file.path(out, "site_arrows.gpkg"), overwrite = TRUE)
```

## Styles for QGIS

A QML file with the same name as its layer loads by itself in QGIS.

``` r

styles <- list(
  c("site_TPS_surface.qml", "head_raster"),
  c("site_TPS_contours.qml", "contours"),
  c("site_contour_support.qml", "contour_support"),
  c("site_arrows.qml", "arrows")
)
for (s in styles) {
  ps_export_style(surface, file.path(out, s[1]), "qml", s[2], units = "m", overwrite = TRUE)
}
```

That gives you a blue-to-red surface, labeled contours, solid, dashed,
and dotted support classes, and arrowheads. `format = "sld"` writes the
open standard used by GeoServer. QGIS does not read raster colors from
SLD, so use QML there.

## A record of what you ran

``` r

ps_report(result, "site-report.html", title = "Site A, spring 2026")
```

The report holds the maps, units and datum, every setting, warnings,
support, and package versions. Use `format = "docx"` for Word. It also
accepts validation, uncertainty, and head-change results. It records the
analysis; the interpretation is still yours to write.
