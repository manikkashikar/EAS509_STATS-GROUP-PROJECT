#!/usr/bin/env Rscript
# Stage 2 initiation. Run from the repository root:
#
#   Rscript run_stage2.R selection      # Phase 1: model comparison (data to Jun 2014)
#   Rscript run_stage2.R registration   # Phase 2: Investigation A feasibility + registration check
#   Rscript run_stage2.R calibration    # Phase 3: intervals and six-policy replay (data to Jun 2017)
#   Rscript run_stage2.R verify         # Phase 4: all tests
#   Rscript run_stage2.R protocol       # Phase 5: print the numbers protocol.md must contain
#
# There is deliberately no "final" phase: Jul 2017 - Dec 2018 is reserved for
# Stage 3 and load_series() refuses any cutoff after Jun 2017.

PROJECT_ROOT <- "."
suppressPackageStartupMessages({
  library(forecast)
  library(sandwich)
  library(lmtest)
})
for (f in sort(list.files("R", pattern = "\\.R$", full.names = TRUE))) source(f)
source("tests/helpers.R")

tables  <- function(name) project_path("outputs", "tables", name)
figures <- function(name) project_path("outputs", "figures", name)
write_tab <- function(x, name) utils::write.csv(x, tables(name), row.names = FALSE)

phase_selection <- function() {
  dir.create(project_path("outputs", "tables"), recursive = TRUE, showWarnings = FALSE)
  dir.create(project_path("outputs", "figures"), recursive = TRUE, showWarnings = FALSE)

  # Selection-phase data stops at the end of the selection block.
  sel_end <- CONFIG$blocks$end[CONFIG$blocks$block == "selection"]
  raw <- read_raw_series()
  dev <- load_series(sel_end)
  checks <- data_checks_table(raw, dev); rm(raw)
  write_tab(checks, "data_checks.csv")
  if (!all(checks$pass)) stop("Data checks failed; see outputs/tables/data_checks.csv")

  # Stage 1 continuity (training data only).
  write_tab(stage1_event_summary(dev), "stage1_event_summary.csv")
  write_tab(stage1_naive_check(dev), "stage1_naive_check.csv")
  write_tab(pca_summary_table(dev), "stage1_pca_summary.csv")
  write_tab(pca_stability(annual_profiles(dev))$table, "stage1_pca_stability.csv")
  plot_annual_profiles(dev, figures("annual_profiles.png"))
  plot_pca_stability(dev, figures("pca_stability.png"))

  # Rolling-origin selection forecasts for all three candidates.
  fc <- generate_forecasts(dev, "selection")
  scored <- score_forecasts(fc, dev)
  write_tab(scored, "selection_forecasts.csv")

  by_h <- metrics_by_horizon(scored)
  write_tab(by_h, "selection_metrics_long.csv")
  write_tab(metrics_wide(by_h), "selection_metrics.csv")
  write_tab(metrics_pooled(scored), "selection_metrics_pooled.csv")
  plot_model_comparison(by_h, figures("model_comparison.png"))

  spec <- aggregate(origin ~ model + fitted_spec, data = unique(scored[, c("model", "origin", "fitted_spec")]),
                    FUN = length)
  names(spec)[3] <- "n_origins"
  write_tab(spec, "model_specifications.csv")

  challenger <- select_challenger(by_h)
  write_tab(data.frame(rule = "lowest selection MAE at h = 1 among non-benchmark models",
                       challenger = challenger, label = MODEL_LABELS[[challenger]],
                       finalist_1 = "seasonal_naive", finalist_2 = challenger),
            "selected_challenger.csv")

  # Diagnostics on selection evidence only.
  acf_tab <- do.call(rbind, lapply(setdiff(names(MODELS), "seasonal_naive"),
                                   function(m) forecast_error_acf(scored, m)))
  write_tab(acf_tab, "selection_error_acf.csv")
  plot_forecast_error_acf(acf_tab[acf_tab$model == challenger, ], MODEL_LABELS[[challenger]],
                          figures("forecast_error_acf.png"))
  last_origin <- max(eligible_origins("selection"))
  write_tab(insample_ljung_box(dev, challenger, last_origin), "challenger_ljung_box.csv")

  write_tab(dated_decision_trace(scored, challenger), "dated_decision.csv")
  write_tab(selection_bias_evidence(scored, challenger, dev), "selection_bias_evidence.csv")

  # Selection-only illustration of the Investigation A procedure (allowed
  # before registration; not the registered test).
  illus <- investigation_a_table(scored, challenger, INVESTIGATION_A$practical_delta,
                                 "selection (illustration only)")
  write_tab(illus, "investigation_a_selection_illustration.csv")
  plot_investigation_a(illus, figures("investigation_a_selection_illustration.png"),
                       sprintf("Selection-only illustration: %s bias by horizon, Jul 2011-Jun 2014",
                               MODEL_LABELS[[challenger]]))

  message("Selection complete. Challenger: ", challenger)
  print(metrics_wide(by_h), digits = 4)
}

phase_registration <- function() {
  ch <- utils::read.csv(tables("selected_challenger.csv"))$challenger
  feas <- investigation_feasibility()
  write_tab(feas, "investigation_feasibility.csv")
  print(feas)
  reg <- check_registration_committed()
  message("Challenger: ", ch)
  message("Registration file committed: ", reg$committed, " (", reg$detail, ")")
  if (!reg$committed) {
    message("Next step: review investigation_a_registration.md as a team, then commit it ",
            "before running the calibration phase.")
  }
}

phase_calibration <- function() {
  reg <- check_registration_committed()
  if (!reg$committed) {
    stop("Calibration is locked: investigation_a_registration.md is not in a commit yet (",
         reg$detail, "). Commit the approved registration first.")
  }
  ch <- utils::read.csv(tables("selected_challenger.csv"))$challenger
  dev <- load_series(CONFIG$stage2_data_cutoff)
  out <- run_calibration(dev, ch)
  write_tab(out$forecasts, "calibration_forecasts.csv")
  write_tab(out$radii, "empirical_radii.csv")
  write_tab(out$intervals, "interval_summary.csv")
  write_tab(out$decisions, "calibration_decisions.csv")
  write_tab(out$costs, "calibration_policy_costs.csv")
  write_tab(out$selected_policy, "selected_policy.csv")
  write_tab(out$feasibility, "investigation_feasibility_realised.csv")
  plot_prediction_intervals(out$forecasts, out$radii, ch, figures("prediction_intervals.png"))
  plot_policy_costs(out$costs, figures("policy_cost_comparison.png"))
  message("Calibration complete. Registration commit: ", reg$detail)
  print(out$radii); print(out$costs); print(out$selected_policy)
}

phase_verify <- function() {
  results <- run_all_tests()
  write_tab(results, "test_results.csv")
  print(table(results$status))
  if (any(results$status == "failed")) {
    print(results[results$status == "failed", ])
    quit(status = 1)
  }
}

phase_protocol <- function() {
  print_protocol_numbers()
}

args <- commandArgs(trailingOnly = TRUE)
phase <- if (length(args)) args[1] else ""
switch(phase,
       selection    = phase_selection(),
       registration = phase_registration(),
       calibration  = phase_calibration(),
       verify       = phase_verify(),
       protocol     = phase_protocol(),
       stop("Usage: Rscript run_stage2.R selection|registration|calibration|verify|protocol"))
if (phase %in% c("selection", "calibration")) {
  writeLines(capture.output(sessionInfo()), project_path("outputs", "sessionInfo.txt"))
}
