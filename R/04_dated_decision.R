# One fully dated selection-period decision trace (h = 1), for the video and
# the documentation. Uses selection data only.

dated_decision_trace <- function(scored, challenger, origin = "2012-03") {
  o <- ym_to_index(origin)
  pick <- function(m) scored[scored$model == m & scored$origin_index == o & scored$horizon == 1, ]
  sn <- pick("seasonal_naive"); ch <- pick(challenger)
  stopifnot(nrow(sn) == 1, nrow(ch) == 1)
  actual_event <- is_shortfall(sn$actual, sn$threshold)
  flags <- c(sn_point = sn$point_forecast < sn$threshold,
             sn_lower = sn$lower_model_90 < sn$threshold,
             ch_point = ch$point_forecast < ch$threshold,
             ch_lower = ch$lower_model_90 < ch$threshold)
  outcome <- function(flag) {
    if (flag && actual_event) "true positive"
    else if (flag && !actual_event) "false alarm"
    else if (!flag && actual_event) "miss" else "true negative"
  }
  cost <- function(flag) CONFIG$cost_ratio * (!flag && actual_event) + (flag && !actual_event)
  data.frame(
    item = c("Forecast issued (origin, month close)", "Target month", "Horizon",
             "Information used", "Previous-year turnover (target - 12)",
             "Threshold = 1.02 x previous-year",
             "Seasonal naive point forecast", "Seasonal naive lower 90% (model-based)",
             paste0(MODEL_LABELS[challenger], " point forecast"),
             paste0(MODEL_LABELS[challenger], " lower 90% (model-based)"),
             "Flag: SN point", "Flag: SN lower", "Flag: challenger point", "Flag: challenger lower",
             "Actual turnover (released after the decision)", "Actual shortfall?",
             "Outcome: SN point", "Outcome: challenger point", "Outcome: challenger lower",
             "Cost at r = 2.5: SN point", "Cost at r = 2.5: challenger point",
             "Cost at r = 2.5: challenger lower"),
    value = c(index_to_label(o), index_to_label(o + 1L), "1 month",
              paste("Turnover", index_to_label(ym_to_index(CONFIG$series_start)), "to", index_to_label(o)),
              sprintf("%.1f", sn$previous_year_turnover), sprintf("%.3f", sn$threshold),
              sprintf("%.1f", sn$point_forecast), sprintf("%.1f", sn$lower_model_90),
              sprintf("%.1f", ch$point_forecast), sprintf("%.1f", ch$lower_model_90),
              flags[["sn_point"]], flags[["sn_lower"]], flags[["ch_point"]], flags[["ch_lower"]],
              sprintf("%.1f", sn$actual), actual_event,
              outcome(flags[["sn_point"]]), outcome(flags[["ch_point"]]), outcome(flags[["ch_lower"]]),
              cost(flags[["sn_point"]]), cost(flags[["ch_point"]]), cost(flags[["ch_lower"]])),
    stringsAsFactors = FALSE
  )
}
