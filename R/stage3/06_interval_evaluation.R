# Final interval evaluation: 2 finalists x 2 interval methods (model-based
# 90%, empirical 90% with frozen radii) x 16 origins x 3 horizons.
#
# Coverage is inclusive (lower <= actual <= upper). The Winkler score for a
# central (1 - alpha) interval is the width plus (2 / alpha) times the
# distance by which the actual falls outside; with alpha = 0.10 the penalty
# is 20 per AUD million outside. Lower is better.
#
# The 48 intervals per combination come from overlapping forecast paths that
# share target months, so they are not 48 independent trials.

winkler_score <- function(actual, lower, upper, alpha = 1 - CONFIG$interval_level / 100) {
  stopifnot(all(lower <= upper))
  width <- upper - lower
  width + (2 / alpha) * pmax(lower - actual, 0) + (2 / alpha) * pmax(actual - upper, 0)
}

INTERVAL_METHODS <- c(model_based = "Model-based", empirical = "Empirical")

final_interval_records <- function(scored) {
  one <- function(method, lower, upper) {
    data.frame(series_id = scored$series_id, model = scored$model, origin = scored$origin,
               target_month = scored$target_month, horizon = scored$horizon,
               actual = scored$actual, point_forecast = scored$point_forecast,
               interval_method = method, nominal_level = CONFIG$interval_level / 100,
               lower_bound = lower, upper_bound = upper,
               covered = scored$actual >= lower & scored$actual <= upper,
               width = upper - lower,
               winkler_score = winkler_score(scored$actual, lower, upper),
               stringsAsFactors = FALSE)
  }
  out <- rbind(one("model_based", scored$lower_model_90, scored$upper_model_90),
               one("empirical", scored$lower_empirical_90, scored$upper_empirical_90))
  out[order(match(out$model, FINALISTS), out$interval_method != "model_based", out$origin, out$horizon), ]
}

summarise_intervals <- function(records, by_horizon = FALSE) {
  keys <- c("model", "interval_method", if (by_horizon) "horizon")
  g <- unique(records[, keys, drop = FALSE])
  out <- do.call(rbind, lapply(seq_len(nrow(g)), function(i) {
    sel <- Reduce(`&`, lapply(keys, function(k) records[[k]] == g[[k]][i]))
    d <- records[sel, ]
    cbind(g[i, , drop = FALSE],
          data.frame(covered = sum(d$covered), total = nrow(d), coverage = mean(d$covered),
                     below = sum(d$actual < d$lower_bound), above = sum(d$actual > d$upper_bound),
                     mean_width = mean(d$width), mean_winkler = mean(d$winkler_score)))
  }))
  out$label <- MODEL_LABELS[out$model]
  out$method_label <- INTERVAL_METHODS[out$interval_method]
  o <- order(match(out$model, FINALISTS), out$interval_method != "model_based",
             if (by_horizon) out$horizon else rep(0, nrow(out)))
  out <- out[o, ]
  rownames(out) <- NULL
  out
}
