# Empirical 90% intervals from calibration absolute errors.
# For each finalist and horizon: sort the n absolute errors, take
# k = ceiling(0.90 * (n + 1)); the radius q is the k-th smallest. The interval
# is point forecast +/- q. With n = 34, k = 32. We use the order statistic
# directly, not quantile(), which interpolates.

MIN_ERRORS_PER_RADIUS <- 20L

empirical_radius <- function(errors, level = CONFIG$interval_level / 100) {
  a <- sort(abs(errors))
  n <- length(a)
  if (n < MIN_ERRORS_PER_RADIUS) stop("Only ", n, " errors; at least 20 are required per radius")
  k <- ceiling(level * (n + 1))
  if (k > n) stop("k = ", k, " exceeds n = ", n)
  list(n = n, k = as.integer(k), q = a[k])
}

empirical_radii_table <- function(scored) {
  g <- unique(scored[, c("model", "horizon")])
  out <- do.call(rbind, lapply(seq_len(nrow(g)), function(i) {
    e <- scored$signed_error[scored$model == g$model[i] & scored$horizon == g$horizon[i]]
    r <- empirical_radius(e)
    data.frame(model = g$model[i], horizon = g$horizon[i], n = r$n, k = r$k,
               empirical_radius_q = r$q, pooled = FALSE)
  }))
  out[order(out$model, out$horizon), ]
}

add_empirical_bounds <- function(scored, radii) {
  key <- paste(scored$model, scored$horizon)
  q <- radii$empirical_radius_q[match(key, paste(radii$model, radii$horizon))]
  scored$empirical_radius_q <- q
  scored$lower_empirical_90 <- scored$point_forecast - q
  scored$upper_empirical_90 <- scored$point_forecast + q
  scored
}

# Descriptive comparison of the two interval types. Coverage of the empirical
# interval is measured on the same errors that set q, so it is in-sample by
# construction and is labelled that way.
interval_summary_table <- function(scored) {
  g <- unique(scored[, c("model", "horizon")])
  out <- do.call(rbind, lapply(seq_len(nrow(g)), function(i) {
    d <- scored[scored$model == g$model[i] & scored$horizon == g$horizon[i], ]
    rbind(
      data.frame(model = g$model[i], horizon = g$horizon[i], interval = "model_based_90", n = nrow(d),
                 mean_width = mean(d$upper_model_90 - d$lower_model_90),
                 coverage = mean(d$actual >= d$lower_model_90 & d$actual <= d$upper_model_90),
                 coverage_note = "out-of-sample (intervals issued at each origin)"),
      data.frame(model = g$model[i], horizon = g$horizon[i], interval = "empirical_90", n = nrow(d),
                 mean_width = mean(d$upper_empirical_90 - d$lower_empirical_90),
                 coverage = mean(d$actual >= d$lower_empirical_90 & d$actual <= d$upper_empirical_90),
                 coverage_note = "descriptive only: same errors used to set q")
    )
  }))
  out[order(out$model, out$horizon, out$interval), ]
}

plot_prediction_intervals <- function(scored, radii, challenger, file) {
  grDevices::png(file, width = 1800, height = 800, res = 160)
  on.exit(grDevices::dev.off())
  graphics::par(mfrow = c(1, 2), mar = c(4, 4.5, 3, 1))
  for (m in c("seasonal_naive", challenger)) {
    d <- scored[scored$model == m & scored$horizon == 1, ]
    d <- d[order(d$target_index), ]
    x <- d$target_index
    yl <- range(c(d$lower_model_90, d$upper_model_90, d$lower_empirical_90, d$upper_empirical_90, d$actual))
    graphics::plot(x, d$actual, type = "n", ylim = yl, xaxt = "n", xlab = "Target month",
                   ylab = "Turnover (AUD millions)",
                   main = sprintf("%s, h = 1, calibration Jul 2014-Jun 2017 (n = %d)", MODEL_LABELS[[m]], nrow(d)),
                   cex.main = 0.85)
    ticks <- x[index_month(x) %in% c(1, 7)]
    graphics::axis(1, at = ticks, labels = index_to_ym(ticks), cex.axis = 0.75)
    graphics::polygon(c(x, rev(x)), c(d$lower_model_90, rev(d$upper_model_90)),
                      col = grDevices::adjustcolor("#2F6DB4", 0.25), border = NA)
    graphics::lines(x, d$lower_empirical_90, lty = 2, col = "#B4442F")
    graphics::lines(x, d$upper_empirical_90, lty = 2, col = "#B4442F")
    graphics::lines(x, d$point_forecast, col = "#2F6DB4", lwd = 2)
    graphics::points(x, d$actual, pch = 19, cex = 0.6)
    graphics::legend("topleft", bty = "n", cex = 0.75,
                     legend = c("Actual", "Point forecast", "Model-based 90%",
                                sprintf("Empirical 90%% (q = %.1f)", radii$empirical_radius_q[radii$model == m & radii$horizon == 1])),
                     col = c("black", "#2F6DB4", grDevices::adjustcolor("#2F6DB4", 0.4), "#B4442F"),
                     pch = c(19, NA, 15, NA), lty = c(NA, 1, NA, 2), lwd = c(NA, 2, NA, 1), pt.cex = c(0.6, 1, 2, 1))
  }
}
