#!/usr/bin/env Rscript
# Stage 3 runner. Run from the repository root:
#
#   Rscript run_stage3.R preflight        # freeze, settings, calendar and radii checks (no final turnover read)
#   Rscript run_stage3.R envcheck         # optional, ~15 min: recompute the frozen calibration forecasts and
#                                         #   compare with the committed ones (checks this R/package setup)
#   Rscript run_stage3.R evaluate         # the one-time final evaluation (refuses to overwrite saved results)
#   Rscript run_stage3.R evaluate --reproduce   # re-run the same frozen evaluation into
#                                         #   outputs/stage3/reproduction/ and compare with the saved results
#   Rscript run_stage3.R investigation    # registered calibration tests + final descriptive check
#   Rscript run_stage3.R figures          # redraw Stage 3 figures from the saved tables (no refitting)
#   Rscript run_stage3.R verify           # Stage 2 and Stage 3 tests
#   quarto render MSA_Memo.qmd --to pdf   # memo + appendix from the saved outputs
#
# Nothing here changes a frozen setting: models, update rule, radii, policy,
# threshold, costs and Investigation A settings all come from the Stage 2 code
# and the outputs committed at the `freeze` tag.

PROJECT_ROOT <- "."
suppressPackageStartupMessages({
  library(forecast)
  library(sandwich)
  library(lmtest)
})
for (f in sort(list.files("R", pattern = "\\.R$", full.names = TRUE))) source(f)
for (f in sort(list.files("R/stage3", pattern = "\\.R$", full.names = TRUE))) source(f)
source("tests/helpers.R")

args <- commandArgs(trailingOnly = TRUE)
phase <- if (length(args)) args[1] else ""
reproduce <- "--reproduce" %in% args

dir.create(project_path("outputs", "stage3", "tables"), recursive = TRUE, showWarnings = FALSE)
dir.create(project_path("outputs", "stage3", "figures"), recursive = TRUE, showWarnings = FALSE)
write_s3 <- function(x, name, dir = c("outputs", "stage3", "tables")) {
  utils::write.csv(x, do.call(project_path, as.list(c(dir, name))), row.names = FALSE)
}

package_versions <- function() {
  p <- c("forecast", "sandwich", "lmtest", "urca", "fracdiff")
  paste(sprintf("%s %s", p, vapply(p, function(x) as.character(utils::packageVersion(x)), "")), collapse = "; ")
}

preflight_checks <- function() {
  fz <- verify_freeze(); fz$group <- "freeze"
  st <- verify_frozen_settings(); st$group <- "frozen settings"
  dc <- final_data_checks(); dc$group <- "final calendar (dates only)"
  rbind(fz, st, dc)[, c("group", "check", "value", "pass")]
}

phase_preflight <- function() {
  chk <- preflight_checks()
  write_s3(chk, "preflight_checks.csv")
  print(chk[, c("group", "check", "pass")], right = FALSE)
  message(sprintf("Preflight: %d of %d checks passed.", sum(chk$pass), nrow(chk)))
  message("R ", getRversion(), "; ", package_versions())
  if (!all(chk$pass)) quit(status = 1)
}

