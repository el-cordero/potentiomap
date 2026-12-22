# Rebuild the README and website figures from package output.
# Run from the package root: Rscript data-raw/make-figures.R
devtools::load_all(".", quiet = TRUE)

wells <- ps_make_points(synthetic_wells, "x", "y", "gw_elevation", "well_id",
                        "EPSG:26916", head_unit = "m")
fit <- suppressWarnings(ps_interpolate(wells, methods = "TPS", grid_res = 10,
                                       mask = ps_sample_aoi(), return = "result"))
surface <- fit$surfaces$TPS
contours <- ps_contours(surface, interval = 1)
heads <- hcl.colors(64, "RdYlBu", rev = TRUE)

# Website hero: the map alone, no axes, transparent around the study area.
png("pkgdown/assets/hero-map.png", 1500, 1240, res = 200, bg = "transparent")
flow <- suppressWarnings(ps_flow_arrows(surface, res_factor = 30, scale = 105,
                                        endpoint_action = "shorten"))
terra::plot(surface, col = heads, axes = FALSE, legend = FALSE, mar = c(0, 0, 0, 0),
            background = NA)
terra::lines(ps_contours(surface, interval = 0.5), col = "#33454f55", lwd = 0.8)
terra::lines(contours, col = "#22323b", lwd = 1.6)
.draw_arrows(flow)
terra::points(wells, pch = 21, bg = "white", cex = 1.1)
.label_contours(contours)
dev.off()

# README: the map beside its data-support contours.
png("man/figures/home-overview.png", 2000, 860, res = 170, bg = "white")
par(mfrow = c(1, 2))
ps_quicklook(surface, contours, wells, arrows = flow, label_points = FALSE,
             title = "Potentiometric surface (m)", mar = c(2, 3, 2.5, 4))
classed <- suppressWarnings(ps_contour_support(
  contours, points = wells, surface = surface,
  supported_distance = 350, approximate_distance = 700
))
plot(classed, col = "#1f5f8b", lwd = 2, label_levels = TRUE, legend_position = NULL,
     main = "Solid near wells, dashed where sparse", mar = c(2, 3, 2.5, 4))
terra::points(wells, pch = 21, bg = "white")
dev.off()
