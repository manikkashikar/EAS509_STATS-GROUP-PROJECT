# Stage 3: freeze verification and controlled access to the final block.
#
# Stage 2's load_series() refuses any cutoff after Jun 2017 and is left
# unchanged. Stage 3 adds load_series_stage3(), which may read up to Dec 2018
# but, like the Stage 2 loader, drops every month after the requested cutoff
# before anything is returned. Forecasts at origin o are always built from
# load_series_stage3(o), so a forecast cannot see months after its origin.

STAGE3 <- list(
  freeze_tag = "freeze",
  freeze_commit = "1f6d5173d3578a20cba9350c49302619888ec2d5",
  registration_commit = "4507b39d8900200294511037fc97e2e6aae9790a",
  data_cutoff = "2018-12",
  challenger = "arima_logdiff",
  frozen_policy = "Challenger / point",
  baseline_policy = "Always flag",
  # Files that must be byte-identical to the frozen commit.
  frozen_files = c(
    "protocol.md", "investigation_a_registration.md", "MSA_Stage1.pdf",
    "data/nsw_clothing_retail.csv",
    "R/config.R", "R/01_prepare_data.R", "R/02_stage1_structure.R", "R/03_seasonal_naive.R",
    "R/04_dated_decision.R", "R/05_challenger_models.R", "R/06_rolling_origin.R",
    "R/07_model_comparison.R", "R/08_diagnostics.R", "R/09_investigation_registration.R",
    "R/10_empirical_intervals.R", "R/11_decision_replay.R", "R/12_investigation_a.R",
    "R/13_protocol.R",
    "outputs/tables/empirical_radii.csv", "outputs/tables/calibration_forecasts.csv",
    "outputs/tables/calibration_policy_costs.csv", "outputs/tables/selected_policy.csv",
    "outputs/tables/selected_challenger.csv"
  )
)

stage3_table <- function(name) project_path("outputs", "stage3", "tables", name)
stage3_figure <- function(name) project_path("outputs", "stage3", "figures", name)

# ---- Freeze verification (git) ---------------------------------------------

git_out <- function(args) {
  out <- suppressWarnings(system2("git", shQuote(args), stdout = TRUE, stderr = FALSE))
  status <- attr(out, "status")
  list(ok = is.null(status) || status == 0, out = out)
}

git_available <- function() {
  nzchar(Sys.which("git")) && identical(git_out(c("rev-parse", "--is-inside-work-tree"))$out, "true")
}

# Each row is one check with pass TRUE/FALSE. Nothing here reads turnover.
verify_freeze <- function() {
  row <- function(check, value, pass) data.frame(check = check, value = as.character(value),
                                                 pass = isTRUE(pass), stringsAsFactors = FALSE)
  if (!git_available()) {
    return(row("git repository available", "no", FALSE))
  }
  tag_commit <- git_out(c("rev-parse", paste0(STAGE3$freeze_tag, "^{commit}")))
  tag_type <- git_out(c("cat-file", "-t", STAGE3$freeze_tag))
  tag_date <- git_out(c("for-each-ref", "--format=%(taggerdate:iso-strict)", paste0("refs/tags/", STAGE3$freeze_tag)))
  reg_exists <- git_out(c("cat-file", "-e", paste0(STAGE3$registration_commit, "^{commit}")))
  reg_date <- git_out(c("show", "-s", "--format=%cI", STAGE3$registration_commit))
  reg_before_freeze <- git_out(c("merge-base", "--is-ancestor", STAGE3$registration_commit, STAGE3$freeze_commit))
  head_after_freeze <- git_out(c("merge-base", "--is-ancestor", STAGE3$freeze_commit, "HEAD"))
  # The first commit that added calibration outputs must descend from the registration.
  cal_add <- git_out(c("log", "--diff-filter=A", "--format=%H", "--", "outputs/tables/calibration_forecasts.csv"))
  cal_first <- if (length(cal_add$out)) utils::tail(cal_add$out, 1) else ""
  cal_after_reg <- nzchar(cal_first) &&
    git_out(c("merge-base", "--is-ancestor", STAGE3$registration_commit, cal_first))$ok
  reg_unchanged <- git_out(c("diff", "--quiet", STAGE3$registration_commit, STAGE3$freeze_commit,
                             "--", "investigation_a_registration.md"))$ok
  frozen_same <- vapply(STAGE3$frozen_files, function(f) {
    git_out(c("diff", "--quiet", STAGE3$freeze_commit, "--", f))$ok && file.exists(f)
  }, logical(1))
  rbind(
    row("freeze tag is an annotated tag", paste(tag_type$out, collapse = ""), identical(tag_type$out, "tag")),
    row("freeze tag points to frozen commit", paste(tag_commit$out, collapse = ""),
        identical(tag_commit$out, STAGE3$freeze_commit)),
    row("freeze tag date (tagger, local clock)", paste(tag_date$out, collapse = ""),
        length(tag_date$out) == 1 && substr(tag_date$out, 1, 10) <= "2026-12-07"),
    row("registration commit exists", STAGE3$registration_commit, reg_exists$ok),
    row("registration commit date", paste(reg_date$out, collapse = ""), reg_exists$ok),
    row("registration commit is an ancestor of freeze", "merge-base --is-ancestor", reg_before_freeze$ok),
    row("first calibration-output commit descends from registration", cal_first, cal_after_reg),
    row("registration file unchanged from registration commit to freeze", "git diff", reg_unchanged),
    row("working tree descends from freeze (Stage 3 work is after the freeze)", "merge-base --is-ancestor",
        head_after_freeze$ok),
    data.frame(check = paste("unchanged since freeze:", STAGE3$frozen_files), value = "git diff",
               pass = unname(frozen_same), stringsAsFactors = FALSE)
  )
}

