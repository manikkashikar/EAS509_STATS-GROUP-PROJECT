# Issue a forecast and the planner's action at a supplied origin.
#
# Only months up to and including the origin are loaded. Both finalists are
# refitted with the frozen procedures, h = 1, 2, 3 forecasts are produced
# with model-based and frozen empirical 90% intervals, and the frozen policy
# (Challenger / point at h = 1) decides the action. Later outcomes are never
# read, so the issued action does not depend on them.

ISSUE_FIRST_ORIGIN <- "2011-06"   # end of the initial training block
ISSUE_LAST_ORIGIN <- "2018-12"    # last month in the data

validate_origin <- function(origin) {
  if (!is.character(origin) || length(origin) != 1 || !grepl("^[0-9]{4}-(0[1-9]|1[0-2])$", origin)) {
    stop("Origin must be a single month written YYYY-MM, e.g. 2017-06.", call. = FALSE)
  }
  o <- ym_to_index(origin)
  if (o < ym_to_index(ISSUE_FIRST_ORIGIN) || o > ym_to_index(ISSUE_LAST_ORIGIN)) {
    stop(sprintf(paste0("Origin %s is not supported. Use a month from %s (end of the initial training block, ",
                        "where the frozen procedure starts) to %s (the last month in the data); ",
                        "later origins would need turnover we do not have."),
                 origin, ISSUE_FIRST_ORIGIN, ISSUE_LAST_ORIGIN), call. = FALSE)
  }
  o
}

issue_forecast <- function(origin, path = project_path(DATA_FILE_DEFAULT)) {
  o <- validate_origin(origin)
  history <- load_series_stage3(origin, path)            # nothing after the origin is loaded
  stopifnot(max(history$month_index) == o)
  radii <- frozen_radii()
  out <- do.call(rbind, lapply(FINALISTS, function(m) {
    fc <- MODELS[[m]](history[, c("month_index", "turnover")], o)
    fc$model <- m
    fc
  }))
  out$origin <- index_to_ym(o)
  out$target_month <- index_to_ym(o + out$horizon)
  out$previous_year_turnover <- turnover_at(history, o + out$horizon - 12L)
  out$threshold <- event_threshold(out$previous_year_turnover)
  q <- radii$empirical_radius_q[match(paste(out$model, out$horizon), paste(radii$model, radii$horizon))]
  out$lower_empirical_90 <- out$point_forecast - q
  out$upper_empirical_90 <- out$point_forecast + q
  out$below_threshold <- out$point_forecast < out$threshold
  out$training_start <- index_to_ym(min(history$month_index))
  out$training_end <- index_to_ym(max(history$month_index))
  out$series_id <- CONFIG$series_id
  out <- out[order(match(out$model, FINALISTS), out$horizon),
             c("series_id", "origin", "target_month", "horizon", "model", "fitted_spec", "point_forecast",
               "lower_model_90", "upper_model_90", "lower_empirical_90", "upper_empirical_90",
               "previous_year_turnover", "threshold", "below_threshold", "training_start", "training_end")]
  rownames(out) <- NULL
  act <- out[out$model == STAGE3$challenger & out$horizon == CONFIG$action_lead, ]
  list(forecasts = out, flag = act$below_threshold,
       action = if (act$below_threshold) {
         "WARNING: cut next month's open-to-buy budget by 10% and bring the planned promotion forward"
       } else {
         "No warning: keep the existing purchasing and promotion plan"
       })
}

format_issue <- function(res) {
  f <- res$forecasts
  ch <- f[f$model == STAGE3$challenger, ]
  sn <- f[f$model == "seasonal_naive", ]
  o <- ym_to_index(f$origin[1])
  act <- ch[ch$horizon == 1, ]
  fmt <- function(x) sprintf("%.1f", x)
  c(sprintf("Series: %s, %s (Series ID %s), monthly turnover, AUD millions", CONFIG$state, CONFIG$industry, CONFIG$series_id),
    sprintf("Forecast origin: %s (issued at month close)", index_to_label(o)),
    sprintf("Information used: turnover %s to %s (latest available observation: %s)",
            index_to_label(ym_to_index(f$training_start[1])), index_to_label(o), index_to_label(o)),
    "Model: frozen ARIMA on seasonal log growth (auto.arima re-selected at this origin), point = conditional median",
    sprintf("Fitted at this origin: %s", act$fitted_spec),
    "",
    "Target    h  ARIMA point  model 90%        empirical 90%    last year  threshold  below?",
    sprintf("%-8s  %d  %11s  [%5s, %5s]   [%5s, %5s]   %9s  %9s  %s",
            index_to_label(ym_to_index(ch$target_month)), ch$horizon, fmt(ch$point_forecast),
            fmt(ch$lower_model_90), fmt(ch$upper_model_90), fmt(ch$lower_empirical_90), fmt(ch$upper_empirical_90),
            fmt(ch$previous_year_turnover), sprintf("%.3f", ch$threshold), ifelse(ch$below_threshold, "yes", "no")),
    "",
    sprintf("Seasonal naive reference (h = 1-3): %s; model-based 90%% [%s]",
            paste(fmt(sn$point_forecast), collapse = ", "),
            paste(sprintf("%s-%s", fmt(sn$lower_model_90), fmt(sn$upper_model_90)), collapse = ", ")),
    "",
    sprintf("Decision (frozen policy Challenger / point, h = 1 only): target %s, forecast %s vs threshold 1.02 x %s = %s",
            index_to_label(o + 1L), fmt(act$point_forecast), fmt(act$previous_year_turnover), sprintf("%.3f", act$threshold)),
    sprintf("Shortfall flag: %s", toupper(as.character(res$flag))),
    sprintf("Recommended action: %s", res$action),
    "h = 2 and h = 3 are for planning only; they do not trigger the action.")
}
