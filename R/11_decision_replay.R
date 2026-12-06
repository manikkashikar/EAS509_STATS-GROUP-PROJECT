# Six-policy decision replay at the fixed one-month lead.
# One decision per eligible origin (h = 1 only). Shortfall policies use the
# LOWER endpoint of the model-based 90% interval (fixed before the replay;
# the empirical radii are estimated from calibration outcomes and would leak
# into earlier calibration decisions).

POLICIES <- data.frame(
  policy = c("Seasonal naive / point", "Seasonal naive / lower",
             "Challenger / point", "Challenger / lower",
             "Always flag", "Never flag"),
  source = c("seasonal_naive", "seasonal_naive", "challenger", "challenger", "constant", "constant"),
  rule   = c("point", "lower", "point", "lower", "always", "never"),
  # Predeclared tie-break rank (step 3/4 of the rule): simpler first.
  simplicity_rank = c(3L, 4L, 5L, 6L, 1L, 2L),
  stringsAsFactors = FALSE
)

policy_flag <- function(rule, point, lower, threshold) {
  switch(rule,
         point  = point < threshold,        # strict: equality does not flag
         lower  = lower < threshold,
         always = rep(TRUE, length(threshold)),
         never  = rep(FALSE, length(threshold)))
}

replay_decisions <- function(scored, challenger) {
  h1 <- scored[scored$horizon == CONFIG$action_lead, ]
  base <- h1[h1$model == "seasonal_naive", c("origin", "target_month", "origin_index", "target_index",
                                             "actual", "previous_year_turnover", "threshold")]
  base <- base[order(base$origin_index), ]
  base$actual_event <- is_shortfall(base$actual, base$threshold)
  out <- lapply(seq_len(nrow(POLICIES)), function(i) {
    p <- POLICIES[i, ]
    d <- base
    if (p$source == "constant") {
      d$point_forecast <- NA_real_; d$lower_model_90 <- NA_real_
    } else {
      m <- if (p$source == "seasonal_naive") "seasonal_naive" else challenger
      f <- h1[h1$model == m, ]
      f <- f[match(d$origin_index, f$origin_index), ]
      d$point_forecast <- f$point_forecast; d$lower_model_90 <- f$lower_model_90
    }
    d$policy <- p$policy
    d$horizon <- CONFIG$action_lead
    d$flag <- policy_flag(p$rule, d$point_forecast, d$lower_model_90, d$threshold)
    d$miss <- d$actual_event & !d$flag
    d$false_alarm <- !d$actual_event & d$flag
    d$true_positive <- d$actual_event & d$flag
    d$true_negative <- !d$actual_event & !d$flag
    for (nm in names(CONFIG$cost_ratios)) {
      d[[paste0("cost_", nm)]] <- CONFIG$cost_ratios[[nm]] * d$miss + d$false_alarm
    }
    d
  })
  out <- do.call(rbind, out)
  cols <- c("policy", "origin", "target_month", "horizon", "actual", "previous_year_turnover",
            "threshold", "point_forecast", "lower_model_90", "actual_event", "flag", "miss",
            "false_alarm", "true_positive", "true_negative", "cost_r_half", "cost_r", "cost_r_double")
  out[, cols]
}

safe_rate <- function(num, den) if (den == 0) NA_real_ else num / den   # NA = undefined

policy_cost_table <- function(decisions) {
  out <- do.call(rbind, lapply(POLICIES$policy, function(p) {
    d <- decisions[decisions$policy == p, ]
    N <- nrow(d); E <- sum(d$actual_event)
    data.frame(policy = p, N = N, E = E, flags = sum(d$flag),
               misses = sum(d$miss), false_alarms = sum(d$false_alarm),
               true_positives = sum(d$true_positive), true_negatives = sum(d$true_negative),
               cost_r_1.25 = sum(d$cost_r_half), cost_r_2.50 = sum(d$cost_r),
               cost_r_5.00 = sum(d$cost_r_double),
               cost_aud_at_r = CONFIG$miss_cost_aud * sum(d$miss) + CONFIG$false_alarm_cost_aud * sum(d$false_alarm),
               miss_rate = safe_rate(sum(d$miss), E),
               false_alarm_rate = safe_rate(sum(d$false_alarm), N - E))
  }))
  out
}

