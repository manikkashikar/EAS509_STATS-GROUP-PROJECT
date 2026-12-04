# Shared configuration for Stage 2 (Team MSA, NSW clothing retailing).
# Every script sources this file so that dates, thresholds and costs are
# defined in exactly one place.

CONFIG <- list(
  state       = "New South Wales",
  industry    = "Clothing retailing",
  series_id   = "A3349399C",
  units       = "Millions of AUD",
  frequency   = 12L,

  # Full calendar of the dataset (dates only; used for metadata checks).
  series_start = "1982-04",
  series_end   = "2018-12",
  n_months     = 441L,

  blocks = data.frame(
    block = c("training", "selection", "calibration", "final"),
    start = c("1982-04", "2011-07", "2014-07", "2017-07"),
    end   = c("2011-06", "2014-06", "2017-06", "2018-12"),
    stringsAsFactors = FALSE
  ),


  stage2_data_cutoff = "2017-06",

  horizons    = 1:3,
  action_lead = 1L,

  # Event rule from Stage 1: shortfall if actual < 1.02 x same month last year.
  threshold_multiplier = 1.02,

  # Stage 1 costs (planning assumptions).
  miss_cost_aud        = 150000,
  false_alarm_cost_aud = 60000,
  cost_ratio           = 2.5,
  cost_ratios          = c(r_half = 1.25, r = 2.5, r_double = 5),

  # Primary selection metric (predeclared 2026-12-03, before the selection run):
  # MAE in AUD millions at horizon 1, the lead the planner acts on.
  selection_metric = "MAE_h1",

  interval_level = 90,

  # Interval method used by the two bound policies in the decision replay.
  replay_interval = "model_based",

  # Stage 1 training window and PCA sample..
  stage1_training_end = "2010-12",
  pca_years = 1983:2010,
  pca_removed_blocks = list(`1983-1989` = 1983:1989, `2001-2007` = 2001:2007),
  pca_stability_cutoff = 0.90
)

# ---- Month helpers --------------------------------------------------------
# Months are stored as an integer index (year * 12 + month - 1) so that
# "origin + h" is plain integer arithmetic.

ym_to_index <- function(x) {
  # Accepts "YYYY-MM" or "YYYY Mon".
  x <- as.character(x)
  out <- rep(NA_integer_, length(x))
  iso <- grepl("^[0-9]{4}-[0-9]{2}$", x)
  out[iso] <- as.integer(substr(x[iso], 1, 4)) * 12L + as.integer(substr(x[iso], 6, 7)) - 1L
  txt <- grepl("^[0-9]{4} [A-Za-z]{3}$", x)
  if (any(txt)) {
    m <- match(substr(x[txt], 6, 8), month.abb)
    out[txt] <- as.integer(substr(x[txt], 1, 4)) * 12L + m - 1L
  }
  if (anyNA(out)) stop("Could not parse month(s): ", paste(x[is.na(out)], collapse = ", "))
  out
}

index_to_ym <- function(i) sprintf("%04d-%02d", i %/% 12L, i %% 12L + 1L)
index_to_label <- function(i) paste(month.abb[i %% 12L + 1L], i %/% 12L)
index_year  <- function(i) i %/% 12L
index_month <- function(i) i %% 12L + 1L

block_range <- function(block) {
  b <- CONFIG$blocks[CONFIG$blocks$block == block, ]
  if (nrow(b) != 1) stop("Unknown block: ", block)
  c(start = ym_to_index(b$start), end = ym_to_index(b$end))
}

# Eligible origins for an evaluation block: an origin counts only if all of
# its targets (o+1, ..., o+max(h)) fall inside the block. The first origin is
# the month immediately before the block starts.
eligible_origins <- function(block, horizons = CONFIG$horizons) {
  r <- block_range(block)
  first <- r["start"] - 1L
  last  <- r["end"] - max(horizons)
  if (last < first) return(integer(0))
  seq.int(first, last)
}

project_path <- function(...) file.path(PROJECT_ROOT, ...)

if (!exists("PROJECT_ROOT")) PROJECT_ROOT <- "."
