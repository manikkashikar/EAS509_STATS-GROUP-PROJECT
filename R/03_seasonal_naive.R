# Seasonal naive benchmark on the original turnover scale.
#   Forecast(o + h | o) = Turnover(o + h - 12),  h = 1, 2, 3.
# Model-based 90% intervals come from forecast::snaive(), which uses the
# standard deviation of the in-sample seasonal-naive residuals
# (y_t - y_{t-12}) available at the origin. For h <= 12 the interval width
# does not grow with h because each forecast repeats one past value.

as_monthly_ts <- function(values, first_index) {
  stats::ts(values, start = c(index_year(first_index), index_month(first_index)),
            frequency = CONFIG$frequency)
}

forecast_seasonal_naive <- function(history, origin, horizons = CONFIG$horizons) {
  assert_history_ends_by(history, origin)
  y <- as_monthly_ts(history$turnover, min(history$month_index))
  fc <- forecast::snaive(y, h = max(horizons), level = CONFIG$interval_level)
  point <- as.numeric(fc$mean)[horizons]
  # Defensive check that the package agrees with the textbook definition.
  manual <- turnover_at(history, origin + horizons - 12L)
  if (max(abs(point - manual)) > 1e-8) stop("snaive() disagrees with y(t-12) at origin ", index_to_ym(origin))
  data.frame(horizon = horizons, point_forecast = point,
             lower_model_90 = as.numeric(fc$lower)[horizons],
             upper_model_90 = as.numeric(fc$upper)[horizons],
             fitted_spec = "SNAIVE(12)", stringsAsFactors = FALSE)
}
