# Thirty-six wells on an uneven grid with a land surface that varies between them.
benefit_wells <- function(rise = 0.6, noise = 0, n = 6L) {
  g <- expand.grid(i = seq_len(n), j = seq_len(n))
  x <- g$i * 1000 + 120 * sin(7 * g$i + 3 * g$j); y <- g$j * 1000 + 120 * cos(5 * g$i + 2 * g$j)
  land <- 200 + 15 * sin(3.1 * g$i) + 12 * cos(2.3 * g$j) + 4 * sin(5 * g$i * g$j)
  head <- 10 + rise * land + noise * sin(11 * g$i + 17 * g$j)
  p <- ps_make_points(data.frame(id = sprintf("W%02d", seq_along(x)), x = x, y = y, head = head),
                      "x", "y", "head", "id", "EPSG:26916", head_unit = "m")
  p$land <- land
  p
}

test_that("the summary matches a direct calculation", {
  p <- benefit_wells(noise = 3)
  b <- ps_land_surface_benefit(p, "land", minimum_training = 15)
  s <- b$summary
  xy <- terra::crds(p); d <- as.matrix(dist(xy)); diag(d) <- Inf; n <- nrow(p)
  spacing <- sqrt(as.numeric(terra::expanse(terra::convHull(p), transform = FALSE)) / n)
  expect_equal(s$spacing, spacing)
  # Pairs counted once even when each well is the other's nearest neighbor.
  near <- apply(d, 1, which.min); key <- unique(t(apply(cbind(seq_len(n), near), 1, sort)))
  dh <- p$Z[key[, 1]] - p$Z[key[, 2]]; dl <- p$land[key[, 1]] - p$land[key[, 2]]
  slope <- unname(coef(lm(dh ~ 0 + dl)))
  expect_equal(s$head_rise, slope); expect_equal(s$neighbor_pairs, nrow(key))
  k <- which(d > 0.65 * spacing & d < 1.35 * spacing & upper.tri(d), arr.ind = TRUE)
  e <- (p$Z[k[, 1]] - p$Z[k[, 2]]) - slope * (p$land[k[, 1]] - p$land[k[, 2]])
  expect_equal(s$head_scatter, sqrt(mean(e^2) / 2)); expect_equal(s$spacing_pairs, nrow(k))
  expect_equal(s$expected_ratio, sqrt(1 + (s$head_rise * s$unsampled_relief / s$head_scatter)^2))
  expect_identical(as.data.frame(b), s)
})

test_that("test wells are predicted without the wells around them", {
  p <- benefit_wells(noise = 3)
  b <- ps_land_surface_benefit(p, "land", minimum_training = 15)
  t <- b$relief_tests; d <- as.matrix(dist(terra::crds(p)))
  expect_true(all(t$nearest_distance > b$summary$spacing))
  i <- match(t$well[1], p$Name); left <- which(d[i, ] > b$summary$spacing)
  expect_equal(t$wells_left[1], length(left))
  land <- p; land$Z <- p$land
  cell <- terra::rast(terra::ext(t$x[1] - 0.5, t$x[1] + 0.5, t$y[1] - 0.5, t$y[1] + 0.5),
                      nrows = 1, ncols = 1, crs = terra::crs(p))
  map <- suppressWarnings(ps_interpolate(land[left], methods = "OK", template = cell,
                                         kriging_control = list(nmax = 300)))
  expect_equal(t$predicted_land_surface[1], terra::values(map$OK)[1], tolerance = 1e-6)
  expect_equal(b$summary$unsampled_relief,
               sqrt(mean((t$predicted_land_surface - t$land_surface)^2)))
})

test_that("the ratio follows the link between head and land surface", {
  linked <- ps_land_surface_benefit(benefit_wells(0.8, 1), "land", minimum_training = 15)$summary
  weak <- ps_land_surface_benefit(benefit_wells(0.05, 8), "land", minimum_training = 15)$summary
  expect_equal(linked$head_rise, 0.8, tolerance = 0.15)
  expect_gt(linked$expected_ratio, 3); expect_lt(weak$expected_ratio, 1.2)
  expect_equal(linked$unsampled_relief, weak$unsampled_relief)
  # Changing the unit of both inputs leaves the ratio alone.
  p <- benefit_wells(0.8, 1); p$Z <- p$Z / 0.3048; p$land <- p$land / 0.3048
  feet <- ps_land_surface_benefit(p, "land", minimum_training = 15)$summary
  expect_equal(feet$expected_ratio, linked$expected_ratio, tolerance = 1e-6)
})

