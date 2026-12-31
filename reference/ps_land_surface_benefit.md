# Check whether land surface is worth adding to a map

Estimates, from the wells and land-surface elevation alone, how much
kriging with land surface should improve on kriging of heads only. It
needs no map of head, so it can be run before one is drawn.

## Usage

``` r
ps_land_surface_benefit(
  points,
  land_surface,
  spacing = NULL,
  exclusion = 1,
  pair_range = c(0.65, 1.35),
  maximum_tests = 150,
  minimum_training = 20,
  test_wells = NULL,
  nmax = 300,
  seed = 1,
  progress = NULL
)
```

## Arguments

- points:

  Groundwater-head points with a `Z` column and projected coordinates,
  with one well at each location.

- land_surface:

  Land-surface elevation, as a one-layer `SpatRaster` in the same
  coordinate system or as the name of a numeric column in `points`. It
  must have the same unit and vertical datum as head.

- spacing:

  Average well spacing in map units. The default is the square root of
  the area of the convex hull divided by the number of wells.

- exclusion:

  Distance within which wells are withheld around each test well, as a
  multiple of `spacing`.

- pair_range:

  Shortest and longest distance between the pairs of wells used for the
  scatter, as multiples of `spacing`.

- maximum_tests:

  Largest number of test wells. More are sampled at random.

- minimum_training:

  Fewest wells that must remain for a well to be tested. A tested well
  must also lie inside the convex hull of the wells that remain.

- test_wells:

  Optional names of the wells to test, in place of a sample.

- nmax:

  Largest number of wells used for each prediction of land surface.

- seed:

  Seed for the sample of test wells.

- progress:

  Optional callback `(index, total, run_id, status)`.

## Value

A `potentiomap_land_surface_benefit` with a one-row `summary`, the
`neighbor_pairs` behind *b*, the `relief_tests` behind *U*, settings and
captured conditions.
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
the summary.

## Details

Four quantities are calculated.

- `head_rise` is the rise in head per unit rise in land surface, *b*.
  Each well is paired with its nearest neighbor, and a line through the
  origin is fitted to the differences in head and in land surface over
  all pairs. A value of 1 means that head rises as much as the land and
  0 means that it ignores it.

- `unsampled_relief` is the relief that the wells miss, *U*. Land
  surface at each test well is predicted by ordinary kriging from the
  other wells, with every well inside the exclusion distance withheld.
  *U* is the root mean square error of these predictions.

- `head_scatter` is the variation in head that land surface does not
  explain, *s*. It comes from all pairs of wells about one well spacing
  apart, as the square root of half the mean squared value of (head
  difference minus *b* times land-surface difference).

- `expected_ratio` is `sqrt(1 + (b * U / s)^2)`, *F*, the expected error
  of kriging heads only divided by that of kriging with land surface.

A ratio near 1 means that land surface is not expected to help. The
ratio is a screening value and not a test. It assumes that the unsampled
relief and the scatter are independent, it describes places inside the
network, and it says nothing about terrain that no well represents, such
as ridges above the highest well. Check a promising result on withheld
wells, and use land surface only where there is a physical reason for
the link.

## See also

[`ps_interpolate()`](https://el-cordero.github.io/potentiomap/reference/ps_interpolate.md)
to krige with land surface through `trend` and `covariates`, and
[`ps_validate()`](https://el-cordero.github.io/potentiomap/reference/ps_validate.md)
to test methods on withheld wells.

## Examples

``` r
data("synthetic_wells")
pts <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation",
                      "well_id", "EPSG:26916", head_unit = "m")
# A made-up land surface with ridges between the wells.
xy <- terra::crds(pts)
pts$land <- pts$Z + 8 + 3 * sin(xy[, 1] / 300)
benefit <- ps_land_surface_benefit(pts, "land", minimum_training = 10)
benefit$summary
#>   wells  spacing head_rise unsampled_relief head_scatter expected_ratio
#> 1    32 433.9926 0.2503248          1.32787    0.5479279       1.169624
#>   neighbor_pairs spacing_pairs test_wells
#> 1             23            47         21
```
