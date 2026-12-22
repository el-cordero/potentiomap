# potentiomap <img src="man/figures/logo.png" align="right" width="130" alt="potentiomap logo" />

[![CRAN status](https://www.r-pkg.org/badges/version/potentiomap)](https://CRAN.R-project.org/package=potentiomap)
[![R-CMD-check](https://github.com/el-cordero/potentiomap/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/el-cordero/potentiomap/actions/workflows/R-CMD-check.yaml)
[![DOI](https://img.shields.io/badge/DOI-10.32614%2FCRAN.package.potentiomap-blue)](https://doi.org/10.32614/CRAN.package.potentiomap)

potentiomap turns water levels from wells into potentiometric maps: a surface,
contours, and hydraulic-gradient arrows, ready for GIS. It also tests how well the
map predicts your own wells and shows where it is guessing.

<img src="man/figures/home-overview.png" width="100%" alt="Left: a potentiometric surface with one-metre contours, wells, and gradient arrows. Right: the same contours drawn solid near wells and dashed farther away." />

## Install

Install version 0.3.0 from GitHub:

```r
# install.packages("pak")
pak::pak("el-cordero/potentiomap")
```

It brings better accuracy, faster maps, and new plots, and will reach CRAN soon. Some
results differ from 0.2.0, so see [what's new](https://el-cordero.github.io/potentiomap/news/)
if you're upgrading.

## Make a map

```r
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

[Get started](https://el-cordero.github.io/potentiomap/articles/potentiomap.html)
explains each step.

## What you can do

| Task | Guide |
|:--|:--|
| Load heads or depth to water, in metres or feet | [Prepare your data](https://el-cordero.github.io/potentiomap/articles/prepare-data.html) |
| Compare spline, inverse-distance, and kriging maps | [Choose a method](https://el-cordero.github.io/potentiomap/articles/choose-a-method.html) |
| Dash contours where wells are sparse | [Contours and arrows](https://el-cordero.github.io/potentiomap/articles/contours-and-arrows.html) |
| Map uncertainty | [How far to trust a map](https://el-cordero.github.io/potentiomap/articles/trust.html) |
| Map change, vertical gradients, and depth to water | [Compare events](https://el-cordero.github.io/potentiomap/articles/events.html) |
| Evaluate or extend a well network | [Evaluate a network](https://el-cordero.github.io/potentiomap/articles/network.html) |
| Export to QGIS, ArcGIS, or a report | [Export](https://el-cordero.github.io/potentiomap/articles/export.html) |

## What it doesn't do

potentiomap interpolates measurements. It is not a groundwater-flow or transport
model. Arrows show the direction of the modeled gradient, not velocity or a flow path.
See [Read a map responsibly](https://el-cordero.github.io/potentiomap/articles/interpretation.html).

## Help

Report problems on the [issue tracker](https://github.com/el-cordero/potentiomap/issues).
Please use made-up coordinates and never post client data. To cite the package, run
`citation("potentiomap")`.
