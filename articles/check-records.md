# Check records, events, and screens

A potentiometric surface describes one hydraulic unit at one moment.
These three functions help you get there from a long table of monitoring
records. None of them deletes or averages anything on its own.

``` r

records <- synthetic_events
nrow(records)
#> [1] 36
table(records$event)
#> 
#> autumn spring 
#>     18     18
```

## Flag suspect records

``` r

attr(records, "crs") <- "EPSG:26916"
check <- ps_check_observations(
  records,
  x = "x", y = "y", value = "head", id = "well_id",
  datetime = "datetime", unit = "unit", vertical_datum = "vertical_datum"
)
check$summary
#>   original_count retained_count removed_count issue_count error_count warning_count
#> 1             36             36             0          68           0            68
#>   review_count
#> 1            0
table(check$issues$issue_code, check$issues$severity)
#>                       
#>                        warning
#>   duplicate_coordinate      32
#>   non_synoptic_span         36
```

Each issue names the record, what was found, and what to look at. Here
nothing is wrong with the data. The table simply holds two rounds, so
wells repeat and the dates span months. That is the next thing to fix.

``` r

check$issues[1, c("record_id", "issue_code", "message", "suggested_review")]
#>     record_id        issue_code                                    message
#> 1 record_0001 non_synoptic_span Observation times span more than 24 hours.
#>                                                          suggested_review
#> 1 Choose and document an acceptable event window for the study objective.
```

A flag is a reason to look, not proof of an error. For example, a head
above the screen is normal in a confined aquifer.

## Pick one measurement per well

[`ps_select_event()`](https://el-cordero.github.io/potentiomap/reference/ps_select_event.md)
takes the reading closest to a target time, within a window you set.

``` r

spring <- ps_select_event(
  records,
  id = "well_id", datetime = "datetime",
  center = "2025-03-15 12:00", window = as.difftime(3, units = "days")
)
spring$summary[, c("well_count", "excluded_count", "actual_span_seconds")]
#>   well_count excluded_count actual_span_seconds
#> 1         18             18               14400
table(spring$excluded$exclusion_reason)
#> 
#> outside_window 
#>             18
```

Look at the actual span, not just the window. Whether a few hours or a
few weeks counts as one event depends on how fast heads change at your
site.

## Separate water-bearing units

If you know the screened interval of each well and the elevation range
of each unit,
[`ps_screen_groups()`](https://el-cordero.github.io/potentiomap/reference/ps_screen_groups.md)
assigns wells by overlap.

``` r

units <- data.frame(
  unit = c("upper sand", "lower sand"),
  top = c(150, 130), bottom = c(133, 112)
)
grouped <- ps_screen_groups(
  synthetic_nested_wells, mode = "rules",
  screen_top = "screen_top", screen_bottom = "screen_bottom",
  rules = units, overlap_required = 0.8
)
table(grouped$assigned$screen_group, useNA = "ifany")
#> 
#> lower sand upper sand 
#>          8          8
```

Screens that fit two units are reported as ambiguous instead of being
guessed. The unit boundaries are yours, so record where they came from.

Then map each unit or event on its own, on a shared grid:

``` r

maps <- ps_interpolate_grouped(
  records, group_cols = "event", value = "head", name_col = "well_id",
  crs = "EPSG:26916", methods = "IDW", grid_res = 100
)
#> Warning: [convHull] method is deprecated, please use 'hull(type='convex')'
maps$manifest[, c("event", "method", "retained_count", "status")]
#>    event method retained_count  status
#> 1 autumn    IDW             18 success
#> 2 spring    IDW             18 success
```

To map the change between events, see [Compare events and
depths](https://el-cordero.github.io/potentiomap/articles/events.md).
