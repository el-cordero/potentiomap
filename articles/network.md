# Evaluate a well network

``` r

wells <- ps_make_points(
  synthetic_wells,
  x = "x", y = "y", value = "gw_elevation", name_col = "well_id",
  crs = "EPSG:26916", head_unit = "m"
)
```

## Which wells matter most?

Remove each well in turn, redraw the map, and measure how much it moves.

``` r

influence <- ps_well_influence(wells, method = "TPS", grid_res = 100)$influence
ranked <- influence[order(-influence$mean_absolute_difference), ]
head(ranked[, c("well_id", "mean_absolute_difference", "maximum_absolute_difference",
                "held_out_residual")], 5)
#>    well_id mean_absolute_difference maximum_absolute_difference held_out_residual
#> 29   MW-29                  0.05961                      0.5420          -0.54589
#> 27   MW-27                  0.05735                      0.5777           0.52928
#> 1    MW-01                  0.03945                      0.1739          -0.04292
#> 3    MW-03                  0.03712                      0.5006          -0.29833
#> 21   MW-21                  0.03659                      0.1817          -0.12279

size <- influence$mean_absolute_difference / max(influence$mean_absolute_difference)
plot(influence$x, influence$y, asp = 1, pch = 21, bg = "#cfe0ea", col = "#1f5f8b",
     cex = 0.8 + 5 * size, xlab = "Easting (m)", ylab = "Northing (m)",
     main = "Circle size: change in the map without this well")
text(ranked$x[1:3], ranked$y[1:3], ranked$well_id[1:3], cex = 0.75)
```

![Map of wells with circles sized by how much the surface changes when
each is removed. The two largest circles are wells that stand alone near
the middle of the map.](network_files/figure-html/influence-1.png)

MW-29 and MW-27 stand alone, with no close neighbor to back them up.
High influence usually means that, so these may be your most valuable
wells. Influence is not a sign that a reading is wrong, though a large
`held_out_residual` is a good reason to check the field notes.

## What if you sampled fewer wells?

``` r

thinned <- ps_network_thinning(
  wells, retain = c(0.75, 0.5), design = "random", repeats = 5,
  method = "TPS", grid_res = 150, seed = 1
)
aggregate(cbind(rmse, mean_absolute_difference) ~ retained_count,
          thinned$run_manifest, mean)
#>   retained_count   rmse mean_absolute_difference
#> 1             16 0.2942                   0.1686
#> 2             24 0.2360                   0.1007
```

`rmse` is the error at the wells left out. `mean_absolute_difference` is
how far the map moved from the full-network map. Neither covers what a
map can’t show, such as trends at a compliance well.

## Where would a new well help?

Supply candidate locations you could actually drill. This ranks them by
how much they close gaps in coverage.

``` r

sites <- terra::vect(
  transform(subset(synthetic_candidate_sites, !excluded), Name = candidate_id),
  geom = c("x", "y"), crs = "EPSG:26916"
)
design <- ps_candidate_network(
  wells, sites, objective = "spatial_coverage",
  n_select = 3, minimum_existing_distance = 200
)
design$selected_sequence[, c("sequence", "candidate_id", "information_gain")]
#>   sequence candidate_id information_gain
#> 1        1         C-03            960.2
#> 2        2         C-02            517.0
#> 3        3         C-04            474.1

xy <- terra::crds(sites)
picked <- match(design$selected_sequence$candidate_id, sites$Name)
plot(terra::crds(wells), asp = 1, pch = 21, bg = "white", xlab = "Easting (m)",
     ylab = "Northing (m)", main = "Existing wells and ranked candidates")
points(xy, pch = 24, bg = "#f0d9a8")
points(xy[picked, ], pch = 24, bg = "#b5532a", cex = 1.8)
text(xy[picked, ], labels = seq_along(picked), pos = 3, font = 2)
```

![Existing wells and candidate sites, with the three selected sites
numbered in order.](network_files/figure-html/candidates-1.png)

Sites are picked one at a time, each taking the earlier picks into
account, so the set is good but not guaranteed to be the best possible.
With `cost`, the output also reports gain per unit cost; the ranking
itself doesn’t change. To rank by reduction in kriging error instead,
use `objective = "kriging_variance_reduction"` with a variogram model.
