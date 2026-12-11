# Stage 3: Investigation A (registered calibration tests and the final
# descriptive check).
F <- "test_stage3_investigation.R"
has <- function(n) file.exists(stage3_table(n))
rd <- function(n) utils::read.csv(stage3_table(n), stringsAsFactors = FALSE)

# ---- Newey-West by hand on synthetic data ----------------------------------
# Intercept-only HAC variance with Bartlett weights w_j = 1 - j / (L + 1),
# finite-sample factor n / (n - 1) (adjust = TRUE, k = 1), no prewhitening.
set.seed(2026)
e <- as.numeric(stats::arima.sim(list(ar = 0.5), n = 34)) + 1
nw_manual <- function(x, L = 2) {
  n <- length(x); u <- x - mean(x)
  s <- sum(u^2) + 2 * sum(vapply(1:L, function(j) (1 - j / (L + 1)) * sum(u[(j + 1):n] * u[1:(n - j)]), 0))
  sqrt(s / n^2 * n / (n - 1))
}
r <- newey_west_mean_test(e, seq_along(e))
check(F, "Newey-West SE (lag 2, no prewhitening, adjust) matches a hand calculation", near(r$nw_se, nw_manual(e), 1e-10))
check(F, "t statistic = mean / NW SE and p from t with n - 1 df",
      near(r$t_stat, mean(e) / nw_manual(e), 1e-8) && near(r$raw_p, 2 * stats::pt(-abs(r$t_stat), df = 33), 1e-10))
check(F, "errors are ordered by origin before the HAC estimate",
      near(newey_west_mean_test(rev(e), rev(seq_along(e)))$nw_se, r$nw_se, 1e-12))
p <- c(0.01, 0.04, 0.03)
check(F, "Holm by hand: sorted p x (3, 2, 1), cumulative max",
      near(stats::p.adjust(p, "holm"), c(0.03, 0.06, 0.06)))
check(F, "registered settings: lag 2, no prewhitening, adjust, Holm, alpha 0.05, delta 4.0, minimum 30",
      INVESTIGATION_A$newey_west_lag == 2L && !INVESTIGATION_A$prewhite && INVESTIGATION_A$adjust &&
        INVESTIGATION_A$adjustment == "holm" && INVESTIGATION_A$familywise_alpha == 0.05 &&
        INVESTIGATION_A$practical_delta == 4 && INVESTIGATION_A$min_errors_per_hypothesis == 30L)
reg <- readLines(project_path("investigation_a_registration.md"), warn = FALSE)
check(F, "registration text still states delta 4.0, lag 2 and three hypotheses",
      any(grepl("delta = 4.0", reg, fixed = TRUE)) && any(grepl("lag = 2", reg, fixed = TRUE)) &&
        sum(grepl("^\\| H[123] \\|", reg)) == 3)

# ---- Calibration sample ------------------------------------------------------
cal <- calibration_challenger_errors()
check(F, "calibration sample: challenger only, 34 errors per horizon (>= 30)",
      all(cal$model == "arima_logdiff") && all(table(cal$horizon) == 34))
check(F, "calibration origins Jun 2014-Mar 2017 at every horizon",
      all(tapply(cal$origin, cal$horizon, function(x) identical(sort(x), index_to_ym(eligible_origins("calibration"))))))

if (has("investigation_a_calibration.csv")) {
  ct <- rd("investigation_a_calibration.csv")
  check(F, "three registered hypotheses H1-H3 at h = 1, 2, 3", nrow(ct) == 3 && identical(ct$hypothesis, c("H1", "H2", "H3")) &&
          identical(ct$horizon, 1:3))
  check(F, "n = 34 and df = 33 for each hypothesis", all(ct$n == 34) && all(ct$df == 33))
  check(F, "means recomputed from the calibration errors",
        near(ct$mean_signed_error, as.numeric(tapply(cal$signed_error, cal$horizon, mean))))
  check(F, "Holm-adjusted p = p.adjust(raw p, 'holm') over all three", near(ct$holm_p, stats::p.adjust(ct$raw_p, "holm")))
  check(F, "raw p two-sided from t with 33 df", near(ct$raw_p, 2 * stats::pt(-abs(ct$t_stat), 33)))
  check(F, "95% intervals = mean +/- t(0.975, 33) x NW SE",
        near(ct$ci95_low, ct$mean_signed_error - stats::qt(0.975, 33) * ct$nw_se) &&
          near(ct$ci95_high, ct$mean_signed_error + stats::qt(0.975, 33) * ct$nw_se))
  expected <- ifelse(ct$holm_p < 0.05 & abs(ct$mean_signed_error) >= 4, "meaningful bias",
              ifelse(ct$holm_p < 0.05, "significant but below delta",
              ifelse(abs(ct$mean_signed_error) >= 4, "large estimate, not established: monitor",
                     "no evidence of meaningful bias")))
  check(F, "conclusions follow the registered rule", identical(ct$conclusion, expected))
} else {
  not_verified(F, "calibration investigation table", "run `Rscript run_stage3.R investigation` first")
}

if (has("investigation_a_final.csv") && has("final_forecasts.csv")) {
  ft <- rd("investigation_a_final.csv"); f <- rd("final_forecasts.csv")
  fch <- f[f$model == "arima_logdiff", ]
  check(F, "final check: 16 errors per horizon, challenger only", identical(ft$n, rep(16L, 3)))
  check(F, "final means recomputed", near(ft$mean_signed_error, as.numeric(tapply(fch$signed_error, fch$horizon, mean))))
  check(F, "final block is descriptive: no p-values", all(is.na(ft$raw_p)) && all(is.na(ft$holm_p)))
  check(F, "final |mean| >= 4.0 flag consistent", identical(as.logical(ft$abs_mean_at_least_delta), abs(ft$mean_signed_error) >= 4))
} else {
  not_verified(F, "final descriptive bias table", "run `Rscript run_stage3.R investigation` first")
}
