# Empirical intervals, decision policies and Investigation A tests.
F <- "test_intervals_and_policies.R"

# Empirical order statistic
set.seed(509)
e34 <- stats::rnorm(34, sd = 10)
r <- empirical_radius(e34)
check(F, "n = 34 gives k = 32", r$n == 34 && r$k == 32)
check(F, "radius is the 32nd smallest absolute error", near(r$q, sort(abs(e34))[32]))
check(F, "radius uses absolute errors (sign ignored)", near(empirical_radius(-e34)$q, r$q))
check(F, "radius is not the interpolated quantile", !near(r$q, unname(stats::quantile(abs(e34), 0.9)), 1e-9))
check(F, "fewer than 20 errors is refused",
      inherits(tryCatch(empirical_radius(e34[1:19]), error = function(e) e), "error"))
check(F, "interval level is 90%", CONFIG$interval_level == 90)

# Synthetic replay: 6 decisions, threshold 102 throughout.
toy <- data.frame(
  model = rep(c("seasonal_naive", "arima_logdiff"), each = 6), horizon = 1,
  origin = rep(sprintf("2000-%02d", 1:6), 2), target_month = rep(sprintf("2000-%02d", 2:7), 2),
  origin_index = rep(1:6, 2), target_index = rep(2:7, 2),
  actual = rep(c(101, 103, 102, 90, 110, 101.9), 2),
  previous_year_turnover = 100, threshold = 102,
  point_forecast = c(rep(100, 6), c(103, 101, 102, 95, 104, 105)),
  lower_model_90 = c(rep(90, 6), c(101, 95, 100, 88, 103, 99)),
  stringsAsFactors = FALSE)
dec <- replay_decisions(toy, "arima_logdiff")
costs <- policy_cost_table(dec)
N <- 6; E <- sum(toy$actual[1:6] < 102)
check(F, "strict inequality: actual 102 at threshold 102 is not an event", E == 3)
check(F, "exactly six policy rows", nrow(costs) == 6 && identical(costs$policy, POLICIES$policy))
check(F, "one decision per origin per policy", all(table(dec$policy) == N))
check(F, "always flag: misses 0, false alarms N - E, cost N - E at every r", {
  a <- costs[costs$policy == "Always flag", ]
  a$misses == 0 && a$false_alarms == N - E && a$cost_r_1.25 == N - E && a$cost_r_5.00 == N - E
})
check(F, "never flag: misses E, false alarms 0, cost r x E", {
  n <- costs[costs$policy == "Never flag", ]
  n$misses == E && n$false_alarms == 0 && near(c(n$cost_r_1.25, n$cost_r_2.50, n$cost_r_5.00), c(1.25, 2.5, 5) * E)
})
check(F, "seasonal naive point flags every month (= always flag)",
      all(dec$flag[dec$policy == "Seasonal naive / point"]) &&
        identical(unlist(costs[costs$policy == "Seasonal naive / point", c("misses", "false_alarms")]),
                  unlist(costs[costs$policy == "Always flag", c("misses", "false_alarms")])))
check(F, "challenger point rule: equality (102 vs 102) does not flag",
      !dec$flag[dec$policy == "Challenger / point" & dec$origin == "2000-03"])
check(F, "lower-bound policy uses the lower endpoint",
      identical(dec$flag[dec$policy == "Challenger / lower"], toy$lower_model_90[7:12] < 102))
check(F, "miss/false alarm/TP/TN partition every decision",
      all(dec$miss + dec$false_alarm + dec$true_positive + dec$true_negative == 1))
check(F, "cost = r x misses + false alarms", {
  c2 <- costs[costs$policy == "Challenger / point", ]
  near(c2$cost_r_2.50, 2.5 * c2$misses + c2$false_alarms)
})
check(F, "monetary cost = 150000 x misses + 60000 x false alarms",
      all(costs$cost_aud_at_r == 150000 * costs$misses + 60000 * costs$false_alarms))
check(F, "zero-event rates are undefined (NA), not zero", is.na(safe_rate(0, 0)) && safe_rate(1, 2) == 0.5)
check(F, "tie-break: equal cost and misses -> simpler policy", {
  tb <- costs; tb$cost_r_2.50 <- 1; tb$misses <- 0
  select_policy(tb)$selected_policy == "Always flag"
})
check(F, "tie-break: equal cost -> fewer misses", {
  tb <- costs; tb$cost_r_2.50 <- 1; tb$misses <- c(1, 1, 0, 1, 1, 1)
  select_policy(tb)$selected_policy == "Challenger / point"
})
check(F, "replay uses horizon 1 only",
      all(dec$horizon == 1) && nrow(replay_decisions(rbind(toy, transform(toy, horizon = 2)), "arima_logdiff")) == 36)

# Investigation A settings and procedure
check(F, "exactly three hypotheses, horizons 1-3", nrow(INVESTIGATION_A$hypotheses) == 3 &&
        identical(INVESTIGATION_A$hypotheses$horizon, 1:3))
check(F, "familywise alpha 0.05, Holm, Newey-West lag 2, no prewhitening, adjusted",
      INVESTIGATION_A$familywise_alpha == 0.05 && INVESTIGATION_A$adjustment == "holm" &&
        INVESTIGATION_A$newey_west_lag == 2 && !INVESTIGATION_A$prewhite && INVESTIGATION_A$adjust)
