# Data preparation and the Stage 2 data-access guard.
#
# Information rule (Stage 1 assumption): each monthly value is treated as
# available when its month closes. The ABS release calendar is not in the
# dataset, so this is an assumption, not the real release schedule.
#
# The reserved final block (Jul 2017 - Dec 2018) must stay unopened in
# Stage 2. load_series() therefore drops every row after the requested cutoff
# before anything is returned, and refuses any cutoff later than Jun 2017.

DATA_FILE_DEFAULT <- "data/nsw_clothing_retail.csv"

read_raw_series <- function(path = project_path(DATA_FILE_DEFAULT)) {
  if (!file.exists(path)) stop("Data file not found: ", path,
                               ". See README for how to obtain aus_retail.")
  raw <- utils::read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  # The full aus_retail CSV has a row-number column; it is ignored here.
  raw <- raw[raw$State == CONFIG$state & raw$Industry == CONFIG$industry, ]
  if (nrow(raw) == 0) stop("Selected state/industry not found in ", path)
  raw
}

# Calendar check on dates and series key only. Turnover is not touched, so
# this can cover the final block without opening its outcomes.
check_calendar <- function(raw) {
  idx <- ym_to_index(raw$Month)
  expected <- seq.int(ym_to_index(CONFIG$series_start), ym_to_index(CONFIG$series_end))
  data.frame(
    check = c("series_id_unique", "series_id_matches",
              "n_months_full_calendar", "no_duplicate_months",
              "no_missing_months", "first_month", "last_month"),
    value = c(paste(unique(raw[["Series ID"]]), collapse = ";"),
              as.character(all(raw[["Series ID"]] == CONFIG$series_id)),
              as.character(length(idx)),
              as.character(!anyDuplicated(idx)),
              as.character(length(setdiff(expected, idx)) == 0),
              index_to_ym(min(idx)), index_to_ym(max(idx))),
    pass = c(length(unique(raw[["Series ID"]])) == 1,
             all(raw[["Series ID"]] == CONFIG$series_id),
             length(idx) == CONFIG$n_months,
             !anyDuplicated(idx),
             length(setdiff(expected, idx)) == 0,
             min(idx) == ym_to_index(CONFIG$series_start),
             max(idx) == ym_to_index(CONFIG$series_end)),
    stringsAsFactors = FALSE
  )
}

# Returns the series up to and including `cutoff` ("YYYY-MM").
load_series <- function(cutoff, path = project_path(DATA_FILE_DEFAULT)) {
  cut_idx <- ym_to_index(cutoff)
  if (cut_idx > ym_to_index(CONFIG$stage2_data_cutoff)) {
    stop("Stage 2 guard: requested cutoff ", cutoff,
         " is after ", CONFIG$stage2_data_cutoff,
         ". Final-block outcomes are reserved for Stage 3.")
  }
  raw <- read_raw_series(path)
  idx <- ym_to_index(raw$Month)
  keep <- idx <= cut_idx
  # Drop reserved rows first; nothing after the cutoff leaves this function.
  dev <- data.frame(month_index = idx[keep],
                    turnover = as.numeric(raw$Turnover[keep]))
  rm(raw)
  dev <- dev[order(dev$month_index), ]
  rownames(dev) <- NULL

  if (anyDuplicated(dev$month_index)) stop("Duplicate months in development data")
  gaps <- setdiff(seq.int(min(dev$month_index), max(dev$month_index)), dev$month_index)
  if (length(gaps)) stop("Missing development months: ", paste(index_to_ym(gaps), collapse = ", "))
  if (anyNA(dev$turnover)) stop("Missing turnover in development data")
  if (any(dev$turnover <= 0)) stop("Non-positive turnover; log transform undefined")
  dev$month <- index_to_ym(dev$month_index)
  attr(dev, "cutoff") <- cut_idx
  dev
}

# Guard used by every forecasting function: the history passed in must end
# at or before the forecast origin.
assert_history_ends_by <- function(history, origin) {
  if (max(history$month_index) > origin) {
    stop("Leakage guard: history ends at ", index_to_ym(max(history$month_index)),
         " but origin is ", index_to_ym(origin))
  }
  invisible(TRUE)
}

turnover_at <- function(series, i) {
  v <- series$turnover[match(i, series$month_index)]
  if (anyNA(v)) stop("Turnover not available for ", paste(index_to_ym(i[is.na(v)]), collapse = ", "))
  v
}

# Data checks table written by the selection phase.
data_checks_table <- function(raw, dev) {
  cal <- check_calendar(raw)
  blk <- CONFIG$blocks
  blk$months <- vapply(blk$block, function(b) {
    r <- block_range(b); as.integer(r["end"] - r["start"] + 1L)
  }, integer(1))
  orig <- vapply(blk$block[-1], function(b) length(eligible_origins(b)), integer(1))
  extra <- data.frame(
    check = c("state", "industry", "units", "frequency",
              "development_cutoff", "development_months",
              "development_missing_turnover", "development_min_turnover_positive",
              "at_least_150_development_obs",
              paste0("months_", blk$block),
              "block_months_sum_441",
              paste0("eligible_origins_", names(orig))),
    value = c(CONFIG$state, CONFIG$industry, CONFIG$units, "monthly (12)",
              index_to_ym(attr(dev, "cutoff")), nrow(dev),
              sum(is.na(dev$turnover)), format(min(dev$turnover)),
              nrow(dev) >= 150,
              blk$months, sum(blk$months) == 441, orig),
    pass = c(TRUE, TRUE, TRUE, TRUE,
             attr(dev, "cutoff") <= ym_to_index(CONFIG$stage2_data_cutoff),
             TRUE, sum(is.na(dev$turnover)) == 0, min(dev$turnover) > 0,
             nrow(dev) >= 150,
             blk$months == c(351, 36, 36, 18), sum(blk$months) == 441,
             orig == c(34, 34, 16)),
    stringsAsFactors = FALSE
  )
  extra$value <- as.character(extra$value)
  rbind(cal, extra)
}
