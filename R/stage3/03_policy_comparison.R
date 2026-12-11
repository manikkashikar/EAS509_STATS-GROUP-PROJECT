# Frozen policy versus the always-flag baseline, and descriptive policy
# rankings at r = 1.25, 2.5 and 5. The rankings use the frozen tie-break
# (cost, then fewer misses, then the simpler policy, then the fixed order).
# They describe the final block; they do not change the frozen policy.

frozen_policy_comparison <- function(costs) {
  f <- costs[costs$policy == STAGE3$frozen_policy, ]
  b <- costs[costs$policy == STAGE3$baseline_policy, ]
  rows <- lapply(c(r_1.25 = "cost_r_1.25", r_2.50 = "cost_r_2.50", r_5.00 = "cost_r_5.00"), function(cn) {
    saving <- b[[cn]] - f[[cn]]
    data.frame(cost_ratio = as.numeric(sub("cost_r_", "", cn)),
               frozen_policy = f$policy, frozen_misses = f$misses, frozen_false_alarms = f$false_alarms,
               frozen_cost = f[[cn]], baseline_policy = b$policy, baseline_misses = b$misses,
               baseline_false_alarms = b$false_alarms, baseline_cost = b[[cn]],
               saving_cost_units = saving,
               saving_aud = saving * CONFIG$false_alarm_cost_aud,
               saving_percent = if (b[[cn]] == 0) NA_real_ else 100 * saving / b[[cn]],
               frozen_aud = CONFIG$false_alarm_cost_aud * f[[cn]],
               baseline_aud = CONFIG$false_alarm_cost_aud * b[[cn]])
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

policy_rankings <- function(costs) {
  costs$simplicity_rank <- POLICIES$simplicity_rank[match(costs$policy, POLICIES$policy)]
  do.call(rbind, lapply(c("cost_r_1.25", "cost_r_2.50", "cost_r_5.00"), function(cn) {
    o <- order(costs[[cn]], costs$misses, costs$simplicity_rank)
    d <- costs[o, ]
    data.frame(cost_ratio = as.numeric(sub("cost_r_", "", cn)), rank = seq_len(nrow(d)),
               policy = d$policy, cost = d[[cn]], misses = d$misses, false_alarms = d$false_alarms,
               tied_on_cost_with = vapply(seq_len(nrow(d)), function(i) {
                 t <- d$policy[d[[cn]] == d[[cn]][i] & d$policy != d$policy[i]]
                 if (length(t)) paste(t, collapse = "; ") else ""
               }, character(1)),
               lowest_cost = d[[cn]] == min(d[[cn]]),
               stringsAsFactors = FALSE)
  }))
}

# The calibration and final costs side by side (calibration from the frozen
# Stage 2 table).
calibration_vs_final_costs <- function(final_costs) {
  cal <- utils::read.csv(project_path("outputs", "tables", "calibration_policy_costs.csv"),
                         stringsAsFactors = FALSE, check.names = FALSE)
  keep <- c("policy", "N", "E", "misses", "false_alarms", "cost_r_1.25", "cost_r_2.50", "cost_r_5.00")
  a <- cal[, keep]; a$block <- "calibration"
  b <- final_costs[, keep]; b$block <- "final"
  out <- rbind(a, b)
  out[, c("block", keep)]
}
