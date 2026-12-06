# Diagnostics, selection evidence only.
#  (a) ACF of the challenger's out-of-sample h = 1 selection errors, ordered
#      by origin (n = 34). This is what Investigation A's dependence
#      correction has to handle.
#  (b) Ljung-Box test on the in-sample residuals of the challenger fitted at
#      the last selection origin (Mar 2014), as supporting evidence on
#      whether the model left autocorrelation in z.

forecast_error_acf <- function(scored, model, max_lag = 6) {
  rows <- lapply(CONFIG$horizons, function(h) {
    e <- scored[scored$model == model & scored$horizon == h, ]
    e <- e$signed_error[order(e$origin_index)]
    a <- stats::acf(e, lag.max = max_lag, plot = FALSE)$acf[-1]
    data.frame(model = model, horizon = h, n = length(e), lag = seq_len(max_lag), acf = a,
               bound_95 = 1.96 / sqrt(length(e)))
  })
  do.call(rbind, rows)
}

insample_ljung_box <- function(series, model, origin) {
  history <- series[series$month_index <= origin, ]
  zd <- seasonal_log_growth(history)
  z <- as_monthly_ts(zd$z, min(zd$month_index))
  fit <- if (model == "arima_logdiff") {
    do.call(forecast::auto.arima, c(list(y = z), ARIMA_SETTINGS))
  } else {
    do.call(forecast::ets, c(list(y = z), ETS_SETTINGS))
  }
  res <- stats::residuals(fit)
  npar <- length(stats::coef(fit))
  out <- lapply(c(12, 24), function(L) {
    lb <- stats::Box.test(res, lag = L, type = "Ljung-Box", fitdf = min(npar, L - 1))
    data.frame(model = model, fit_origin = index_to_ym(origin), residual_n = length(res),
               lag = L, fitdf = min(npar, L - 1), statistic = unname(lb$statistic),
               p_value = lb$p.value)
  })
  do.call(rbind, out)
}

plot_forecast_error_acf <- function(acf_tab, label, file) {
  grDevices::png(file, width = 1800, height = 650, res = 160)
  on.exit(grDevices::dev.off())
  graphics::par(mfrow = c(1, 3), mar = c(4, 4, 3, 1))
  for (h in CONFIG$horizons) {
    d <- acf_tab[acf_tab$horizon == h, ]
    graphics::plot(d$lag, d$acf, type = "h", lwd = 3, ylim = c(-0.6, 1), xlab = "Lag (origins)",
                   ylab = "Autocorrelation", main = sprintf("%s, h = %d (n = %d)", label, h, d$n[1]),
                   cex.main = 0.9)
    graphics::abline(h = 0)
    graphics::abline(h = c(-1, 1) * d$bound_95[1], lty = 2, col = "#2F6DB4")
  }
  graphics::mtext("ACF of selection forecast errors (actual - forecast, AUD millions), origins Jun 2011-Mar 2014",
                  side = 3, outer = TRUE, line = -1.2, cex = 0.8)
}
