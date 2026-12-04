``# Stage 1 continuity: event counts, annual profiles, PCA and the
# block-removal stability check. Uses Apr 1982 - Dec 2010 only, exactly as in
# the submitted Stage 1.

event_threshold <- function(prev_year_turnover) CONFIG$threshold_multiplier * prev_year_turnover

# Strict inequality: equality is not a shortfall.
is_shortfall <- function(actual, threshold) actual < threshold

event_table <- function(series, from, to) {
  idx <- seq.int(ym_to_index(from), ym_to_index(to))
  idx <- idx[(idx - 12L) %in% series$month_index]   # needs last year's value
  actual <- turnover_at(series, idx)
  thr <- event_threshold(turnover_at(series, idx - 12L))
  data.frame(month_index = idx, actual = actual, threshold = thr,
             event = is_shortfall(actual, thr))
}

stage1_event_summary <- function(series) {
  periods <- list(
    c("Stage 1 training", "1983-04", "1989-12"),
    c("Stage 1 training", "1990-01", "1999-12"),
    c("Stage 1 training", "2000-01", "2010-12"),
    c("Stage 1 training", "1983-04", "2010-12"),
    # Reported separately: Stage 2 initial training block (does not replace
    # the Stage 1 figures).
    c("Stage 2 initial training", "1983-04", "2011-06")
  )
  do.call(rbind, lapply(periods, function(p) {
    ev <- event_table(series, p[2], p[3])
    data.frame(source = p[1], from = p[2], to = p[3],
               events = sum(ev$event), eligible = nrow(ev),
               event_rate = round(mean(ev$event), 4))
  }))
}

stage1_naive_check <- function(series) {
  origin <- ym_to_index("2009-12")
  tgt <- origin + 1:3
  fc <- turnover_at(series, tgt - 12L)
  act <- turnover_at(series, tgt)
  thr <- event_threshold(fc)
  data.frame(origin = index_to_ym(origin), target_month = index_to_ym(tgt),
             horizon = 1:3, forecast = fc, actual = act,
             signed_error = round(act - fc, 4), absolute_error = round(abs(act - fc), 4),
             threshold = round(thr, 4), shortfall = is_shortfall(act, thr))
}

# One row per complete calendar year, twelve monthly columns.
annual_profiles <- function(series, years = CONFIG$pca_years, normalise = TRUE) {
  m <- t(vapply(years, function(y) {
    turnover_at(series, y * 12L + 0:11)
  }, numeric(12)))
  dimnames(m) <- list(years, month.abb)
  if (normalise) m <- m / rowMeans(m)
  m
}

# PCA with column centring and no extra scaling (ratios share one scale).
fit_pca <- function(profiles) stats::prcomp(profiles, center = TRUE, scale. = FALSE)

abs_cos <- function(a, b) abs(sum(a * b)) / sqrt(sum(a^2) * sum(b^2))

pca_stability <- function(profiles) {
  full <- fit_pca(profiles)
  out <- lapply(names(CONFIG$pca_removed_blocks), function(nm) {
    drop <- as.character(CONFIG$pca_removed_blocks[[nm]])
    refit <- fit_pca(profiles[!rownames(profiles) %in% drop, , drop = FALSE])
    plane <- full$rotation[, 1:2]
    data.frame(
      years_removed = nm,
      years_left = nrow(profiles) - length(drop),
      pc1_abs_cos = abs_cos(refit$rotation[, 1], full$rotation[, 1]),
      pc2_abs_cos = abs_cos(refit$rotation[, 2], full$rotation[, 2]),
      refit_pc1_vs_full_pc2 = abs_cos(refit$rotation[, 1], full$rotation[, 2]),
      refit_pc1_sq_cos_plane = sum((t(plane) %*% refit$rotation[, 1])^2),
      refit_pc2_sq_cos_plane = sum((t(plane) %*% refit$rotation[, 2])^2),
      pc1_returns = abs_cos(refit$rotation[, 1], full$rotation[, 1]) >= CONFIG$pca_stability_cutoff,
      pc2_returns = abs_cos(refit$rotation[, 2], full$rotation[, 2]) >= CONFIG$pca_stability_cutoff
    )
  })
  list(full = full, table = do.call(rbind, out))
}

