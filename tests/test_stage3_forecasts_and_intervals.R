# Stage 3: final forecasts, accuracy, intervals and Winkler scores.
F <- "test_stage3_forecasts_and_intervals.R"
has <- function(n) file.exists(stage3_table(n))
rd <- function(n) utils::read.csv(stage3_table(n), stringsAsFactors = FALSE)

# ---- Winkler score on hand-worked examples (alpha = 0.10, penalty 20) ------
check(F, "Winkler: covered (100 in [90, 110]) = width 20", near(winkler_score(100, 90, 110), 20))
check(F, "Winkler: below (85 vs [90, 110]) = 20 + 20 x 5 = 120", near(winkler_score(85, 90, 110), 120))
check(F, "Winkler: above (115 vs [90, 110]) = 120", near(winkler_score(115, 90, 110), 120))
check(F, "Winkler: on the boundary counts as covered", near(winkler_score(c(90, 110), 90, 110), c(20, 20)))
check(F, "Winkler: lower > upper is refused",
      inherits(tryCatch(winkler_score(100, 110, 90), error = function(e) e), "error"))
check(F, "nominal level 90% (alpha 0.10)", CONFIG$interval_level == 90)

# Synthetic interval records: inclusive coverage and summaries
toy <- data.frame(series_id = "x", model = "arima_logdiff", origin = "2000-01", target_month = "2000-02",
                  horizon = c(1, 1, 2, 2), actual = c(100, 90, 85, 120), point_forecast = 100,
                  lower_model_90 = 90, upper_model_90 = 110, lower_empirical_90 = 95, upper_empirical_90 = 105,
                  stringsAsFactors = FALSE)
tr <- final_interval_records(toy)
ts <- summarise_intervals(tr)
check(F, "inclusive coverage: actual equal to the lower bound is covered",
      isTRUE(tr$covered[tr$interval_method == "model_based" & tr$actual == 90]))
check(F, "summary counts covered / total and mean width / Winkler",
      ts$covered[ts$interval_method == "model_based"] == 2 && ts$total[1] == 4 &&
        near(ts$mean_winkler[ts$interval_method == "model_based"], mean(c(20, 20, 120, 220))))