# Frozen settings re-checked against the values written in protocol.md.
verify_frozen_settings <- function() {
  expected_arima <- list(d = NA, max.d = 1, D = 0, max.D = 0, seasonal = TRUE, max.p = 5, max.q = 5,
                         max.P = 2, max.Q = 2, ic = "aicc", stepwise = TRUE, approximation = FALSE,
                         allowdrift = TRUE, allowmean = TRUE)
  sel <- utils::read.csv(project_path("outputs", "tables", "selected_policy.csv"), stringsAsFactors = FALSE)
  ch <- utils::read.csv(project_path("outputs", "tables", "selected_challenger.csv"), stringsAsFactors = FALSE)
  rad <- frozen_radii()
  checks <- list(
    c("threshold multiplier 1.02", CONFIG$threshold_multiplier == 1.02),
    c("cost ratios 1.25 / 2.5 / 5", identical(unname(CONFIG$cost_ratios), c(1.25, 2.5, 5))),
    c("miss AUD 150,000 and false alarm AUD 60,000",
      CONFIG$miss_cost_aud == 150000 && CONFIG$false_alarm_cost_aud == 60000),
    c("horizons 1-3, action lead 1", identical(CONFIG$horizons, 1:3) && CONFIG$action_lead == 1L),
    c("interval level 90%", CONFIG$interval_level == 90),
    c("bound policies use model-based interval", CONFIG$replay_interval == "model_based"),
    c("final block Jul 2017 - Dec 2018",
      identical(unname(block_range("final")), ym_to_index(c("2017-07", "2018-12")))),
    c("ARIMA search settings unchanged", identical(ARIMA_SETTINGS, expected_arima)),
    c("selected challenger is arima_logdiff", identical(ch$challenger, STAGE3$challenger)),
    c("frozen policy is Challenger / point", identical(sel$selected_policy, STAGE3$frozen_policy)),
    c("six frozen radii, n = 34, k = 32", nrow(rad) == 6 && all(rad$n == 34) && all(rad$k == 32)),
    c("radii round to the protocol values",
      isTRUE(all.equal(round(rad$empirical_radius_q, 2), c(34.04, 32.86, 31.80, 52.40, 52.40, 52.40)))),
    c("Investigation A: lag 2, no prewhitening, adjust, Holm, alpha 0.05, delta 4.0",
      INVESTIGATION_A$newey_west_lag == 2L && !INVESTIGATION_A$prewhite && INVESTIGATION_A$adjust &&
        INVESTIGATION_A$adjustment == "holm" && INVESTIGATION_A$familywise_alpha == 0.05 &&
        INVESTIGATION_A$practical_delta == 4.0 && INVESTIGATION_A$min_errors_per_hypothesis == 30L)
  )
  data.frame(check = vapply(checks, `[[`, "", 1),
             value = "", pass = vapply(checks, function(x) as.logical(x[[2]]), logical(1)),
             stringsAsFactors = FALSE)
}

