# Final-block figures and simple diagnostics. Each forecast panel shows one
# horizon, so every point on a line comes from a different origin but the
# same lead time (no path is stitched across horizons).

COL_SN <- "#B4442F"; COL_CH <- "#2F6DB4"; COL_REF <- "#6B6B6B"

month_axis <- function(x) {
  ticks <- x[index_month(x) %in% c(1, 4, 7, 10)]
  graphics::axis(1, at = ticks, labels = paste(month.abb[index_month(ticks)], index_year(ticks) %% 100,
                                              sep = " "), cex.axis = 0.7)
}

plot_final_forecasts <- function(scored, file) {
  grDevices::png(file, width = 2100, height = 720, res = 170)
  on.exit(grDevices::dev.off())
  graphics::par(mfrow = c(1, 3), mar = c(3.2, 4.2, 2.6, 0.6), mgp = c(2.2, 0.6, 0))
  yl <- range(c(scored$actual, scored$point_forecast))
  for (h in CONFIG$horizons) {
    sn <- scored[scored$model == "seasonal_naive" & scored$horizon == h, ]
    ch <- scored[scored$model == STAGE3$challenger & scored$horizon == h, ]
    sn <- sn[order(sn$target_index), ]; ch <- ch[order(ch$target_index), ]
    x <- ch$target_index
    graphics::plot(x, ch$actual, type = "n", ylim = yl, xaxt = "n", xlab = "",
                   ylab = if (h == 1) "Turnover (AUD millions)" else "",
                   main = sprintf("h = %d: targets %s-%s (16 forecasts)", h,
                                  index_to_label(min(x)), index_to_label(max(x))), cex.main = 0.95)
    month_axis(x)
    graphics::grid(nx = NA, ny = NULL, col = "grey90", lty = 1)
    graphics::lines(x, sn$point_forecast, col = COL_SN, lwd = 2, lty = 2)
    graphics::lines(x, ch$point_forecast, col = COL_CH, lwd = 2)
    graphics::lines(x, ch$actual, col = "black", lwd = 1)
    graphics::points(x, ch$actual, pch = 19, cex = 0.7)
    if (h == 1) graphics::legend("topright", bty = "n", cex = 0.8,
                                 legend = c("Actual", "ARIMA on seasonal log growth", "Seasonal naive"),
                                 col = c("black", COL_CH, COL_SN), lty = c(1, 1, 2), lwd = c(1, 2, 2),
                                 pch = c(19, NA, NA), pt.cex = 0.7)
  }
}

plot_final_accuracy <- function(by_h, file) {
  grDevices::png(file, width = 1800, height = 700, res = 170)
  on.exit(grDevices::dev.off())
  graphics::par(mfrow = c(1, 2), mar = c(3, 4.2, 2.6, 0.6), mgp = c(2.2, 0.6, 0))
  for (metric in c("MAE", "RMSE")) {
    m <- rbind(by_h[by_h$model == "seasonal_naive", metric], by_h[by_h$model == STAGE3$challenger, metric])
    bp <- graphics::barplot(m, beside = TRUE, col = c(COL_SN, COL_CH), border = NA, space = c(0.15, 0.8),
                            names.arg = paste("h =", CONFIG$horizons), ylim = c(0, max(m) * 1.3),
                            ylab = paste(metric, "(AUD millions)"),
                            main = sprintf("Final %s by horizon, Jul 2017-Dec 2018 (n = 16 each)", metric),
                            cex.main = 0.9)
    graphics::text(bp, m, sprintf("%.1f", m), pos = 3, cex = 0.75)
    if (metric == "MAE") graphics::legend("topright", bty = "n", cex = 0.75, fill = c(COL_SN, COL_CH), border = NA,
                                          legend = c("Seasonal naive", "ARIMA on seasonal log growth"))
  }
}

