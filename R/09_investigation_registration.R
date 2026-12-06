# Investigation A (which horizons show meaningful bias?) - registration
# support. Nothing in this file reads calibration outcomes.

REGISTRATION_FILE <- "investigation_a_registration.md"

INVESTIGATION_A <- list(
  hypotheses = data.frame(
    id = c("H1", "H2", "H3"), horizon = 1:3,
    null = sprintf("Mean signed forecast error at h = %d equals zero", 1:3),
    alternative = sprintf("Mean signed forecast error at h = %d differs from zero", 1:3)
  ),
  familywise_alpha = 0.05,
  adjustment = "holm",
  newey_west_lag = 2L,
  prewhite = FALSE,
  adjust = TRUE,
  min_errors_per_hypothesis = 30L,
  # Smallest practically important absolute bias, AUD millions. Must match
  # investigation_a_registration.md and must not change after calibration
  # errors are opened.
  practical_delta = 4.0
)

# Calendar-only feasibility: how many dated calibration errors each
# hypothesis will have. Uses dates, not outcomes.
investigation_feasibility <- function() {
  o_cal <- eligible_origins("calibration")
  o_fin <- eligible_origins("final")
  data.frame(
    horizon = CONFIG$horizons,
    calibration_first_origin = index_to_ym(min(o_cal)),
    calibration_last_origin = index_to_ym(max(o_cal)),
    expected_calibration_errors = length(o_cal),
    minimum_required = INVESTIGATION_A$min_errors_per_hypothesis,
    feasible = length(o_cal) >= INVESTIGATION_A$min_errors_per_hypothesis,
    expected_final_errors_stage3 = length(o_fin)
  )
}

# Selection-only evidence used to propose the practical bias threshold.
selection_bias_evidence <- function(scored, challenger, series) {
  sel <- block_range("selection")
  lvl <- series$turnover[series$month_index >= sel["start"] & series$month_index <= sel["end"]]
  tr <- block_range("training")
  tr_last <- series$turnover[series$month_index > tr["end"] - 12L & series$month_index <= tr["end"]]
  rows <- lapply(CONFIG$horizons, function(h) {
    e <- scored[scored$model == challenger & scored$horizon == h, ]
    data.frame(model = challenger, horizon = h, n = nrow(e),
               mean_signed_error = mean(e$signed_error),
               sd_signed_error = stats::sd(e$signed_error),
               MAE = mean(e$absolute_error),
               mean_threshold_margin = mean(e$threshold - e$previous_year_turnover))
  })
  out <- do.call(rbind, rows)
  out$selection_mean_turnover <- mean(lvl)
  out$training_last12_mean_turnover <- mean(tr_last)
  out$one_pct_selection_mean <- 0.01 * mean(lvl)
  out
}

# Checks, from git history, that the registration file exists in a commit
# and has no uncommitted edits. This shows the file was committed; whether it
# was committed BEFORE calibration errors were opened is shown by the commit
# order on GitHub (registration commit precedes calibration outputs).
check_registration_committed <- function(file = REGISTRATION_FILE) {
  if (!file.exists(file)) return(list(committed = FALSE, detail = "file missing"))
  txt <- readLines(file, warn = FALSE)
  if (any(grepl("PENDING TEAM APPROVAL", txt, fixed = TRUE))) {
    return(list(committed = FALSE, detail = "file still marked PENDING TEAM APPROVAL"))
  }
  git_ok <- nzchar(Sys.which("git")) &&
    identical(suppressWarnings(system2("git", c("rev-parse", "--is-inside-work-tree"),
                                       stdout = TRUE, stderr = FALSE)), "true")
  if (!git_ok) return(list(committed = FALSE, detail = "not inside a git repository"))
  log <- suppressWarnings(system2("git", c("log", "-n", "1", "--format=%H%x20%cI", "--", file),
                                  stdout = TRUE, stderr = FALSE))
  if (!length(log) || !nzchar(log[1])) return(list(committed = FALSE, detail = "no commit contains the file"))
  dirty <- suppressWarnings(system2("git", c("status", "--porcelain", "--", file),
                                    stdout = TRUE, stderr = FALSE))
  if (length(dirty) && any(nzchar(dirty))) {
    return(list(committed = FALSE, detail = "file has uncommitted changes"))
  }
  list(committed = TRUE, detail = log[1])
}
