# Expanding-window rolling-origin forecasting.
#
# At each eligible origin o:
#   1. history = all observations with month <= o (released by month close);
#   2. the model is refitted from scratch on that history (orders/components
#      re-selected, parameters re-estimated);
#   3. forecasts for h = 1, 2, 3 are stored before any outcome is attached;
#   4. outcomes are attached afterwards in score_forecasts().
# Every model gets the same origins, horizons and history.

generate_forecasts <- function(series, block, models = MODELS) {
  origins <- eligible_origins(block)
  r <- block_range(block)
  out <- list()
  for (m in names(models)) {
    for (o in origins) {
      history <- series[series$month_index <= o, c("month_index", "turnover")]
      fc <- tryCatch(models[[m]](history, o),
                     error = function(e) stop(sprintf("Model %s failed at origin %s: %s",
                                                      m, index_to_ym(o), conditionMessage(e))))
      fc$model <- m
      fc$block <- block
      fc$origin_index <- o
      fc$target_index <- o + fc$horizon
      fc$training_start <- index_to_ym(min(history$month_index))
      fc$training_end <- index_to_ym(max(history$month_index))
      out[[length(out) + 1]] <- fc
    }
  }
  fc <- do.call(rbind, out)
  stopifnot(all(fc$target_index >= r["start"] & fc$target_index <= r["end"]))
  fc
}

score_forecasts <- function(forecasts, series) {
  f <- forecasts
  f$actual <- turnover_at(series, f$target_index)
  f$previous_year_turnover <- turnover_at(series, f$target_index - 12L)
  f$threshold <- event_threshold(f$previous_year_turnover)
  f$signed_error <- f$actual - f$point_forecast          # actual minus forecast
  f$absolute_error <- abs(f$signed_error)
  f$squared_error <- f$signed_error^2
  f$origin <- index_to_ym(f$origin_index)
  f$target_month <- index_to_ym(f$target_index)
  cols <- c("model", "block", "origin", "target_month", "horizon",
            "training_start", "training_end", "actual", "point_forecast",
            "lower_model_90", "upper_model_90", "signed_error", "absolute_error",
            "squared_error", "previous_year_turnover", "threshold", "fitted_spec",
            "origin_index", "target_index")
  f <- f[order(f$model, f$origin_index, f$horizon), cols]
  rownames(f) <- NULL
  f
}
