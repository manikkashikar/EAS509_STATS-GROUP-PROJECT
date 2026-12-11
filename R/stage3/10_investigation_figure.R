# Main Investigation A figure: calibration mean signed error by horizon with
# individual 95% Newey-West intervals (the registered inference, n = 34 each),
# the +/- 4.0 AUD million practical threshold, and the final-block means as
# separate descriptive markers (n = 16 each, no interval, not tested).

plot_investigation_a_stage3 <- function(cal_tab, fin_tab, file) {
  grDevices::png(file, width = 1600, height = 1000, res = 180)
  on.exit(grDevices::dev.off())
  graphics::par(mar = c(4, 4.4, 3, 0.8), mgp = c(2.4, 0.6, 0))
  delta <- INVESTIGATION_A$practical_delta
  yl <- range(c(cal_tab$ci95_low, cal_tab$ci95_high, fin_tab$mean_signed_error, delta, -delta, 0))
  yl <- yl + c(-0.08, 0.30) * diff(yl)
  xc <- cal_tab$horizon - 0.1; xf <- fin_tab$horizon + 0.12
  graphics::plot(xc, cal_tab$mean_signed_error, type = "n", xlim = c(0.5, 3.6), ylim = yl, xaxt = "n",
                 xlab = "Forecast horizon (months)",
                 ylab = "Mean signed error, actual - forecast (AUD millions)",
                 main = "ARIMA on seasonal log growth: mean signed error by horizon", cex.main = 0.95)
  graphics::axis(1, at = 1:3)
  graphics::rect(-1, -delta, 5, delta, col = "grey95", border = NA)
  graphics::abline(h = 0, col = "black")
  graphics::abline(h = c(-delta, delta), lty = 2, col = "#B4442F")
  graphics::arrows(xc, cal_tab$ci95_low, xc, cal_tab$ci95_high, angle = 90, code = 3, length = 0.04, lwd = 1.5)
  graphics::points(xc, cal_tab$mean_signed_error, pch = 19, cex = 1.1)
  graphics::points(xf, fin_tab$mean_signed_error, pch = 24, bg = "#2F6DB4", col = "#2F6DB4", cex = 1.1)
  graphics::text(xc, cal_tab$ci95_high, sprintf("Holm p = %.3f", cal_tab$holm_p), pos = 3, cex = 0.65, xpd = TRUE)
  graphics::text(xf, fin_tab$mean_signed_error, sprintf("%.1f", fin_tab$mean_signed_error), pos = 4, cex = 0.65,
                 col = "#2F6DB4")
  graphics::legend("topleft", bty = "n", cex = 0.7,
                   legend = c("Calibration mean, 95% Newey-West interval (n = 34 per horizon; registered test)",
                              "Final mean (n = 16 per horizon; descriptive, not tested)",
                              sprintf("Practical threshold +/- %.1f AUD million", delta)),
                   pch = c(19, 24, NA), pt.bg = c(NA, "#2F6DB4", NA), col = c("black", "#2F6DB4", "#B4442F"),
                   lty = c(1, NA, 2))
}
