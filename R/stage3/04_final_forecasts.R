# Stage 3 final forecasts for the two frozen finalists.
#
# For each of the 16 eligible final origins (Jun 2017 - Sep 2018):
#   1. load the series with cutoff = origin (later months are dropped by the
#      loader, so the model cannot see them);
#   2. refit the frozen procedure (seasonal naive, or auto.arima on seasonal
#      log growth with the frozen search settings) and forecast h = 1, 2, 3;
#   3. store the forecasts.
# Outcomes are attached only after every forecast has been generated
# (score_final_forecasts), and the empirical bounds use the six frozen radii.

FINALISTS <- c("seasonal_naive", "arima_logdiff")

generate_final_forecasts <- function(path = project_path(DATA_FILE_DEFAULT), models = FINALISTS) {
  origins <- eligible_origins("final")
  out <- list()
  for (m in models) {
    for (o in origins) {
      history <- load_series_stage3(index_to_ym(o), path)
      stopifnot(max(history$month_index) == o)
      fc <- tryCatch(MODELS[[m]](history[, c("month_index", "turnover")], o),
                     error = function(e) stop(sprintf("Model %s failed at origin %s: %s",
                                                      m, index_to_ym(o), conditionMessage(e))))
      fc$model <- m
      fc$block <- "final"
      fc$origin_index <- o
      fc$target_index <- o + fc$horizon
      fc$training_start <- index_to_ym(min(history$month_index))
      fc$training_end <- index_to_ym(max(history$month_index))
      out[[length(out) + 1]] <- fc
    }
  }
  fc <- do.call(rbind, out)
  r <- block_range("final")
  stopifnot(all(fc$target_index >= r["start"] & fc$target_index <= r["end"]))
  fc
}

# Attach outcomes (only now) and the frozen empirical bounds.
score_final_forecasts <- function(forecasts, path = project_path(DATA_FILE_DEFAULT), radii = frozen_radii()) {
  full <- load_series_stage3(STAGE3$data_cutoff, path)
  scored <- score_forecasts(forecasts, full)          # Stage 2 scorer: actual - forecast
  scored <- add_empirical_bounds(scored, radii)        # frozen q, no recalibration
  if (anyNA(scored$empirical_radius_q)) stop("Missing frozen radius for some model/horizon")
  scored$series_id <- CONFIG$series_id
  scored$state <- CONFIG$state
  scored$industry <- CONFIG$industry
  cols <- c("series_id", "state", "industry", "model", "origin", "target_month", "horizon",
            "actual", "point_forecast", "signed_error", "absolute_error", "squared_error",
            "lower_model_90", "upper_model_90", "lower_empirical_90", "upper_empirical_90",
            "empirical_radius_q", "previous_year_turnover", "threshold",
            "training_start", "training_end", "fitted_spec", "origin_index", "target_index")
  scored[order(scored$model, scored$origin_index, scored$horizon), cols]
}
