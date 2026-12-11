# Investigation A, final-date check (descriptive).
# The registration fixes a minimum of 30 errors per hypothesis. The final
# block has 16 per horizon, so the final errors are described (mean signed
# error, direction, size against delta = 4.0) and compared with the
# calibration estimate. No p-values are reported for them, and calibration and
# final errors are not combined.

investigation_a_final <- function(scored) {
  rows <- lapply(CONFIG$horizons, function(h) {
    d <- scored[scored$model == STAGE3$challenger & scored$horizon == h, ]
    d <- d[order(d$origin_index), ]
    m <- mean(d$signed_error)
    data.frame(block = "final (descriptive)", model = STAGE3$challenger, horizon = h, n = nrow(d),
               first_origin = d$origin[1], last_origin = d$origin[nrow(d)],
               mean_signed_error = m, sd_signed_error = stats::sd(d$signed_error),
               median_signed_error = stats::median(d$signed_error),
               n_positive = sum(d$signed_error > 0), n_negative = sum(d$signed_error < 0),
               MAE = mean(abs(d$signed_error)),
               direction = if (m > 0) "underforecast" else if (m < 0) "overforecast" else "none",
               abs_mean_at_least_delta = abs(m) >= INVESTIGATION_A$practical_delta,
               raw_p = NA_real_, holm_p = NA_real_,
               inference = "not applicable: n = 16 < 30 (registered minimum); described, not tested",
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

investigation_a_comparison <- function(cal_tab, fin_tab) {
  m <- merge(cal_tab[, c("horizon", "n", "mean_signed_error", "direction", "holm_p", "conclusion")],
             fin_tab[, c("horizon", "n", "mean_signed_error", "direction", "abs_mean_at_least_delta")],
             by = "horizon", suffixes = c("_calibration", "_final"))
  same_sign <- sign(m$mean_signed_error_calibration) == sign(m$mean_signed_error_final)
  bigger <- abs(m$mean_signed_error_final) >= abs(m$mean_signed_error_calibration)
  m$pattern <- ifelse(!same_sign, "reversed",
                      ifelse(bigger, "same direction, larger", "same direction, smaller"))
  m$interpretation <- sprintf(
    "Calibration %s %.1f (%s); final %s %.1f, %s delta. Descriptive comparison only.",
    ifelse(m$mean_signed_error_calibration > 0, "+", ""), m$mean_signed_error_calibration,
    m$conclusion,
    ifelse(m$mean_signed_error_final > 0, "+", ""), m$mean_signed_error_final,
    ifelse(m$abs_mean_at_least_delta, "at or above", "below"))
  m[order(m$horizon), ]
}
