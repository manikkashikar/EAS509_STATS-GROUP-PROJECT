# Forecast model, rolling-origin and metric tests (selection outputs).
F <- "test_forecast_models.R"

dev <- load_series("2014-06")

# Seasonal log growth and reconstruction on a toy history.
toy <- data.frame(month_index = 1:26, turnover = c(rep(100, 12), rep(110, 12), 121, 99))
zd <- seasonal_log_growth(toy)
check(F, "z(t) = log y(t) - log y(t-12)", near(zd$z, log(toy$turnover[13:26] / toy$turnover[1:14])))
check(F, "z is differenced once (length n - 12)", nrow(zd) == nrow(toy) - 12)
check(F, "reconstruction: y(o+h-12) * exp(z)",
      near(reconstruct_turnover(toy, 24L, 1:2, c(log(1.1), 0)), c(110 * 1.1, 110)))
check(F, "ARIMA search forbids a second seasonal difference", ARIMA_SETTINGS$D == 0 && ARIMA_SETTINGS$max.D == 0)
check(F, "ETS restricted to additive components", isTRUE(ETS_SETTINGS$additive.only))

# Metrics
e <- c(-2, 1, 3)
check(F, "MAE", near(mae(e), 2))
check(F, "RMSE", near(rmse(e), sqrt(14 / 3)))

sel_file <- "outputs/tables/selection_forecasts.csv"
if (!file.exists(sel_file)) {
  not_verified(F, "selection output checks", "run `Rscript run_stage2.R selection` first")
} else {
  s <- utils::read.csv(sel_file, stringsAsFactors = FALSE)
  check(F, "306 selection records, 102 per model", nrow(s) == 306 && all(table(s$model) == 102))
  check(F, "34 origins x 3 horizons per model", all(tapply(s$origin, s$model, function(x) length(unique(x))) == 34) &&
          all(table(s$model, s$horizon) == 34))
  check(F, "all models share identical origin/target/horizon sets", {
    k <- split(paste(s$origin, s$target_month, s$horizon), s$model)
    all(vapply(k, function(x) identical(sort(x), sort(k[[1]])), logical(1)))
  })
  check(F, "target = origin + horizon", all(s$target_index - s$origin_index == s$horizon))
  check(F, "training history ends at the origin", all(ym_to_index(s$training_end) == s$origin_index))
  check(F, "training starts Apr 1982 (expanding window)", all(s$training_start == "1982-04"))
  check(F, "targets inside selection block", all(s$target_month >= "2011-07" & s$target_month <= "2014-06"))
  check(F, "signed error = actual - forecast", near(s$signed_error, s$actual - s$point_forecast, 1e-9))
  check(F, "absolute and squared errors consistent",
        near(s$absolute_error, abs(s$signed_error), 1e-9) && near(s$squared_error, s$signed_error^2, 1e-9))
  check(F, "seasonal naive = previous-year turnover in every record",
        near(s$point_forecast[s$model == "seasonal_naive"], s$previous_year_turnover[s$model == "seasonal_naive"], 1e-9))
  check(F, "lower <= point <= upper for all models",
        all(s$lower_model_90 <= s$point_forecast + 1e-9 & s$point_forecast <= s$upper_model_90 + 1e-9))
  check(F, "fitted ARIMA orders never include seasonal differencing",
        all(grepl("\\)\\([0-9],0,[0-9]\\)", s$fitted_spec[s$model == "arima_logdiff"])))
  by_h <- metrics_by_horizon(s)
  pooled <- metrics_pooled(s)
  check(F, "pooled RMSE computed from records (not mean of horizon RMSEs)", {
    m <- "arima_logdiff"
    near(pooled$RMSE[pooled$model == m], sqrt(mean(s$squared_error[s$model == m]))) &&
      !near(pooled$RMSE[pooled$model == m], mean(by_h$RMSE[by_h$model == m]), 1e-6)
  })
  saved <- utils::read.csv("outputs/tables/selection_metrics_long.csv")
  check(F, "saved metrics match recomputation", near(saved$MAE, by_h$MAE) && near(saved$RMSE, by_h$RMSE))
  ch <- utils::read.csv("outputs/tables/selected_challenger.csv")$challenger
  check(F, "challenger = lowest h = 1 selection MAE among non-benchmark models", {
    h1 <- by_h[by_h$horizon == 1 & by_h$model != "seasonal_naive", ]
    ch == h1$model[which.min(h1$MAE)]
  })
  # Spot check: refit one origin and compare with the stored record.
  o <- ym_to_index("2012-03")
  re <- forecast_arima_logdiff(dev[dev$month_index <= o, ], o)
  st <- s[s$model == "arima_logdiff" & s$origin_index == o, ]
  check(F, "ARIMA forecast at Mar 2012 reproduces", near(re$point_forecast, st$point_forecast[order(st$horizon)], 1e-6))
}
