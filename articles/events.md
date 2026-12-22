# Compare events and depths

## Change between two events

Give both rounds and the column that identifies wells. Both are mapped
with the same method on the same grid, so the difference reflects heads
and not settings.

``` r

prepare <- function(round) {
  ps_make_points(
    subset(synthetic_events, event == round),
    "x", "y", "head", "well_id", "EPSG:26916", head_unit = "m"
  )
}
change <- ps_head_change(
  event_a = prepare("spring"), event_b = prepare("autumn"),
  pair_by = "well_id", method = "TPS", grid_res = 75
)
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
#> Warning: TPS GCV selected lambda 8.13459e-05 at a search boundary; inspect sensitivity
#> and prediction support.
change$summary[, c("paired_wells", "event_a_only", "event_b_only",
                   "mean_paired_change", "mean_modeled_change")]
#>   paired_wells event_a_only event_b_only mean_paired_change mean_modeled_change
#> 1           16            2            2            -0.6346             -0.6532
```

Change is always second event minus first, so negative means a decline.

``` r

r <- change$modeled_change
limit <- max(abs(terra::minmax(r)))
terra::plot(r, range = c(-limit, limit), col = hcl.colors(64, "Blue-Red 3", rev = TRUE),
            main = "Head change, autumn minus spring (m)")
paired <- change$paired_measured_change
points(paired$event_a_x, paired$event_a_y, pch = 21, bg = "white")
```

![Map of modeled head change from spring to autumn on a red to blue
scale, with paired wells drawn as
points.](events_files/figure-html/change-map-1.png)

Trust the measured change at paired wells first:

``` r

head(paired[, c("well_id", "event_a_head", "event_b_head", "measured_change_b_minus_a")], 4)
#>   well_id event_a_head event_b_head measured_change_b_minus_a
#> 1   EW-03        171.0        170.4                    -0.524
#> 2   EW-04        168.0        167.5                    -0.514
#> 3   EW-05        169.7        169.1                    -0.629
#> 4   EW-06        167.9        167.2                    -0.764
```

Between wells, the map is the difference of two models. Wells present in
only one round can create apparent change where nothing moved. Mapped
head change is not a change in stored water, which also needs storage
properties.

## Vertical gradient in nested wells

Pair the upper and lower screens of each nest, and use screen
**elevations**, not depths.

``` r

upper <- subset(synthetic_nested_wells, interval == "upper")
lower <- subset(synthetic_nested_wells, interval == "lower")
lower <- lower[match(upper$nest_id, lower$nest_id), ]

vertical <- ps_vertical_gradient(
  upper_head = upper$head, lower_head = lower$head,
  upper_elevation = upper$representative_elevation,
  lower_elevation = lower$representative_elevation,
  positive = "upward", tolerance = 0.002
)
data.frame(nest = upper$nest_id, gradient = vertical$gradient,
           direction = vertical$direction_class)
#>   nest gradient direction
#> 1 N-01    0.025    upward
#> 2 N-02   -0.020  downward
#> 3 N-03    0.000 near_zero
#> 4 N-04    0.015    upward
#> 5 N-05   -0.010  downward
#> 6 N-06    0.035    upward
#> 7 N-07   -0.025  downward
#> 8 N-08    0.000 near_zero
```

Positive means higher head below, which pushes water up. `tolerance` is
the smallest gradient you are willing to call a direction. Set it from
your measurement accuracy divided by the screen separation: 2 cm over 20
m is 0.001.

A gradient is a driving force. Flow through a clay layer can still be
tiny.
