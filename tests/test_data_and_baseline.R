# Data, calendar, Stage 1 continuity and seasonal naive tests.
F <- "test_data_and_baseline.R"

raw <- read_raw_series()
dev <- load_series("2014-06")
cal <- check_calendar(raw)

check(F, "series is NSW clothing retailing", all(raw$State == "New South Wales") && all(raw$Industry == "Clothing retailing"))
check(F, "series ID is A3349399C", all(raw[["Series ID"]] == "A3349399C"))
check(F, "full calendar 1982-04..2018-12, 441 months, no gaps or duplicates (dates only)", all(cal$pass))
check(F, "development data monthly with consecutive indices", all(diff(dev$month_index) == 1L))
check(F, "no missing development turnover", !anyNA(dev$turnover))
check(F, "development turnover positive (log defined)", all(dev$turnover > 0))
check(F, "at least 150 development observations", nrow(dev) >= 150)
check(F, "guard refuses cutoff after Jun 2017",
      inherits(tryCatch(load_series("2017-07"), error = function(e) e), "error"))
check(F, "guard drops rows after the cutoff", max(dev$month_index) == ym_to_index("2014-06"))
check(F, "history guard rejects a history past the origin",
      inherits(tryCatch(assert_history_ends_by(dev, ym_to_index("2013-01")), error = function(e) e), "error"))
check(F, "block lengths 351/36/36/18 sum to 441", {
  m <- vapply(CONFIG$blocks$block, function(b) { r <- block_range(b); r[["end"]] - r[["start"]] + 1L }, numeric(1))
  all(m == c(351, 36, 36, 18)) && sum(m) == 441
})
check(F, "blocks are contiguous", {
  s <- ym_to_index(CONFIG$blocks$start); e <- ym_to_index(CONFIG$blocks$end)
  all(s[-1] == e[-length(e)] + 1L)
})
check(F, "34 selection, 34 calibration, 16 final origins",
      length(eligible_origins("selection")) == 34 && length(eligible_origins("calibration")) == 34 &&
        length(eligible_origins("final")) == 16)
check(F, "selection origins Jun 2011..Mar 2014",
      identical(index_to_ym(range(eligible_origins("selection"))), c("2011-06", "2014-03")))
check(F, "calibration origins Jun 2014..Mar 2017",
      identical(index_to_ym(range(eligible_origins("calibration"))), c("2014-06", "2017-03")))
check(F, "every target of every eligible origin lies inside its block", all(vapply(c("selection", "calibration", "final"), function(b) {
  r <- block_range(b); t <- outer(eligible_origins(b), CONFIG$horizons, "+")
  all(t >= r[["start"]] & t <= r[["end"]])
}, logical(1))))
check(F, "h = 1 decisions: 34 calibration, 16 final (last two months add none)",
      length(eligible_origins("calibration")) == 34 && length(eligible_origins("final")) == 16)

# Stage 1 continuity
nc <- stage1_naive_check(dev)
check(F, "Dec 2009 seasonal naive forecasts 360.8 / 280.3 / 333.3", near(nc$forecast, c(360.8, 280.3, 333.3)))
check(F, "Jan-Mar 2010 actuals 317.2 / 244.7 / 301.4", near(nc$actual, c(317.2, 244.7, 301.4)))
check(F, "Jan 2010 signed error -43.6", near(nc$signed_error[1], -43.6, 1e-9))
check(F, "Jan 2010 absolute error 43.6", near(nc$absolute_error[1], 43.6, 1e-9))
check(F, "Jan 2010 threshold 1.02 x 360.8 = 368.016", near(nc$threshold[1], 368.016, 1e-9))
check(F, "Jan-Mar 2010 all shortfalls", all(nc$shortfall))
check(F, "equality is not a shortfall; strictly below is", !is_shortfall(306, 306) && is_shortfall(305.9, 306) &&
        is_shortfall(290, event_threshold(300)))

ev <- stage1_event_summary(dev)
check(F, "Stage 1 events 17/81, 51/120, 52/132, total 120/333",
      all(ev$events[1:4] == c(17, 51, 52, 120)) && all(ev$eligible[1:4] == c(81, 120, 132, 333)))

pr <- annual_profiles(dev)
check(F, "PCA sample is 28 complete years x 12 months (1983-2010)",
      identical(dim(pr), c(28L, 12L)) && identical(rownames(pr)[c(1, 28)], c("1983", "2010")))
check(F, "normalised profiles have row mean 1", near(rowMeans(pr), 1, 1e-12))
ps <- pca_summary_table(dev)
pv <- setNames(ps$value, ps$quantity)
check(F, "raw-volume PC1 98.1%, |cor| with level 1.00",
      round(100 * pv[["raw_pc1_var_explained"]], 1) == 98.1 && round(pv[["raw_pc1_abs_cor_with_level"]], 2) == 1)
check(F, "shape PC1 34.1%, PC2 21.8%",
      round(100 * pv[["shape_pc1_var_explained"]], 1) == 34.1 && round(100 * pv[["shape_pc2_var_explained"]], 1) == 21.8)
st <- pca_stability(pr)$table
check(F, "stability blocks are 1983-1989 and 2001-2007, 21 years left each",
      identical(st$years_removed, c("1983-1989", "2001-2007")) && all(st$years_left == 21))
check(F, "stability |cos| 0.76/0.77 and 0.99/0.98",
      all(round(st$pc1_abs_cos, 2) == c(0.76, 0.99)) && all(round(st$pc2_abs_cos, 2) == c(0.77, 0.98)))
check(F, "neither component passes 0.90 in both refits", !all(st$pc1_returns) && !all(st$pc2_returns))

# Seasonal naive
o <- ym_to_index("2012-03")
fc <- forecast_seasonal_naive(dev[dev$month_index <= o, ], o)
check(F, "seasonal naive equals turnover 12 months earlier", near(fc$point_forecast, turnover_at(dev, o + 1:3 - 12L)))
check(F, "seasonal naive 90% lower <= point <= upper", all(fc$lower_model_90 <= fc$point_forecast & fc$point_forecast <= fc$upper_model_90))
check(F, "seasonal naive point always below the 1.02 threshold (always flags)",
      all(fc$point_forecast < event_threshold(turnover_at(dev, o + 1:3 - 12L))))