# The six radii exactly as committed at the freeze (full precision; the
# protocol table shows the same numbers rounded to two decimals).
frozen_radii <- function() {
  r <- utils::read.csv(project_path("outputs", "tables", "empirical_radii.csv"), stringsAsFactors = FALSE)
  r[order(r$model, r$horizon), ]
}

# ---- Stage 3 data access -----------------------------------------------------

load_series_stage3 <- function(cutoff, path = project_path(DATA_FILE_DEFAULT)) {
  cut_idx <- ym_to_index(cutoff)
  if (cut_idx > ym_to_index(STAGE3$data_cutoff)) {
    stop("Requested cutoff ", cutoff, " is after the last month in the data (", STAGE3$data_cutoff, ").")
  }
  raw <- read_raw_series(path)
  idx <- ym_to_index(raw$Month)
  keep <- idx <= cut_idx
  # Months after the cutoff are dropped here and never leave this function.
  s <- data.frame(month_index = idx[keep], turnover = as.numeric(raw$Turnover[keep]))
  rm(raw)
  s <- s[order(s$month_index), ]
  rownames(s) <- NULL
  if (anyDuplicated(s$month_index)) stop("Duplicate months in data")
  gaps <- setdiff(seq.int(min(s$month_index), max(s$month_index)), s$month_index)
  if (length(gaps)) stop("Missing months: ", paste(index_to_ym(gaps), collapse = ", "))
  if (anyNA(s$turnover)) stop("Missing turnover")
  if (any(s$turnover <= 0)) stop("Non-positive turnover; log transform undefined")
  s$month <- index_to_ym(s$month_index)
  attr(s, "cutoff") <- cut_idx
  s
}

# Calendar checks for the final block. Uses dates only.
final_data_checks <- function(path = project_path(DATA_FILE_DEFAULT)) {
  raw <- read_raw_series(path)
  cal <- check_calendar(raw)
  origins <- eligible_origins("final")
  r <- block_range("final")
  targets <- outer(origins, CONFIG$horizons, `+`)
  extra <- data.frame(
    check = c("state", "industry", "series_id", "final_block_start", "final_block_end", "final_block_months",
              "final_eligible_origins", "first_final_origin", "last_final_origin",
              "three_targets_per_origin", "all_targets_inside_final_block",
              "one_month_decisions", "first_decision_target", "last_decision_target",
              "data_md5"),
    value = c(unique(raw$State), unique(raw$Industry), unique(raw[["Series ID"]]),
              index_to_ym(r["start"]), index_to_ym(r["end"]), r["end"] - r["start"] + 1L,
              length(origins), index_to_ym(min(origins)), index_to_ym(max(origins)),
              ncol(targets), all(targets >= r["start"] & targets <= r["end"]),
              length(origins), index_to_ym(min(origins) + 1L), index_to_ym(max(origins) + 1L),
              unname(tools::md5sum(path))),
    pass = c(unique(raw$State) == CONFIG$state, unique(raw$Industry) == CONFIG$industry,
             unique(raw[["Series ID"]]) == CONFIG$series_id,
             index_to_ym(r["start"]) == "2017-07", index_to_ym(r["end"]) == "2018-12",
             r["end"] - r["start"] + 1L == 18L, length(origins) == 16L,
             index_to_ym(min(origins)) == "2017-06", index_to_ym(max(origins)) == "2018-09",
             ncol(targets) == 3L, all(targets >= r["start"] & targets <= r["end"]),
             length(origins) == 16L, index_to_ym(min(origins) + 1L) == "2017-07",
             index_to_ym(max(origins) + 1L) == "2018-10", TRUE),
    stringsAsFactors = FALSE
  )
  extra$value <- as.character(extra$value)
  rownames(extra) <- NULL
  rbind(cal, extra)
}
