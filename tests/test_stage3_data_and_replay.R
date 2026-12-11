# Stage 3: freeze, final data boundaries, decision replay, policy comparison,
# and the supplied-origin forecast command.
F <- "test_stage3_data_and_replay.R"
has <- function(n) file.exists(stage3_table(n))
rd <- function(n) utils::read.csv(stage3_table(n), stringsAsFactors = FALSE)

# ---- Freeze and frozen settings -------------------------------------------
if (git_available()) {
  fz <- verify_freeze()
  check(F, "freeze tag exists and points to 1f6d517", all(fz$pass[1:2]))
  check(F, "registration commit 4507b39 exists and precedes the freeze", all(fz$pass[4:6]))
  check(F, "calibration outputs first committed after the registration", fz$pass[7])
  check(F, "registration file unchanged after registration", fz$pass[8])
  check(F, "Stage 3 work descends from the freeze commit", fz$pass[9])
  check(F, "frozen protocol, registration, Stage 1 PDF, data, Stage 2 code and frozen outputs unchanged",
        all(fz$pass[grepl("^unchanged since freeze", fz$check)]))
} else {
  not_verified(F, "freeze checks", "not inside a git clone")
}
check(F, "frozen model, policy, radius and investigation settings", all(verify_frozen_settings()$pass))

# ---- Final data access -------------------------------------------------------
dc <- final_data_checks()
check(F, "final calendar checks (series, 18 months, 16 origins Jun 2017-Sep 2018, 3 targets inside block)", all(dc$pass))
s <- load_series_stage3("2017-06")
check(F, "Stage 3 loader drops every month after the cutoff", max(s$month_index) == ym_to_index("2017-06"))
check(F, "Stage 3 loader returns consecutive months from Apr 1982", s$month[1] == "1982-04" && all(diff(s$month_index) == 1L))
check(F, "Stage 3 loader refuses a cutoff after Dec 2018",
      inherits(tryCatch(load_series_stage3("2019-01"), error = function(e) e), "error"))
check(F, "Stage 2 guard still refuses final-block cutoffs",
      inherits(tryCatch(load_series("2017-07"), error = function(e) e), "error"))
check(F, "final targets: 16 decisions Jul 2017-Oct 2018 at h = 1",
      identical(index_to_ym(eligible_origins("final") + 1L), index_to_ym(seq(ym_to_index("2017-07"), ym_to_index("2018-10")))))

# ---- Policy comparison on a synthetic cost table ---------------------------
toy_costs <- data.frame(policy = POLICIES$policy, N = 10, E = 4,
                        misses = c(0, 0, 2, 0, 0, 4), false_alarms = c(6, 6, 1, 6, 6, 0))
for (r in c(1.25, 2.5, 5)) toy_costs[[sprintf("cost_r_%.2f", r)]] <- r * toy_costs$misses + toy_costs$false_alarms
cmp <- frozen_policy_comparison(toy_costs)
check(F, "saving = baseline cost - frozen cost; AUD = units x 60,000",
      near(cmp$saving_cost_units, c(6 - 3.5, 6 - 6, 6 - 11)) && near(cmp$saving_aud, cmp$saving_cost_units * 60000))
check(F, "negative saving reported when the frozen policy costs more", cmp$saving_cost_units[3] < 0 && cmp$saving_percent[3] < 0)
zero <- toy_costs; zero$misses[5] <- 0; zero$false_alarms[5] <- 0; zero[5, c("cost_r_1.25", "cost_r_2.50", "cost_r_5.00")] <- 0
check(F, "percentage saving undefined when baseline cost is 0", all(is.na(frozen_policy_comparison(zero)$saving_percent)))
rk <- policy_rankings(toy_costs)
check(F, "rankings: six policies at each of three ratios", nrow(rk) == 18 && all(table(rk$cost_ratio) == 6))
check(F, "rankings: ties on cost resolved simpler-first (always flag before seasonal naive)",
      with(rk[rk$cost_ratio == 5, ], which(policy == "Always flag") < which(policy == "Seasonal naive / point")))