# ---- Saved final forecasts -------------------------------------------------
if (has("final_forecasts.csv")) {
  f <- rd("final_forecasts.csv")
  full <- load_series_stage3("2018-12")
  rad <- frozen_radii()
  check(F, "two finalists, 48 forecasts each, 96 in total",
        nrow(f) == 96 && setequal(unique(f$model), FINALISTS) && all(table(f$model) == 48))
  check(F, "16 dated errors per model-horizon", all(table(f$model, f$horizon) == 16))
  check(F, "same 16 origins Jun 2017-Sep 2018 for both finalists",
        all(tapply(f$origin, f$model, function(x) identical(sort(unique(x)), index_to_ym(eligible_origins("final"))))))
  check(F, "required identifying fields present",
        all(c("series_id", "state", "industry", "origin", "target_month", "horizon", "actual", "model",
              "point_forecast", "signed_error", "absolute_error", "squared_error", "lower_model_90",
              "upper_model_90", "lower_empirical_90", "upper_empirical_90", "training_start", "training_end") %in% names(f)))
  check(F, "training starts Apr 1982 and ends at the origin (expanding window, no later data)",
        all(f$training_start == "1982-04") && identical(f$training_end, f$origin))
  check(F, "target = origin + horizon", all(ym_to_index(f$target_month) - ym_to_index(f$origin) == f$horizon))
  check(F, "actuals match the data file", near(f$actual, turnover_at(full, ym_to_index(f$target_month))))
  sn <- f[f$model == "seasonal_naive", ]
  check(F, "seasonal naive repeats the same month last year",
        near(sn$point_forecast, turnover_at(full, ym_to_index(sn$target_month) - 12L)))
  check(F, "signed error = actual - forecast; absolute and squared consistent",
        near(f$signed_error, f$actual - f$point_forecast) && near(f$absolute_error, abs(f$signed_error)) &&
          near(f$squared_error, f$signed_error^2))
  check(F, "model-based lower <= point <= upper", all(f$lower_model_90 <= f$point_forecast & f$point_forecast <= f$upper_model_90))
  ch <- f[f$model == STAGE3$challenger, ]
  check(F, "ARIMA orders never include a seasonal difference (D = 0)",
        all(grepl("^ARIMA\\([0-9],[01],[0-9]\\)\\([0-9],0,[0-9]\\)\\[12\\]", ch$fitted_spec)))
  check(F, "empirical bounds = point +/- the frozen radius (no recalibration)", {
    q <- rad$empirical_radius_q[match(paste(f$model, f$horizon), paste(rad$model, rad$horizon))]
    near(f$empirical_radius_q, q, 1e-12) && near(f$lower_empirical_90, f$point_forecast - q) &&
      near(f$upper_empirical_90, f$point_forecast + q)
  })
  # Recompute one ARIMA origin from scratch and compare (conditional-median reconstruction).
  o <- ym_to_index("2017-12")
  re <- forecast_arima_logdiff(load_series_stage3("2017-12")[, c("month_index", "turnover")], o)
  st <- ch[ch$origin == "2017-12", ]; st <- st[order(st$horizon), ]
  check(F, "ARIMA at Dec 2017 refits to the saved forecasts and bounds (within 1e-4)",
        near(re$point_forecast, st$point_forecast, 1e-4) && near(re$lower_model_90, st$lower_model_90, 1e-4) &&
          identical(re$fitted_spec[1], st$fitted_spec[1]))
  check(F, "ARIMA point = y(t - 12) x exp(zhat): implied z lies inside its own interval",
        all(log(st$point_forecast / st$previous_year_turnover) >= log(st$lower_model_90 / st$previous_year_turnover) &
              log(st$point_forecast / st$previous_year_turnover) <= log(st$upper_model_90 / st$previous_year_turnover)))

  # ---- Accuracy ----
  acc <- rd("final_accuracy.csv"); byh <- rd("final_horizon_accuracy.csv")
  check(F, "pooled MAE and RMSE recomputed from the 48 errors", all(vapply(FINALISTS, function(m) {
    e <- f$signed_error[f$model == m]; a <- acc[acc$model == m, ]
    a$final_forecasts == 48 && near(a$MAE, mean(abs(e))) && near(a$RMSE, sqrt(mean(e^2)))
  }, logical(1))))
  check(F, "horizon MAE and RMSE recomputed (n = 16 each)", all(vapply(seq_len(nrow(byh)), function(i) {
    e <- f$signed_error[f$model == byh$model[i] & f$horizon == byh$horizon[i]]
    byh$n[i] == 16 && near(byh$MAE[i], mean(abs(e))) && near(byh$RMSE[i], sqrt(mean(e^2)))
  }, logical(1))))
  check(F, "pooled RMSE is not the mean of the horizon RMSEs", all(vapply(FINALISTS, function(m) {
    !near(acc$RMSE[acc$model == m], mean(byh$RMSE[byh$model == m]), 1e-9)
  }, logical(1))))
}

if (has("final_interval_records.csv")) {
  ir <- rd("final_interval_records.csv"); is <- rd("final_interval_summary.csv"); ih <- rd("final_interval_by_horizon.csv")
  check(F, "192 interval records (2 finalists x 2 methods x 16 origins x 3 horizons)", nrow(ir) == 192)
  check(F, "four combinations with 48 intervals each", nrow(is) == 4 && all(is$total == 48))
  check(F, "twelve horizon rows with 16 intervals each", nrow(ih) == 12 && all(ih$total == 16))
  check(F, "nominal level 0.90 on every record; lower <= upper", all(ir$nominal_level == 0.9) && all(ir$lower_bound <= ir$upper_bound))
  check(F, "coverage inclusive and width = upper - lower",
        identical(as.logical(ir$covered), ir$actual >= ir$lower_bound & ir$actual <= ir$upper_bound) &&
          near(ir$width, ir$upper_bound - ir$lower_bound))
  check(F, "Winkler scores recomputed", near(ir$winkler_score, winkler_score(ir$actual, ir$lower_bound, ir$upper_bound)))
  check(F, "pooled summaries recomputed (covered, coverage, mean width, mean Winkler)", all(vapply(seq_len(nrow(is)), function(i) {
    d <- ir[ir$model == is$model[i] & ir$interval_method == is$interval_method[i], ]
    is$covered[i] == sum(d$covered) && near(is$coverage[i], mean(d$covered)) &&
      near(is$mean_width[i], mean(d$width)) && near(is$mean_winkler[i], mean(d$winkler_score))
  }, logical(1))))
  check(F, "empirical widths are 2 x frozen radius", {
    e <- ir[ir$interval_method == "empirical", ]; rad <- frozen_radii()
    near(e$width, 2 * rad$empirical_radius_q[match(paste(e$model, e$horizon), paste(rad$model, rad$horizon))])
  })
} else {
  not_verified(F, "saved final forecast and interval checks", "run `Rscript run_stage3.R evaluate` first")
}
