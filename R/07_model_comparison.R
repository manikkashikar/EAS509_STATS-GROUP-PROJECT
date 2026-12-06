# Selection-period accuracy in AUD millions and challenger choice.

mae  <- function(e) mean(abs(e))
rmse <- function(e) sqrt(mean(e^2))

metrics_by_horizon <- function(scored) {
  g <- unique(scored[, c("model", "horizon")])
  out <- do.call(rbind, lapply(seq_len(nrow(g)), function(i) {
    e <- scored$signed_error[scored$model == g$model[i] & scored$horizon == g$horizon[i]]
    data.frame(model = g$model[i], horizon = g$horizon[i], n = length(e),
               MAE = mae(e), RMSE = rmse(e), mean_signed_error = mean(e))
  }))
  out[order(out$model, out$horizon), ]
}

# Pooled metrics are computed from all records, not by averaging the
# horizon-level RMSE values.
metrics_pooled <- function(scored) {
  do.call(rbind, lapply(unique(scored$model), function(m) {
    e <- scored$signed_error[scored$model == m]
    data.frame(model = m, records = length(e), MAE = mae(e), RMSE = rmse(e))
  }))
}

metrics_wide <- function(by_h) {
  w <- reshape(by_h[, c("model", "horizon", "MAE", "RMSE")], idvar = "model",
               timevar = "horizon", direction = "wide", sep = "_h")
  w[, c("model", "MAE_h1", "RMSE_h1", "MAE_h2", "RMSE_h2", "MAE_h3", "RMSE_h3")]
}

# Predeclared rule: the challenger is the non-benchmark model with the lowest
# horizon-1 selection MAE. The benchmark is always the other finalist.
select_challenger <- function(by_h) {
  cand <- by_h[by_h$model != "seasonal_naive" & by_h$horizon == CONFIG$action_lead, ]
  cand <- cand[order(cand$MAE, cand$model), ]
  cand$model[1]
}

plot_model_comparison <- function(by_h, file) {
  models <- c("seasonal_naive", "arima_logdiff", "ets_logdiff")
  cols <- c("grey55", "#2F6DB4", "#B4442F")
  grDevices::png(file, width = 1800, height = 800, res = 160)
  on.exit(grDevices::dev.off())
  graphics::par(mfrow = c(1, 2), mar = c(4, 4.5, 3, 1))
  for (metric in c("MAE", "RMSE")) {
    m <- t(vapply(models, function(md) by_h[by_h$model == md, metric][order(by_h$horizon[by_h$model == md])],
                  numeric(3)))
    bp <- graphics::barplot(m, beside = TRUE, col = cols, names.arg = paste("h =", 1:3),
                            ylab = paste(metric, "(AUD millions)"), ylim = c(0, max(m) * 1.45),
                            main = sprintf("%s by horizon, selection Jul 2011-Jun 2014 (n = 34 each)", metric),
                            cex.main = 0.9)
    graphics::text(bp, m, sprintf("%.1f", m), pos = 3, cex = 0.75)
    if (metric == "MAE") graphics::legend("topright", legend = MODEL_LABELS[models], fill = cols, bty = "n", cex = 0.7)
  }
}