phase_envcheck <- function() {
  # Development data only (cutoff Jun 2017, through the Stage 2 guard).
  dev <- load_series(CONFIG$stage2_data_cutoff)
  fc <- generate_forecasts(dev, "calibration", models = MODELS[FINALISTS])
  sc <- score_forecasts(fc, dev)
  old <- utils::read.csv(project_path("outputs", "tables", "calibration_forecasts.csv"), stringsAsFactors = FALSE)
  m <- merge(sc, old, by = c("model", "origin", "horizon"), suffixes = c("_now", "_frozen"))
  rad <- empirical_radii_table(sc)
  fr <- frozen_radii()
  out <- data.frame(
    check = c("calibration records matched", "fitted ARIMA orders identical",
              "max |point forecast difference| (AUD M)", "max |model-based bound difference| (AUD M)",
              "max |empirical radius difference| (AUD M)", "R version", "packages"),
    value = c(sprintf("%d of %d", nrow(m), nrow(old)),
              as.character(all(m$fitted_spec_now == m$fitted_spec_frozen)),
              format(max(abs(m$point_forecast_now - m$point_forecast_frozen)), digits = 3),
              format(max(abs(c(m$lower_model_90_now - m$lower_model_90_frozen,
                               m$upper_model_90_now - m$upper_model_90_frozen))), digits = 3),
              format(max(abs(rad$empirical_radius_q - fr$empirical_radius_q)), digits = 3),
              as.character(getRversion()), package_versions()),
    pass = c(nrow(m) == nrow(old), all(m$fitted_spec_now == m$fitted_spec_frozen),
             max(abs(m$point_forecast_now - m$point_forecast_frozen)) < 1e-3,
             max(abs(c(m$lower_model_90_now - m$lower_model_90_frozen,
                       m$upper_model_90_now - m$upper_model_90_frozen))) < 1e-3,
             max(abs(rad$empirical_radius_q - fr$empirical_radius_q)) < 1e-3, TRUE, TRUE),
    stringsAsFactors = FALSE)
  write_s3(out, "environment_check.csv")
  print(out, right = FALSE)
}

evaluation_outputs <- function(scored, decisions, costs) {
  records <- final_interval_records(scored)
  list(
    final_forecasts = scored,
    final_accuracy = final_accuracy_pooled(scored),
    final_horizon_accuracy = final_accuracy_by_horizon(scored),
    final_interval_records = records,
    final_interval_summary = summarise_intervals(records),
    final_interval_by_horizon = summarise_intervals(records, by_horizon = TRUE),
    final_decisions = decisions,
    final_policy_costs = costs,
    frozen_policy_comparison = frozen_policy_comparison(costs),
    final_policy_rankings = policy_rankings(costs),
    policy_costs_calibration_vs_final = calibration_vs_final_costs(costs),
    final_arima_orders = final_arima_orders(scored),
    final_error_acf = final_error_acf(scored)
  )
}

phase_evaluate <- function() {
  chk <- preflight_checks()
  if (!all(chk$pass)) {
    print(chk[!chk$pass, ])
    stop("Preflight failed; the final block stays closed.")
  }
  target_dir <- if (reproduce) c("outputs", "stage3", "reproduction") else c("outputs", "stage3", "tables")
  if (!reproduce && file.exists(stage3_table("final_forecasts.csv"))) {
    stop("The final evaluation has already been run and saved (outputs/stage3/tables/final_forecasts.csv). ",
         "It is scored once. Use `Rscript run_stage3.R evaluate --reproduce` to re-run it for verification.")
  }
  dir.create(do.call(project_path, as.list(target_dir)), recursive = TRUE, showWarnings = FALSE)
  started <- Sys.time()

  # 1. Forecasts at each origin from data cut at that origin; 2. outcomes attached afterwards.
  fc <- generate_final_forecasts()
  scored <- score_final_forecasts(fc)
  decisions <- final_replay(scored)
  costs <- final_policy_costs(decisions)
  out <- evaluation_outputs(scored, decisions, costs)
  for (nm in names(out)) write_s3(out[[nm]], paste0(nm, ".csv"), target_dir)

  if (reproduce) {
    saved <- utils::read.csv(stage3_table("final_forecasts.csv"), stringsAsFactors = FALSE)
    m <- merge(scored, saved, by = c("model", "origin", "horizon"), suffixes = c("_now", "_saved"))
    sd <- utils::read.csv(stage3_table("final_decisions.csv"), stringsAsFactors = FALSE)
    cmp <- data.frame(
      check = c("records matched", "fitted ARIMA orders identical", "max |point difference|",
                "max |bound difference|", "decision flags identical", "policy costs identical"),
      value = c(sprintf("%d of %d", nrow(m), nrow(saved)),
                as.character(all(m$fitted_spec_now == m$fitted_spec_saved)),
                format(max(abs(m$point_forecast_now - m$point_forecast_saved)), digits = 3),
                format(max(abs(c(m$lower_model_90_now - m$lower_model_90_saved,
                                 m$upper_model_90_now - m$upper_model_90_saved))), digits = 3),
                as.character(identical(decisions$flag, as.logical(sd$flag))),
                as.character(isTRUE(all.equal(costs$cost_r_2.50,
                                              utils::read.csv(stage3_table("final_policy_costs.csv"))$cost_r_2.50)))),
      stringsAsFactors = FALSE)
    cmp$pass <- c(nrow(m) == nrow(saved), all(m$fitted_spec_now == m$fitted_spec_saved),
                  max(abs(m$point_forecast_now - m$point_forecast_saved)) < 1e-3,
                  max(abs(c(m$lower_model_90_now - m$lower_model_90_saved,
                            m$upper_model_90_now - m$upper_model_90_saved))) < 1e-3,
                  identical(decisions$flag, as.logical(sd$flag)),
                  isTRUE(all.equal(costs$cost_r_2.50, utils::read.csv(stage3_table("final_policy_costs.csv"))$cost_r_2.50)))
    write_s3(cmp, "reproduction_check.csv", target_dir)
    print(cmp, right = FALSE)
    message("Reproduction written to outputs/stage3/reproduction/ (saved results untouched).")
    return(invisible())
  }

  plot_final_forecasts(scored, stage3_figure("final_forecasts.png"))
  plot_final_accuracy(out$final_horizon_accuracy, stage3_figure("final_accuracy.png"))
  plot_final_intervals(scored, stage3_figure("final_intervals.png"))
  plot_final_policy_costs(costs, stage3_figure("final_policy_costs.png"))
  write_s3(chk, "preflight_checks.csv")
  write_manifest(started, Sys.time())
  writeLines(capture.output(sessionInfo()), project_path("outputs", "stage3", "sessionInfo.txt"))
  print(out$final_accuracy); print(out$final_interval_summary[, c("label", "method_label", "covered", "total",
                                                                  "mean_width", "mean_winkler")])
  print(costs[, c("policy", "N", "E", "misses", "false_alarms", "cost_r_1.25", "cost_r_2.50", "cost_r_5.00")])
}