feas <- investigation_feasibility()
check(F, "34 expected calibration errors per hypothesis (>= 30)", all(feas$expected_calibration_errors == 34) && all(feas$feasible))
synth <- data.frame(model = "m", horizon = rep(1:3, each = 34), origin_index = rep(34:1, 3),
                    signed_error = c(stats::rnorm(34, 5, 10), stats::rnorm(34, 0, 10), stats::rnorm(34, -1, 10)))
tab <- investigation_a_table(synth, "m", 4, "synthetic")
check(F, "Holm adjustment matches p.adjust", near(tab$holm_p, stats::p.adjust(tab$raw_p, "holm")))
check(F, "Newey-West SE matches sandwich directly (errors ordered by origin)", {
  d <- synth[synth$horizon == 1, ]; d <- d[order(d$origin_index), ]
  fit <- stats::lm(signed_error ~ 1, data = d)
  near(tab$nw_se[1], sqrt(sandwich::NeweyWest(fit, lag = 2, prewhite = FALSE, adjust = TRUE)[1, 1]))
})
check(F, "t-test uses n - 1 df", {
  near(tab$raw_p[1], 2 * stats::pt(-abs(tab$t_stat[1]), df = 33))
})
check(F, "positive mean error labelled underforecast", tab$direction[tab$mean_signed_error > 0][1] == "underforecast")
if (!file.exists(REGISTRATION_FILE)) {
  not_verified(F, "registration file matches code settings", "investigation_a_registration.md not added yet")
} else {
  check(F, "registration file states the same delta as the code", {
    txt <- paste(readLines(REGISTRATION_FILE, warn = FALSE), collapse = "\n")
    grepl(sprintf("delta = %.1f AUD million", INVESTIGATION_A$practical_delta), txt, fixed = TRUE)
  })
  check(F, "registration file states lag 2 and alpha 0.05", {
    txt <- paste(readLines(REGISTRATION_FILE, warn = FALSE), collapse = "\n")
    grepl("lag = 2", txt, fixed = TRUE) && grepl("0.05", txt, fixed = TRUE)
  })
}

# Dry run of the calibration pipeline on SELECTION records (already open),
# so the code path is exercised without touching calibration outcomes.
sel_file <- "outputs/tables/selection_forecasts.csv"
if (file.exists(sel_file)) {
  s <- utils::read.csv(sel_file, stringsAsFactors = FALSE)
  s <- s[s$model %in% c("seasonal_naive", "arima_logdiff"), ]
  rad <- empirical_radii_table(s)
  s2 <- add_empirical_bounds(s, rad)
  d <- replay_decisions(s2, "arima_logdiff")
  co <- policy_cost_table(d)
  check(F, "dry run on selection: six radii, n = 34, k = 32 each", nrow(rad) == 6 && all(rad$n == 34) && all(rad$k == 32))
  check(F, "dry run on selection: 34 decisions per policy, six rows", all(table(d$policy) == 34) && nrow(co) == 6)
  check(F, "dry run on selection: constant identities", {
    E <- co$E[1]; N <- co$N[1]
    co$cost_r_2.50[co$policy == "Always flag"] == N - E && co$cost_r_2.50[co$policy == "Never flag"] == 2.5 * E
  })
  check(F, "dry run on selection: SN point and SN lower behave like always flag",
        all(d$flag[d$policy %in% c("Seasonal naive / point", "Seasonal naive / lower")]))
} else {
  not_verified(F, "calibration pipeline dry run", "selection outputs missing")
}

# Real calibration outputs (exist only after the registration commit).
cal_file <- "outputs/tables/calibration_policy_costs.csv"
if (!file.exists(cal_file)) {
  not_verified(F, "calibration outputs (34 decisions, six radii, identities)",
               "calibration phase not run yet: it is locked until the registration commit exists")
} else {
  co <- utils::read.csv(cal_file, stringsAsFactors = FALSE)
  rad <- utils::read.csv("outputs/tables/empirical_radii.csv")
  cf <- utils::read.csv("outputs/tables/calibration_forecasts.csv")
  check(F, "calibration: 204 records, 102 per finalist", nrow(cf) == 204 && all(table(cf$model) == 102))
  check(F, "calibration targets inside Jul 2014-Jun 2017", all(cf$target_month >= "2014-07" & cf$target_month <= "2017-06"))
  check(F, "calibration: N = 34 for every policy, six rows", nrow(co) == 6 && all(co$N == 34))
  check(F, "calibration: always flag = N - E, never flag = r x E",
        all(co$cost_r_2.50[co$policy == "Always flag"] == co$N[1] - co$E[1]) &&
          near(co$cost_r_2.50[co$policy == "Never flag"], 2.5 * co$E[1]))
  check(F, "calibration: six radii with n >= 20 and k = ceiling(0.9(n+1))",
        nrow(rad) == 6 && all(rad$n >= 20) && all(rad$k == ceiling(0.9 * (rad$n + 1))))
  check(F, "calibration: radius equals k-th smallest absolute error", all(vapply(seq_len(nrow(rad)), function(i) {
    e <- cf$absolute_error[cf$model == rad$model[i] & cf$horizon == rad$horizon[i]]
    near(sort(e)[rad$k[i]], rad$empirical_radius_q[i])
  }, logical(1))))
  check(F, "calibration: lower <= upper for both interval types",
        all(cf$lower_model_90 <= cf$upper_model_90) && all(cf$lower_empirical_90 <= cf$upper_empirical_90))
}
