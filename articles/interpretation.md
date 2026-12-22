# Read a map responsibly

Every map this package draws is a model of your measurements. This page
collects the limits in one place, so the other guides can stay short.

## What each product means

| Product | It tells you | It does not tell you |
|:---|:---|:---|
| Surface | Head estimated between wells | The one true water level |
| Contours | Where the estimate equals a level | Where head was measured |
| Dashed contours | Where wells are sparse, by your rule | Probability |
| Arrows | Direction of the modeled gradient | Speed, travel time, or pathway |
| Kriging error | Uncertainty if the variogram is right | Survey, datum, or aquifer errors |
| Method disagreement | Where the choice of method matters | Uncertainty |
| Validation error | Error for the test you ran | Accuracy everywhere |
| Head change | Difference between two maps | Change in storage |
| Well influence | Which wells the map leans on | Which readings are wrong |

## Before you map

- **One aquifer.** Nearby wells screened at different depths can have
  very different heads. Mixing them draws a surface that exists nowhere.
- **One moment.** Measure in as short a window as you can. Note pumping,
  recent rain, and river stage.
- **One datum.** NGVD 29 and NAVD 88 can differ by more than a metre in
  parts of the US.
- **Static levels.** Flag wells that were pumping, recovering, dry, or
  flowing.
- **Known measuring points.** Confirm the casing height and the date it
  was surveyed.

The [USGS Groundwater Technical
Procedures](https://pubs.usgs.gov/tm/1a1/) describe how to measure water
levels and establish measuring points.

## What interpolation can’t see

Faults, divides, pumping cones, rivers, and clay layers all bend real
water levels. An interpolator knows only the wells. If you know of a
feature, add a control you can justify, split the area with
[`ps_interpolate_regions()`](https://el-cordero.github.io/potentiomap/reference/ps_interpolate_regions.md),
or draw the contour by hand and say so. If the question depends on flow,
use a groundwater-flow model.

Gradient is not velocity. Average velocity also needs hydraulic
conductivity and effective porosity, as the USGS explains in its
[overview of Darcy’s
law](https://pubs.usgs.gov/circ/2002/circ1224/html/understanding.html).

## Sign-off checklist

1.  Wells, dates, aquifer, and any records left out
2.  Coordinate system, vertical datum, and units
3.  Method and every setting, and why you chose it
4.  Validation design and error
5.  Study area and how it was drawn
6.  Contour interval, compared with the validation error
7.  Where the map is weakly supported, shown on the map
8.  Warnings from the software, and what you did about them
9.  Any smoothing or hand edits
10. Package version, from `citation("potentiomap")`

[`ps_report()`](https://el-cordero.github.io/potentiomap/articles/export.md)
records most of this for you.