write_manifest <- function(started, finished) {
  head <- if (git_available()) git_out(c("rev-parse", "HEAD"))$out else "unknown"
  dirty <- if (git_available()) git_out(c("status", "--porcelain"))$out else character(0)
  src <- c(sort(list.files("R/stage3", full.names = TRUE)), "run_stage3.R")
  lines <- c(
    "Project: EAS 509 Project 2, Stage 3 (Evaluate and Report)",
    "Team: MSA (Manik Kashikar, Sankeerth Reddy Eadara, Anvesh Sadam)",
    "Series: NSW Clothing retailing, A3349399C, monthly turnover, AUD millions",
    sprintf("Evaluation started: %s", format(started, "%Y-%m-%d %H:%M:%S %Z")),
    sprintf("Evaluation finished: %s", format(finished, "%Y-%m-%d %H:%M:%S %Z")),
    sprintf("Freeze tag: %s -> commit %s", STAGE3$freeze_tag, STAGE3$freeze_commit),
    sprintf("Investigation A registration commit: %s", STAGE3$registration_commit),
    sprintf("Working tree HEAD at run time: %s%s", head,
            if (length(dirty)) sprintf(" (plus %d uncommitted Stage 3 paths; md5 of the Stage 3 source below)", length(dirty)) else ""),
    "Protocol version: 1.0 (protocol.md at the freeze commit, unchanged)",
    "Final block: Jul 2017 - Dec 2018 (18 months); eligible origins Jun 2017 - Sep 2018 (16); horizons 1-3",
    "Finalists: seasonal naive; ARIMA on seasonal log growth (arima_logdiff)",
    "Selected frozen policy: Challenger / point (flag if ARIMA h = 1 point < 1.02 x same month last year)",
    "Empirical radius source: outputs/tables/empirical_radii.csv as committed at the freeze (full precision)",
    sprintf("R version: %s", R.version.string),
    sprintf("Packages: %s", package_versions()),
    sprintf("Input data md5: %s (data/nsw_clothing_retail.csv)", unname(tools::md5sum(project_path(DATA_FILE_DEFAULT)))),
    "Execution command: Rscript run_stage3.R evaluate",
    "Evaluation status: completed (first and only scored evaluation; later runs use --reproduce)",
    "Post-freeze corrections to frozen code or settings: none",
    "Stage 3 source md5:",
    sprintf("  %s  %s", unname(tools::md5sum(src)), src),
    "Output files:",
    sprintf("  %s", c(file.path("outputs/stage3/tables", sort(list.files(project_path("outputs", "stage3", "tables")))),
                      file.path("outputs/stage3/figures", sort(list.files(project_path("outputs", "stage3", "figures"))))))
  )
  writeLines(lines, project_path("outputs", "stage3", "evaluation_manifest.txt"))
}