plot_final_intervals <- function(scored, file) {
  grDevices::png(file, width = 2000, height = 760, res = 170)
  on.exit(grDevices::dev.off())
  graphics::par(mfrow = c(1, 2), mar = c(3.2, 4.2, 2.6, 0.6), mgp = c(2.2, 0.6, 0))
  d1 <- scored[scored$horizon == 1, ]
  yl <- range(c(d1$lower_model_90, d1$upper_model_90, d1$lower_empirical_90, d1$upper_empirical_90, d1$actual))
  for (m in FINALISTS) {
    d <- d1[d1$model == m, ]
    d <- d[order(d$target_index), ]
    x <- d$target_index
    col <- if (m == "seasonal_naive") COL_SN else COL_CH
    graphics::plot(x, d$actual, type = "n", ylim = yl, xaxt = "n", xlab = "",
                   ylab = "Turnover (AUD millions)",
                   main = sprintf("%s, h = 1, final targets Jul 2017-Oct 2018", MODEL_LABELS[[m]]), cex.main = 0.85)
    month_axis(x)
    graphics::polygon(c(x, rev(x)), c(d$lower_model_90, rev(d$upper_model_90)),
                      col = grDevices::adjustcolor(col, 0.22), border = NA)
    graphics::lines(x, d$lower_empirical_90, lty = 2, col = col)
    graphics::lines(x, d$upper_empirical_90, lty = 2, col = col)
    graphics::lines(x, d$point_forecast, col = col, lwd = 2)
    graphics::points(x, d$actual, pch = 19, cex = 0.7)
    graphics::legend("topleft", bty = "n", cex = 0.7,
                     legend = c("Actual", "Point forecast", "Model-based 90%",
                                sprintf("Empirical 90%% (frozen q = %.2f)", d$empirical_radius_q[1])),
                     col = c("black", col, grDevices::adjustcolor(col, 0.4), col),
                     pch = c(19, NA, 15, NA), lty = c(NA, 1, NA, 2), lwd = c(NA, 2, NA, 1), pt.cex = c(0.7, 1, 2, 1))
  }
}

plot_final_policy_costs <- function(costs, file) {
  m <- t(as.matrix(costs[, c("cost_r_1.25", "cost_r_2.50", "cost_r_5.00")]))
  colnames(m) <- sub(" / ", "\n", costs$policy)
  grDevices::png(file, width = 1900, height = 760, res = 170)
  on.exit(grDevices::dev.off())
  graphics::par(mar = c(4.2, 4.2, 2.6, 0.6), mgp = c(2.2, 0.6, 0))
  cols <- c("#A9C2E3", COL_CH, "#1B3F6B")
  bp <- graphics::barplot(m, beside = TRUE, col = cols, border = NA, ylim = c(0, max(m) * 1.2),
                          ylab = "Cost (false-alarm units)", cex.names = 0.72,
                          main = sprintf("Final replay, targets Jul 2017-Oct 2018: N = %d decisions, E = %d shortfalls",
                                         costs$N[1], costs$E[1]), cex.main = 0.9)
  graphics::text(bp, m, formatC(m, format = "f", digits = 2), pos = 3, cex = 0.55)
  graphics::legend("topleft", bty = "n", cex = 0.75, fill = cols, border = NA,
                   legend = c("r = 1.25", "r = 2.5 (primary)", "r = 5"))
}

# Fitted ARIMA orders across the 16 final origins (the challenger is a
# procedure whose orders may change).
final_arima_orders <- function(scored) {
  d <- unique(scored[scored$model == STAGE3$challenger, c("origin", "fitted_spec")])
  agg <- stats::aggregate(origin ~ fitted_spec, data = d, FUN = length)
  names(agg)[2] <- "n_origins"
  agg$first_origin <- vapply(agg$fitted_spec, function(s) min(d$origin[d$fitted_spec == s]), "")
  agg$last_origin <- vapply(agg$fitted_spec, function(s) max(d$origin[d$fitted_spec == s]), "")
  agg[order(agg$first_origin), ]
}

# Lag-1 and lag-2 autocorrelation of the final errors by model and horizon
# (16 errors each; descriptive only, rough 95% band +/- 2 / sqrt(16) = 0.5).
final_error_acf <- function(scored) {
  g <- unique(scored[, c("model", "horizon")])
  out <- do.call(rbind, lapply(seq_len(nrow(g)), function(i) {
    d <- scored[scored$model == g$model[i] & scored$horizon == g$horizon[i], ]
    e <- d$signed_error[order(d$origin_index)]
    a <- stats::acf(e, lag.max = 2, plot = FALSE)$acf[2:3]
    data.frame(model = g$model[i], horizon = g$horizon[i], n = length(e), acf_lag1 = a[1], acf_lag2 = a[2],
               band_95 = 2 / sqrt(length(e)))
  }))
  out[order(match(out$model, FINALISTS), out$horizon), ]
}
