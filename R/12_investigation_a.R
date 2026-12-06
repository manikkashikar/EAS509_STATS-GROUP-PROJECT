# Investigation A analysis code, prepared in Stage 2.
# In Stage 2 it is run only on selection errors (as an illustration) and on
# synthetic data in the tests. The registered analysis runs on the
# challenger's calibration errors after the registration commit; the final
# block is described in Stage 3.
#
# For each horizon h: order the signed errors (actual - forecast, AUD
# millions) by origin, fit error ~ 1, take the Newey-West HAC variance with
# lag 2, no prewhitening and the finite-sample adjustment, and test the
# intercept with a t distribution on n - 1 df. Holm-adjust the three p-values.

newey_west_mean_test <- function(errors, origins, lag = INVESTIGATION_A$newey_west_lag) {
  d <- data.frame(error = errors, origin = origins)
  d <- d[order(d$origin), ]
  fit <- stats::lm(error ~ 1, data = d)
  v <- sandwich::NeweyWest(fit, lag = lag, prewhite = INVESTIGATION_A$prewhite,
                           adjust = INVESTIGATION_A$adjust)
  ct <- lmtest::coeftest(fit, vcov. = v, df = nrow(d) - 1)
  se <- ct[1, 2]
  tcrit <- stats::qt(0.975, df = nrow(d) - 1)
  data.frame(n = nrow(d), mean_signed_error = ct[1, 1], nw_se = se,
             t_stat = ct[1, 3], raw_p = ct[1, 4],
             ci95_low = ct[1, 1] - tcrit * se, ci95_high = ct[1, 1] + tcrit * se)
}

investigation_a_table <- function(scored, model, delta, block_label) {
  if (!is.finite(delta) || delta <= 0) stop("Practical bias threshold delta must be a positive number")
  rows <- lapply(CONFIG$horizons, function(h) {
    d <- scored[scored$model == model & scored$horizon == h, ]
    cbind(data.frame(block = block_label, model = model, horizon = h),
          newey_west_mean_test(d$signed_error, d$origin_index))
  })
  out <- do.call(rbind, rows)
  out$holm_p <- stats::p.adjust(out$raw_p, method = INVESTIGATION_A$adjustment)
  out$direction <- ifelse(out$mean_signed_error > 0, "underforecast",
                          ifelse(out$mean_signed_error < 0, "overforecast", "none"))
  out$statistically_established <- out$holm_p < INVESTIGATION_A$familywise_alpha
  out$practically_important <- abs(out$mean_signed_error) >= delta
  out$conclusion <- ifelse(out$statistically_established & out$practically_important, "meaningful bias",
                    ifelse(out$statistically_established, "significant but below delta",
                    ifelse(out$practically_important, "large estimate, not established: monitor",
                           "no evidence of meaningful bias")))
  out$delta <- delta
  out
}

plot_investigation_a <- function(tab, file, title) {
  grDevices::png(file, width = 1400, height = 900, res = 160)
  on.exit(grDevices::dev.off())
  yl <- range(c(tab$ci95_low, tab$ci95_high, tab$delta, -tab$delta, 0))
  yl[2] <- yl[2] + 0.2 * diff(yl)
  graphics::plot(tab$horizon, tab$mean_signed_error, pch = 19, xlim = c(0.5, 3.5), ylim = yl,
                 xaxt = "n", xlab = "Forecast horizon (months)",
                 ylab = "Mean signed error, actual - forecast (AUD millions)", main = title, cex.main = 0.85)
  graphics::axis(1, at = 1:3)
  graphics::arrows(tab$horizon, tab$ci95_low, tab$horizon, tab$ci95_high, angle = 90, code = 3, length = 0.05)
  graphics::abline(h = 0)
  graphics::abline(h = c(-1, 1) * tab$delta[1], lty = 2, col = "#B4442F")
  graphics::legend("topleft", bty = "n", cex = 0.75, lty = c(1, 2), col = c("black", "#B4442F"),
                   legend = c("Mean with 95% Newey-West interval", sprintf("+/- delta = %.1f", tab$delta[1])))
  graphics::text(tab$horizon, tab$ci95_high, sprintf("n = %d\nHolm p = %.3f", tab$n, tab$holm_p),
                 pos = 3, cex = 0.7, xpd = TRUE)
}