# Predeclared selection rule: (1) lowest cost at r = 2.5; (2) fewer misses;
# (3) simpler policy (constant < seasonal naive < challenger); (4) the fixed
# order of POLICIES$simplicity_rank.
select_policy <- function(costs) {
  costs$simplicity_rank <- POLICIES$simplicity_rank[match(costs$policy, POLICIES$policy)]
  o <- order(costs$cost_r_2.50, costs$misses, costs$simplicity_rank)
  best <- costs[o[1], ]
  best_by_r <- vapply(c("cost_r_1.25", "cost_r_2.50", "cost_r_5.00"), function(cn) {
    costs$policy[order(costs[[cn]], costs$misses, costs$simplicity_rank)[1]]
  }, character(1))
  data.frame(selected_policy = best$policy, misses = best$misses, false_alarms = best$false_alarms,
             cost_r_1.25 = best$cost_r_1.25, cost_r_2.50 = best$cost_r_2.50, cost_r_5.00 = best$cost_r_5.00,
             cost_aud_at_r = best$cost_aud_at_r,
             tied_at_r = paste(costs$policy[costs$cost_r_2.50 == best$cost_r_2.50], collapse = "; "),
             best_at_r_1.25 = best_by_r[["cost_r_1.25"]], best_at_r_5.00 = best_by_r[["cost_r_5.00"]])
}

plot_policy_costs <- function(costs, file) {
  m <- t(as.matrix(costs[, c("cost_r_1.25", "cost_r_2.50", "cost_r_5.00")]))
  colnames(m) <- costs$policy
  grDevices::png(file, width = 1800, height = 900, res = 160)
  on.exit(grDevices::dev.off())
  graphics::par(mar = c(7, 4.5, 3, 1))
  bp <- graphics::barplot(m, beside = TRUE, col = c("#9DB9DD", "#2F6DB4", "#1B3F6B"),
                          ylab = "Decision cost (false-alarm units)", las = 2, cex.names = 0.75,
                          ylim = c(0, max(m) * 1.15),
                          main = sprintf("Calibration replay, Jul 2014-Jun 2017: N = %d decisions, E = %d shortfalls",
                                         costs$N[1], costs$E[1]), cex.main = 0.9)
  graphics::text(bp, m, format(m), pos = 3, cex = 0.6)
  graphics::legend("topleft", fill = c("#9DB9DD", "#2F6DB4", "#1B3F6B"),
                   legend = c("r = 1.25", "r = 2.5 (primary)", "r = 5"), bty = "n", cex = 0.8)
}

# Phase 3 driver. Only called after the registration commit exists.
run_calibration <- function(series, challenger) {
  fc <- generate_forecasts(series, "calibration", models = MODELS[c("seasonal_naive", challenger)])
  scored <- score_forecasts(fc, series)
  radii <- empirical_radii_table(scored)
  scored <- add_empirical_bounds(scored, radii)
  decisions <- replay_decisions(scored, challenger)
  costs <- policy_cost_table(decisions)
  feas <- data.frame(horizon = CONFIG$horizons,
                     expected = length(eligible_origins("calibration")),
                     realised_valid = vapply(CONFIG$horizons, function(h)
                       sum(scored$model == challenger & scored$horizon == h & is.finite(scored$signed_error)), integer(1)))
  feas$meets_minimum_30 <- feas$realised_valid >= INVESTIGATION_A$min_errors_per_hypothesis
  list(forecasts = scored, radii = radii, intervals = interval_summary_table(scored),
       decisions = decisions, costs = costs, selected_policy = select_policy(costs),
       feasibility = feas)
}
