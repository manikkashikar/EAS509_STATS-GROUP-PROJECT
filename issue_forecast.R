#!/usr/bin/env Rscript
# Issue the frozen forecast and the planner's action at a supplied origin.
#
#   Rscript issue_forecast.R --origin 2017-06
#
# Supported origins: 2011-06 to 2018-12. Only turnover up to the origin is
# loaded; both finalists are refitted with the frozen settings, so this takes
# about 20-60 seconds. The printed table is also saved to
# outputs/issued/forecast_<origin>.csv (not tracked by git).

PROJECT_ROOT <- "."
suppressPackageStartupMessages({
  library(forecast)
})
for (f in sort(list.files("R", pattern = "\\.R$", full.names = TRUE))) source(f)
for (f in sort(list.files("R/stage3", pattern = "\\.R$", full.names = TRUE))) source(f)

args <- commandArgs(trailingOnly = TRUE)
i <- match("--origin", args)
origin <- if (!is.na(i) && length(args) > i) args[i + 1] else {
  hit <- grep("^--origin=", args, value = TRUE)
  if (length(hit)) sub("^--origin=", "", hit[1]) else NA
}
if (is.na(origin)) {
  message("Usage: Rscript issue_forecast.R --origin YYYY-MM   (e.g. --origin 2017-06)")
  quit(status = 2)
}

res <- tryCatch(issue_forecast(origin), error = function(e) {
  message("Error: ", conditionMessage(e))
  quit(status = 1)
})
cat(format_issue(res), sep = "\n")
dir.create(project_path("outputs", "issued"), recursive = TRUE, showWarnings = FALSE)
out_file <- project_path("outputs", "issued", sprintf("forecast_%s.csv", origin))
res$forecasts$flag_h1_frozen_policy <- res$flag
res$forecasts$action <- res$action
utils::write.csv(res$forecasts, out_file, row.names = FALSE)
cat(sprintf("\nSaved: %s\n", out_file))
