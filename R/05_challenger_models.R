# Challenger candidates. Both follow the Stage 1 modelling consequence: they
# model the seasonal difference of log turnover (year-over-year log growth)
#   z(t) = log Turnover(t) - log Turnover(t - 12)
# and convert back to AUD millions with
#   Forecast(o + h) = Turnover(o + h - 12) * exp(zhat(o + h)).
# For h = 1, 2, 3 the value Turnover(o + h - 12) is already observed at the
# origin, so the reconstruction uses no future information.
#
# Point-forecast convention (fixed before the selection run): exp() of the
# forecast of z. Under Gaussian errors on the log scale this is the
# conditional median of turnover, not the mean. We keep the median because
# the selection metric is MAE. Investigation A evaluates the signed errors of
# exactly this point forecast.
#
# Interval convention: the 90% endpoints of z are transformed with the same
# formula. exp() is monotone, so a 90% interval for z maps to a 90%
# interval for turnover.
#
# The seasonal difference is applied once, when z is built. The ARIMA search
# is therefore restricted to D = 0 so that it cannot difference seasonally a
# second time; it may still take one ordinary difference (d <= 1).

seasonal_log_growth <- function(history) {
  y <- history$turnover
  n <- length(y)
  if (n <= CONFIG$frequency) stop("Need more than 12 observations for z(t)")
  z <- log(y[(CONFIG$frequency + 1):n]) - log(y[1:(n - CONFIG$frequency)])
  data.frame(month_index = history$month_index[(CONFIG$frequency + 1):n], z = z)
}

reconstruct_turnover <- function(history, origin, horizons, z_values) {
  turnover_at(history, origin + horizons - 12L) * exp(z_values)
}

# ARIMA search settings (frozen): forecast::auto.arima on z with frequency 12,
# d chosen by KPSS tests with max.d = 1, D = 0, non-seasonal p, q <= 5,
# seasonal P, Q <= 2, constant allowed, AICc, stepwise search with exact
# likelihood (approximation = FALSE). Orders are re-selected at every origin.
ARIMA_SETTINGS <- list(d = NA, max.d = 1, D = 0, max.D = 0, seasonal = TRUE,
                       max.p = 5, max.q = 5, max.P = 2, max.Q = 2,
                       ic = "aicc", stepwise = TRUE, approximation = FALSE,
                       allowdrift = TRUE, allowmean = TRUE)

forecast_arima_logdiff <- function(history, origin, horizons = CONFIG$horizons) {
  assert_history_ends_by(history, origin)
  zd <- seasonal_log_growth(history)
  z <- as_monthly_ts(zd$z, min(zd$month_index))
  fit <- do.call(forecast::auto.arima, c(list(y = z), ARIMA_SETTINGS))
  fc <- forecast::forecast(fit, h = max(horizons), level = CONFIG$interval_level)
  ord <- forecast::arimaorder(fit)
  spec <- sprintf("ARIMA(%d,%d,%d)(%d,%d,%d)[12]%s", ord[1], ord[2], ord[3],
                  ifelse(is.na(ord[4]), 0, ord[4]), ifelse(is.na(ord[5]), 0, ord[5]),
                  ifelse(is.na(ord[6]), 0, ord[6]),
                  ifelse(any(grepl("drift|intercept", names(stats::coef(fit)))), " with constant", ""))
  data.frame(horizon = horizons,
             point_forecast = reconstruct_turnover(history, origin, horizons, as.numeric(fc$mean)[horizons]),
             lower_model_90 = reconstruct_turnover(history, origin, horizons, as.numeric(fc$lower)[horizons]),
             upper_model_90 = reconstruct_turnover(history, origin, horizons, as.numeric(fc$upper)[horizons]),
             fitted_spec = spec, stringsAsFactors = FALSE)
}

# ETS settings (frozen): forecast::ets on z with frequency 12, model "ZZZ"
# restricted to additive components (z can be zero or negative, so
# multiplicative error/trend/season are not valid), damping chosen
# automatically, AICc. Components and parameters re-estimated at every origin.
ETS_SETTINGS <- list(model = "ZZZ", additive.only = TRUE, damped = NULL, ic = "aicc")

forecast_ets_logdiff <- function(history, origin, horizons = CONFIG$horizons) {
  assert_history_ends_by(history, origin)
  zd <- seasonal_log_growth(history)
  z <- as_monthly_ts(zd$z, min(zd$month_index))
  fit <- do.call(forecast::ets, c(list(y = z), ETS_SETTINGS))
  fc <- forecast::forecast(fit, h = max(horizons), level = CONFIG$interval_level)
  data.frame(horizon = horizons,
             point_forecast = reconstruct_turnover(history, origin, horizons, as.numeric(fc$mean)[horizons]),
             lower_model_90 = reconstruct_turnover(history, origin, horizons, as.numeric(fc$lower)[horizons]),
             upper_model_90 = reconstruct_turnover(history, origin, horizons, as.numeric(fc$upper)[horizons]),
             fitted_spec = fit$method, stringsAsFactors = FALSE)
}

MODELS <- list(
  seasonal_naive = forecast_seasonal_naive,
  arima_logdiff  = forecast_arima_logdiff,
  ets_logdiff    = forecast_ets_logdiff
)

MODEL_LABELS <- c(seasonal_naive = "Seasonal naive",
                  arima_logdiff  = "ARIMA on seasonal log growth",
                  ets_logdiff    = "ETS on seasonal log growth")
