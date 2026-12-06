# Phase 5 helper: collects the frozen numbers from the outputs into a
# markdown block that is pasted into protocol.md sections 6 and 7.
# It does not edit protocol.md itself.

print_protocol_numbers <- function(out_file = project_path("outputs", "protocol_numbers.md")) {
  tb <- function(n) utils::read.csv(project_path("outputs", "tables", n), stringsAsFactors = FALSE)
  need <- c("empirical_radii.csv", "calibration_policy_costs.csv", "selected_policy.csv",
            "investigation_feasibility_realised.csv")
  missing <- need[!file.exists(project_path("outputs", "tables", need))]
  if (length(missing)) stop("Run the calibration phase first; missing: ", paste(missing, collapse = ", "))
  rad <- tb("empirical_radii.csv"); co <- tb("calibration_policy_costs.csv")
  sp <- tb("selected_policy.csv"); fe <- tb("investigation_feasibility_realised.csv")
  reg <- check_registration_committed()
  md <- c(
    "### Empirical 90% radii (frozen for Stage 3)", "",
    "| Model | Horizon | n | k | q (AUD million) |", "|---|---:|---:|---:|---:|",
    sprintf("| %s | %d | %d | %d | %.2f |", MODEL_LABELS[rad$model], rad$horizon, rad$n, rad$k, rad$empirical_radius_q),
    "", sprintf("### Calibration replay (N = %d decisions, E = %d shortfalls)", co$N[1], co$E[1]), "",
    "| Policy | Misses | False alarms | Cost r = 1.25 | Cost r = 2.5 | Cost r = 5 | AUD at r = 2.5 |",
    "|---|---:|---:|---:|---:|---:|---:|",
    sprintf("| %s | %d | %d | %.2f | %.2f | %.2f | %s |", co$policy, co$misses, co$false_alarms,
            co$cost_r_1.25, co$cost_r_2.50, co$cost_r_5.00, format(co$cost_aud_at_r, big.mark = ",")),
    "", sprintf("Selected policy: **%s** (misses %d, false alarms %d, cost %.2f at r = 2.5; tied at r = 2.5: %s; best at r = 1.25: %s; best at r = 5: %s).",
                sp$selected_policy, sp$misses, sp$false_alarms, sp$cost_r_2.50, sp$tied_at_r,
                sp$best_at_r_1.25, sp$best_at_r_5.00),
    "", sprintf("Investigation A realised calibration errors per horizon: %s (minimum 30).",
                paste(sprintf("h = %d: %d", fe$horizon, fe$realised_valid), collapse = ", ")),
    sprintf("Registration commit: %s", reg$detail))
  writeLines(md, out_file)
  cat(md, sep = "\n")
  invisible(md)
}
