# CRAN comments

## Release

Update from 0.2.0 to 0.3.0. It corrects several silent errors in 0.2.0: an ignored
neighborhood argument, variogram fits that always failed, reversed ranking of
correlation metrics, and gradients that ignored differing head and map units. Some
calls with ambiguous units now stop with an informative error. NEWS.md lists every
change.

## Test environments

- Ubuntu 24.04, R 4.5.3
- To be run before submission: GitHub Actions (Linux release and devel, Windows, and
  macOS) and win-builder

## R CMD check results

0 errors, 0 warnings. See the submission form for environment-specific notes.

## Reverse dependencies

None known.