test_that("a raster and a column of land surface give the same answer", {
  p <- benefit_wells(noise = 3)
  r <- terra::rast(terra::ext(0, 7500, 0, 7500), resolution = 100, crs = "EPSG:26916")
  g <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
  terra::values(r) <- 300 + 10 * sin(g[, 1] / 700) + 8 * cos(g[, 2] / 900)
  p$land <- terra::extract(r, p, method = "bilinear")[[2]]
  a <- ps_land_surface_benefit(p, r, minimum_training = 15)
  b <- ps_land_surface_benefit(p, "land", minimum_training = 15)
  expect_equal(a$summary, b$summary); expect_identical(a$settings$land_surface, "raster")
})

test_that("test wells can be sampled reproducibly or named", {
  p <- benefit_wells(noise = 3); set.seed(4); before <- .Random.seed
  one <- ps_land_surface_benefit(p, "land", minimum_training = 15, maximum_tests = 5, seed = 2)
  two <- ps_land_surface_benefit(p, "land", minimum_training = 15, maximum_tests = 5, seed = 2)
  expect_identical(.Random.seed, before)
  expect_identical(one$relief_tests, two$relief_tests); expect_equal(one$summary$test_wells, 5)
  named <- ps_land_surface_benefit(p, "land", minimum_training = 15, test_wells = one$relief_tests$well)
  expect_equal(named$summary$unsampled_relief, one$summary$unsampled_relief)
  steps <- character()
  ps_land_surface_benefit(p, "land", minimum_training = 15, maximum_tests = 2,
                          progress = function(i, n, id, status) steps <<- c(steps, status))
  expect_identical(steps, c("started", "success", "started", "success"))
})

test_that("unusable input stops or warns with a class", {
  p <- benefit_wells(noise = 3); input <- "potentiomap_input_error"
  expect_error(ps_land_surface_benefit(p, "elevation"), class = input)
  expect_error(ps_land_surface_benefit(p, 3), class = input)
  expect_error(ps_land_surface_benefit(p, "land", pair_range = c(2, 1)), class = input)
  expect_error(ps_land_surface_benefit(p, "land", test_wells = "none"), class = input)
  expect_error(ps_land_surface_benefit(p, "land", minimum_training = 36, test_wells = "W15"), class = input)
  gap <- p; gap$land[3] <- NA; expect_error(ps_land_surface_benefit(gap, "land"), "missing at 1 of 36", class = input)
  flat <- p; flat$land <- 500; expect_error(ps_land_surface_benefit(flat, "land"), class = input)
  twice <- rbind(p, p[1]); twice$Name <- sprintf("T%02d", seq_len(nrow(twice)))
  expect_error(ps_land_surface_benefit(twice, "land"), "share a location", class = input)
  other <- terra::rast(terra::ext(0, 1, 0, 1), resolution = 0.5, crs = "EPSG:4326", vals = 1)
  expect_error(ps_land_surface_benefit(p, other), class = "potentiomap_crs_error")

  warned <- "potentiomap_land_surface_warning"
  low <- p; low$land <- low$land - 400
  expect_warning(b <- ps_land_surface_benefit(low, "land", minimum_training = 15), class = warned)
  expect_match(b$warnings, "above land surface"); expect_equal(nrow(b$conditions), 1)
  expect_warning(b <- ps_land_surface_benefit(p, "land", minimum_training = 36), class = warned)
  expect_true(is.na(b$summary$expected_ratio)); expect_equal(b$summary$test_wells, 0)
  expect_warning(b <- ps_land_surface_benefit(p, "land", minimum_training = 15, pair_range = c(0, 0.01)), class = warned)
  expect_true(is.na(b$summary$head_scatter))
})
