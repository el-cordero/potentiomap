# Fix common problems

## Errors

> `points` uses longitude/latitude coordinates. Distance-based
> calculations require a projected CRS because degrees are not linear
> ground-distance units.

Project your points first: `terra::project(points, "EPSG:26916")`, using
the UTM zone or State Plane system for your site.

> Duplicate coordinates were found for 1 observation(s); choose an
> explicit `duplicate_action`.

Find out why. Nested wells belong on separate maps. For repeat readings,
choose `duplicate_action = "mean"`, `"median"`, or `"first"`.

> At least five valid points are needed; 4 were retained.

Check for dropped rows, or a filter that removed too much. Universal
kriging needs six wells, and good results need far more.

> `output_unit` was supplied without `head_unit`; values cannot be
> converted or labeled safely. Supply both.

Say what unit the data are in now with `head_unit`, as well as the unit
you want.

## Warnings

> \[convHull\] method is deprecated, please use ‘hull(type=’convex’)’

The spline picked the least (or most) smoothing available. It is common
with small, smooth data sets. Compare a fixed value such as
`tps_lambda = 0.001` and see if the map changes in a way that matters.

> \[convHull\] method is deprecated, please use ‘hull(type=’convex’)’

The automatic variogram did not settle. See [Kriging in
detail](https://el-cordero.github.io/potentiomap/articles/kriging.md).

    #> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'

> Explicit contour level(s) were not returned: 900.

That level is outside the surface. Check units first, since asking for
feet on a metre map is the usual cause.

## The map looks wrong

| What you see | Likely cause | Try |
|:---|:---|:---|
| Rings around wells | Normal for IDW | Lower `idw_power`, or use TPS or kriging |
| Blocky edges | Large cells | Smaller `grid_res` |
| Wild values at the edges | Extrapolation, often TPS or UK | A tighter `mask`, or IDW or OK |
| Fills a rectangle | No study area given | Pass a polygon to `mask` |
| One well makes a spike | Bad reading, or a different aquifer | Check the record before removing it |
| No arrows | Gradient below the cut-off | Lower `min_gradient` |
| Arrows too short or long | Display scale | Change `scale` |
| Map is empty or far away | Wrong coordinate system | See [Prepare your data](https://el-cordero.github.io/potentiomap/articles/prepare-data.md) |

## It is slow

Time grows with the number of cells, and halving `grid_res` makes four
times as many. Draft at a coarse size and refine at the end. In
[`ps_validate()`](https://el-cordero.github.io/potentiomap/reference/ps_validate.md),
use `prediction_mode = "direct"`, which skips the raster.

## Still stuck?

[Open an issue](https://github.com/el-cordero/potentiomap/issues) with a
small example that shows the problem. Use made-up coordinates. Never
post client data or real well locations.
