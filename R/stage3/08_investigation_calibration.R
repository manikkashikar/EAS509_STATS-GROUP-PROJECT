# Investigation A, registered tests (commit 4507b39).
# Uses the challenger's 34 dated calibration errors per horizon from the
# frozen calibration run (outputs/tables/calibration_forecasts.csv) and the
# Stage 2 function investigation_a_table(): lm(error ~ 1) on errors ordered
# by origin, Newey-West lag 2, no prewhitening, finite-sample adjustment,
# t with n - 1 df, Holm over the three raw p-values, delta = 4.0.
# The three horizons are tested separately; the 102 errors are never pooled.

calibration_challenger_errors <- function() {
  cal <- utils::read.csv(project_path("outputs", "tables", "calibration_forecasts.csv"), stringsAsFactors = FALSE)
  cal <- cal[cal$model == STAGE3$challenger & cal$block == "calibration", ]
  cal[order(cal$horizon, cal$origin_index), ]
}

investigation_a_calibration <- function(cal = calibration_challenger_errors()) {
  n_by_h <- vapply(CONFIG$horizons, function(h) sum(cal$horizon == h & is.finite(cal$signed_error)), integer(1))
  if (any(n_by_h < INVESTIGATION_A$min_errors_per_hypothesis)) {
    # Registration rule: a hypothesis with fewer than 30 valid errors is
    # reported as infeasible, not tested.
    stop("Fewer than 30 calibration errors at horizon(s) ", paste(which(n_by_h < 30), collapse = ", "),
         "; report as infeasible per the registration.")
  }
  tab <- investigation_a_table(cal, STAGE3$challenger, INVESTIGATION_A$practical_delta, "calibration")
  tab$df <- tab$n - 1L
  tab$hypothesis <- INVESTIGATION_A$hypotheses$id[match(tab$horizon, INVESTIGATION_A$hypotheses$horizon)]
  tab$first_origin <- vapply(tab$horizon, function(h) min(cal$origin[cal$horizon == h]), "")
  tab$last_origin <- vapply(tab$horizon, function(h) max(cal$origin[cal$horizon == h]), "")
  tab$ci_note <- "individual 95% interval (not familywise-adjusted)"
  tab[, c("block", "hypothesis", "model", "horizon", "n", "df", "first_origin", "last_origin",
          "mean_signed_error", "direction", "nw_se", "t_stat", "raw_p", "holm_p", "ci95_low", "ci95_high",
          "statistically_established", "practically_important", "conclusion", "delta", "ci_note")]
}
