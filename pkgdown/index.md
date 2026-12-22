<div class="pm-hero">
<div class="pm-hero-text">
<h1>Potentiometric maps from well measurements</h1>
<p class="pm-lede">potentiomap is an R package that turns water levels into a contoured surface with gradient arrows, then shows you where the map is backed by data and where it is guessing.</p>
<div class="pm-install">

```r
# install.packages("pak")
pak::pak("el-cordero/potentiomap")
```

</div>
<p class="pm-note">This installs version 0.3.0, with better accuracy, faster maps, and new plots. It will reach CRAN soon. <a href="news/index.html">See what's new.</a></p>
<p class="pm-actions"><a class="btn btn-primary" href="articles/potentiomap.html">Get started</a> <a class="pm-second" href="articles/hot-springs.html">See it on USGS data</a></p>
</div>
<div class="pm-hero-map">
<img src="hero-map.png" width="1500" height="1240" alt="Potentiometric surface with one-metre contours from 164 to 173 metres. Head is high in the southwest, shown in red, and low in the northeast, shown in blue. Arrows point down the gradient and white circles mark wells.">
</div>
</div>

## A map in three calls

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

The data come with the package, so you can paste this and run it. To use your own wells, change the column names and the coordinate system.

## What do you need to do?

<div class="pm-tasks">
<div>
<h3>Prepare</h3>
<p><a href="articles/prepare-data.html">Load heads or depth to water</a>, in metres or feet, with a DEM or surveyed elevations.</p>
<p><a href="articles/check-records.html">Clean up monitoring records</a> and pick one round and one aquifer.</p>
</div>
<div>
<h3>Map</h3>
<p><a href="articles/choose-a-method.html">Choose a method</a> by testing each one on your own wells.</p>
<p><a href="articles/contours-and-arrows.html">Draw contours and arrows</a>, dashed where wells are sparse.</p>
</div>
<div>
<h3>Question it</h3>
<p><a href="articles/trust.html">Map the uncertainty</a>, and see where methods disagree.</p>
<p><a href="articles/interpretation.html">Review it before you sign</a> with a ten-point checklist.</p>
</div>
<div>
<h3>Go further</h3>
<p><a href="articles/events.html">Compare events</a> and calculate vertical gradients.</p>
<p><a href="articles/network.html">Evaluate your network</a> and rank sites for new wells.</p>
<p><a href="articles/export.html">Export to QGIS or ArcGIS</a>, or write a report.</p>
</div>
</div>

## Is it the right tool?

Use potentiomap to interpolate measured water levels and document how you did it. It is not a groundwater-flow model. It doesn't know about faults, rivers, or pumping unless you tell it, and its arrows show the direction of the modeled gradient, not velocity or a flow path.

Upgrading from an earlier version? Some results are refined in 0.3.0, so [check what's new](news/index.html) before comparing old and new maps.
