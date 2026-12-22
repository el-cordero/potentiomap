# Potentiometric maps from well measurements

potentiomap is an R package that turns water levels into a contoured
surface with gradient arrows, then shows you where the map is backed by
data and where it is guessing.

``` r

# install.packages("pak")
pak::pak("el-cordero/potentiomap")
```

This installs version 0.3.0, with better accuracy, faster maps, and new
plots. It will reach CRAN soon. [See what’s
new.](https://el-cordero.github.io/potentiomap/news/index.md)

[Get
started](https://el-cordero.github.io/potentiomap/articles/potentiomap.md)
[See it on USGS
data](https://el-cordero.github.io/potentiomap/articles/hot-springs.md)

![Potentiometric surface with one-metre contours from 164 to 173 metres.
Head is high in the southwest, shown in red, and low in the northeast,
shown in blue. Arrows point down the gradient and white circles mark
wells.](hero-map.png)

## A map in three calls

``` r

library(potentiomap)

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)

result <- ps_interpolate(wells, methods = "TPS", grid_res = 50,
                         mask = ps_sample_aoi(), return = "result")

plot(result, arrows = TRUE)
```

The data come with the package, so you can paste this and run it. To use
your own wells, change the column names and the coordinate system.

## What do you need to do?

### Prepare

[Load heads or depth to
water](https://el-cordero.github.io/potentiomap/articles/prepare-data.md),
in metres or feet, with a DEM or surveyed elevations.

[Clean up monitoring
records](https://el-cordero.github.io/potentiomap/articles/check-records.md)
and pick one round and one aquifer.

### Map

[Choose a
method](https://el-cordero.github.io/potentiomap/articles/choose-a-method.md)
by testing each one on your own wells.

[Draw contours and
arrows](https://el-cordero.github.io/potentiomap/articles/contours-and-arrows.md),
dashed where wells are sparse.

### Question it

[Map the
uncertainty](https://el-cordero.github.io/potentiomap/articles/trust.md),
and see where methods disagree.

[Review it before you
sign](https://el-cordero.github.io/potentiomap/articles/interpretation.md)
with a ten-point checklist.

### Go further

[Compare
events](https://el-cordero.github.io/potentiomap/articles/events.md) and
calculate vertical gradients.

[Evaluate your
network](https://el-cordero.github.io/potentiomap/articles/network.md)
and rank sites for new wells.

[Export to QGIS or
ArcGIS](https://el-cordero.github.io/potentiomap/articles/export.md), or
write a report.

## Is it the right tool?

Use potentiomap to interpolate measured water levels and document how
you did it. It is not a groundwater-flow model. It doesn’t know about
faults, rivers, or pumping unless you tell it, and its arrows show the
direction of the modeled gradient, not velocity or a flow path.

Upgrading from an earlier version? Some results are refined in 0.3.0, so
[check what’s
new](https://el-cordero.github.io/potentiomap/news/index.md) before
comparing old and new maps.