pca_summary_table <- function(series) {
  norm <- annual_profiles(series, normalise = TRUE)
  raw  <- annual_profiles(series, normalise = FALSE)
  p_norm <- fit_pca(norm); p_raw <- fit_pca(raw)
  ve <- function(p) p$sdev^2 / sum(p$sdev^2)
  level <- rowMeans(raw)
  data.frame(
    quantity = c("n_profiles", "months_per_profile",
                 "raw_pc1_var_explained", "raw_pc1_abs_cor_with_level",
                 "shape_pc1_var_explained", "shape_pc2_var_explained",
                 "shape_pc1_pc2_combined",
                 "dec_ratio_1983_1989", "dec_ratio_1990_1999", "dec_ratio_2000_2010",
                 "jan_ratio_1983_1989", "jan_ratio_1990_2010",
                 "oct_ratio_1983_1989", "oct_ratio_1990_2010",
                 "nov_ratio_1983_1989", "nov_ratio_1990_2010"),
    value = c(nrow(norm), ncol(norm),
              ve(p_raw)[1], abs(stats::cor(p_raw$x[, 1], level)),
              ve(p_norm)[1], ve(p_norm)[2], sum(ve(p_norm)[1:2]),
              mean(norm[as.character(1983:1989), "Dec"]),
              mean(norm[as.character(1990:1999), "Dec"]),
              mean(norm[as.character(2000:2010), "Dec"]),
              mean(norm[as.character(1983:1989), "Jan"]),
              mean(norm[as.character(1990:2010), "Jan"]),
              mean(norm[as.character(1983:1989), "Oct"]),
              mean(norm[as.character(1990:2010), "Oct"]),
              mean(norm[as.character(1983:1989), "Nov"]),
              mean(norm[as.character(1990:2010), "Nov"]))
  )
}

plot_annual_profiles <- function(series, file) {
  norm <- annual_profiles(series)
  periods <- list(`1983-1989` = 1983:1989, `1990-1999` = 1990:1999, `2000-2010` = 2000:2010)
  cols <- c("#B4442F", "#2F6DB4", "#3A8F4B")
  grDevices::png(file, width = 1600, height = 1000, res = 160)
  on.exit(grDevices::dev.off())
  graphics::matplot(1:12, t(norm), type = "l", lty = 1, col = "grey80",
                    xaxt = "n", xlab = "Month", ylab = "Turnover / annual monthly mean",
                    main = "NSW clothing turnover: annual seasonal profiles, 1983-2010 (28 years)")
  graphics::axis(1, at = 1:12, labels = month.abb)
  for (k in seq_along(periods)) {
    graphics::lines(1:12, colMeans(norm[as.character(periods[[k]]), ]), lwd = 3, col = cols[k])
  }
  graphics::abline(h = 1, lty = 3)
  graphics::legend("topleft", legend = c("Single year", paste(names(periods), "average")),
                   col = c("grey70", cols), lwd = c(1, 3, 3, 3), bty = "n")
}

plot_pca_stability <- function(series, file) {
  norm <- annual_profiles(series)
  st <- pca_stability(norm)
  full <- st$full
  grDevices::png(file, width = 1800, height = 800, res = 160)
  on.exit(grDevices::dev.off())
  graphics::par(mfrow = c(1, 2), mar = c(4, 4, 3, 1))
  for (pc in 1:2) {
    base <- full$rotation[, pc]
    graphics::plot(1:12, base, type = "b", pch = 19, lwd = 2, ylim = c(-0.8, 0.8),
                   xaxt = "n", xlab = "Month", ylab = "Loading",
                   main = sprintf("PC%d loadings: full fit vs refits (sign aligned)", pc))
    graphics::axis(1, at = 1:12, labels = month.abb)
    graphics::abline(h = 0, lty = 3)
    cols <- c("#B4442F", "#2F6DB4")
    for (k in seq_along(CONFIG$pca_removed_blocks)) {
      drop <- as.character(CONFIG$pca_removed_blocks[[k]])
      rf <- fit_pca(norm[!rownames(norm) %in% drop, ])$rotation[, pc]
      if (sum(rf * base) < 0) rf <- -rf   # sign flip for drawing only
      graphics::lines(1:12, rf, type = "b", lty = 2, col = cols[k], pch = 17)
    }
    tab <- st$table
    graphics::legend("bottomleft", bty = "n", cex = 0.85,
                     legend = c("Full fit (28 years)",
                                sprintf("Drop %s: |cos| = %.2f", tab$years_removed,
                                        tab[[paste0("pc", pc, "_abs_cos")]])),
                     col = c("black", "#B4442F", "#2F6DB4"), lty = c(1, 2, 2), pch = c(19, 17, 17))
  }
}