phase_investigation <- function() {
  if (!file.exists(stage3_table("final_forecasts.csv"))) stop("Run `Rscript run_stage3.R evaluate` first.")
  scored <- utils::read.csv(stage3_table("final_forecasts.csv"), stringsAsFactors = FALSE)
  cal_tab <- investigation_a_calibration()
  fin_tab <- investigation_a_final(scored)
  cmp <- investigation_a_comparison(cal_tab, fin_tab)
  write_s3(cal_tab, "investigation_a_calibration.csv")
  write_s3(fin_tab, "investigation_a_final.csv")
  write_s3(cmp, "investigation_a_comparison.csv")
  plot_investigation_a_stage3(cal_tab, fin_tab, stage3_figure("investigation_a_bias.png"))
  print(cal_tab[, c("horizon", "n", "mean_signed_error", "nw_se", "t_stat", "raw_p", "holm_p",
                    "ci95_low", "ci95_high", "conclusion")])
  print(fin_tab[, c("horizon", "n", "mean_signed_error", "direction", "abs_mean_at_least_delta")])
}

# Redraw the Stage 3 figures from the saved tables (no model is refitted and
# no outcome is re-scored).
phase_figures <- function() {
  scored <- utils::read.csv(stage3_table("final_forecasts.csv"), stringsAsFactors = FALSE)
  plot_final_forecasts(scored, stage3_figure("final_forecasts.png"))
  plot_final_accuracy(utils::read.csv(stage3_table("final_horizon_accuracy.csv"), stringsAsFactors = FALSE),
                      stage3_figure("final_accuracy.png"))
  plot_final_intervals(scored, stage3_figure("final_intervals.png"))
  plot_final_policy_costs(utils::read.csv(stage3_table("final_policy_costs.csv"), stringsAsFactors = FALSE,
                                          check.names = FALSE), stage3_figure("final_policy_costs.png"))
  if (file.exists(stage3_table("investigation_a_calibration.csv"))) {
    plot_investigation_a_stage3(utils::read.csv(stage3_table("investigation_a_calibration.csv")),
                                utils::read.csv(stage3_table("investigation_a_final.csv")),
                                stage3_figure("investigation_a_bias.png"))
  }
  message("Figures redrawn from saved tables in outputs/stage3/figures/.")
}

phase_verify <- function() {
  results <- run_all_tests()
  .test_results$rows <- list()
  for (f in c("tests/test_stage3_data_and_replay.R", "tests/test_stage3_forecasts_and_intervals.R",
              "tests/test_stage3_investigation.R")) {
    source(f, local = new.env(parent = globalenv()))
  }
  s3 <- do.call(rbind, .test_results$rows)
  results$suite <- "stage2"; s3$suite <- "stage3"
  all_res <- rbind(results, s3)
  write_s3(all_res[, c("suite", "file", "test", "status", "detail")], "verification_results.csv")
  print(table(all_res$suite, all_res$status))
  if (any(all_res$status == "failed")) {
    print(all_res[all_res$status == "failed", c("suite", "file", "test", "detail")])
    quit(status = 1)
  }
}

switch(phase,
       preflight     = phase_preflight(),
       envcheck      = phase_envcheck(),
       evaluate      = phase_evaluate(),
       investigation = phase_investigation(),
       figures       = phase_figures(),
       verify        = phase_verify(),
       stop("Usage: Rscript run_stage3.R preflight|envcheck|evaluate [--reproduce]|investigation|figures|verify"))
