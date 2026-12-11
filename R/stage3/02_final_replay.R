# Final six-policy replay at the one-month action lead.
# Reuses replay_decisions() and policy_cost_table() from Stage 2 unchanged:
# one decision per final origin (N = 16, targets Jul 2017 - Oct 2018),
# threshold 1.02 x same month last year, strict inequality, bound policies
# on the model-based lower 90% endpoint.

final_replay <- function(scored, challenger = STAGE3$challenger) {
  dec <- replay_decisions(scored, challenger)
  dec$series_id <- CONFIG$series_id
  names(dec)[names(dec) == "cost_r_double"] <- "cost_2r"   # r = 5 (twice the primary ratio)
  dec[, c("series_id", setdiff(names(dec), "series_id"))]
}

final_policy_costs <- function(decisions) {
  d <- decisions
  names(d)[names(d) == "cost_2r"] <- "cost_r_double"     # name used by the Stage 2 cost table
  costs <- policy_cost_table(d)
  costs$event_rate <- costs$E / costs$N
  costs$frozen_policy <- costs$policy == STAGE3$frozen_policy
  costs
}