# ---- Saved final replay ------------------------------------------------------
if (has("final_decisions.csv") && has("final_forecasts.csv")) {
  d <- rd("final_decisions.csv"); fcs <- rd("final_forecasts.csv"); co <- rd("final_policy_costs.csv")
  full <- load_series_stage3("2018-12")
  check(F, "96 decision rows: 6 policies x 16 decisions", nrow(d) == 96 && all(table(d$policy) == 16))
  check(F, "decisions use horizon 1 only", all(d$horizon == 1))
  check(F, "decision targets Jul 2017-Oct 2018", identical(sort(unique(d$target_month)),
                                                         index_to_ym(seq(ym_to_index("2017-07"), ym_to_index("2018-10")))))
  check(F, "previous-year turnover is the target month minus 12 from the data",
        near(d$previous_year_turnover, turnover_at(full, ym_to_index(d$target_month) - 12L)))
  check(F, "threshold = 1.02 x previous-year turnover", near(d$threshold, 1.02 * d$previous_year_turnover))
  check(F, "actual event = actual < threshold (strict)", identical(as.logical(d$actual_event), d$actual < d$threshold))
  ch <- fcs[fcs$model == STAGE3$challenger & fcs$horizon == 1, ]
  dp <- d[d$policy == "Challenger / point", ]
  check(F, "frozen policy flag = ARIMA h = 1 point < threshold",
        identical(as.logical(dp$flag), ch$point_forecast[match(dp$origin, ch$origin)] < dp$threshold))
  dl <- d[d$policy == "Challenger / lower", ]
  check(F, "challenger lower policy uses the model-based lower endpoint",
        identical(as.logical(dl$flag), ch$lower_model_90[match(dl$origin, ch$origin)] < dl$threshold))
  check(F, "seasonal naive point flags every month (= always flag)",
        all(as.logical(d$flag[d$policy == "Seasonal naive / point"])))
  check(F, "miss / false alarm / TP / TN partition each decision",
        all(d$miss + d$false_alarm + d$true_positive + d$true_negative == 1))
  check(F, "cost columns = r x miss + false alarm at r = 1.25, 2.5, 5",
        near(d$cost_r_half, 1.25 * d$miss + d$false_alarm) && near(d$cost_r, 2.5 * d$miss + d$false_alarm) &&
          near(d$cost_2r, 5 * d$miss + d$false_alarm))
  N <- co$N[1]; E <- co$E[1]
  a <- co[co$policy == "Always flag", ]; n <- co[co$policy == "Never flag", ]
  check(F, "N = 16 and E counted from the 16 final outcomes", N == 16 && E == sum(as.logical(d$actual_event[d$policy == "Always flag"])))
  check(F, "always flag: misses 0, false alarms N - E, cost N - E",
        a$misses == 0 && a$false_alarms == N - E && all(c(a$cost_r_1.25, a$cost_r_2.50, a$cost_r_5.00) == N - E))
  check(F, "never flag: misses E, false alarms 0, cost r x E",
        n$misses == E && n$false_alarms == 0 && near(c(n$cost_r_1.25, n$cost_r_2.50, n$cost_r_5.00), c(1.25, 2.5, 5) * E))
  check(F, "undefined rates stay NA (not zero)",
        (E > 0 || all(is.na(co$miss_rate))) && (N - E > 0 || all(is.na(co$false_alarm_rate))))
  fp <- rd("frozen_policy_comparison.csv")
  check(F, "frozen-vs-baseline table matches the cost table",
        near(fp$frozen_cost, unlist(co[co$policy == STAGE3$frozen_policy, c("cost_r_1.25", "cost_r_2.50", "cost_r_5.00")])) &&
          near(fp$baseline_cost, unlist(a[, c("cost_r_1.25", "cost_r_2.50", "cost_r_5.00")])))
} else {
  not_verified(F, "saved final replay checks", "run `Rscript run_stage3.R evaluate` first")
}

# ---- Supplied-origin command -----------------------------------------------
check(F, "issue_forecast rejects a malformed origin",
      inherits(tryCatch(validate_origin("2017-6"), error = function(e) e), "error"))
check(F, "issue_forecast rejects an origin after Dec 2018",
      inherits(tryCatch(validate_origin("2019-01"), error = function(e) e), "error"))
check(F, "issue_forecast rejects an origin before Jun 2011",
      inherits(tryCatch(validate_origin("2005-01"), error = function(e) e), "error"))

# Information isolation: change every month after the origin and re-issue.
tmp <- tempfile(fileext = ".csv")
raw <- utils::read.csv(project_path(DATA_FILE_DEFAULT), check.names = FALSE, stringsAsFactors = FALSE)
after <- ym_to_index(raw$Month) > ym_to_index("2017-06")
raw$Turnover[after] <- raw$Turnover[after] * 3
utils::write.csv(raw, tmp, row.names = FALSE)
i1 <- issue_forecast("2017-06")
i2 <- issue_forecast("2017-06", path = tmp)
unlink(tmp)
check(F, "issued forecasts and action unchanged when later months are altered",
      identical(i1$forecasts, i2$forecasts) && identical(i1$action, i2$action))
check(F, "issue_forecast gives three dated forecasts per finalist with the frozen thresholds",
      nrow(i1$forecasts) == 6 && identical(i1$forecasts$target_month[1:3], c("2017-07", "2017-08", "2017-09")) &&
        near(i1$forecasts$threshold, 1.02 * i1$forecasts$previous_year_turnover))
if (has("final_forecasts.csv")) {
  fcs <- rd("final_forecasts.csv")
  sv <- fcs[fcs$model == STAGE3$challenger & fcs$origin == "2017-06", ]
  iv <- i1$forecasts[i1$forecasts$model == STAGE3$challenger, ]
  check(F, "issue_forecast at 2017-06 matches the saved final forecasts (within 1e-4)",
        near(iv$point_forecast, sv$point_forecast[order(sv$horizon)], 1e-4))
  check(F, "issued action at 2017-06 matches the saved frozen-policy flag",
        identical(i1$flag, sv$point_forecast[sv$horizon == 1] < sv$threshold[sv$horizon == 1]))
}
