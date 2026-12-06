# Minimal test harness: each check records passed / failed / not verified.

.test_results <- new.env()
.test_results$rows <- list()

check <- function(file, name, expr) {
  res <- tryCatch({
    ok <- isTRUE(expr)
    list(status = if (ok) "passed" else "failed", detail = "")
  }, error = function(e) list(status = "failed", detail = conditionMessage(e)))
  .test_results$rows[[length(.test_results$rows) + 1]] <-
    data.frame(file = file, test = name, status = res$status, detail = res$detail, stringsAsFactors = FALSE)
}

not_verified <- function(file, name, why) {
  .test_results$rows[[length(.test_results$rows) + 1]] <-
    data.frame(file = file, test = name, status = "not verified", detail = why, stringsAsFactors = FALSE)
}

near <- function(a, b, tol = 1e-6) all(abs(a - b) <= tol)

run_all_tests <- function() {
  .test_results$rows <- list()
  for (f in c("tests/test_data_and_baseline.R", "tests/test_forecast_models.R",
              "tests/test_intervals_and_policies.R")) {
    source(f, local = new.env(parent = globalenv()))
  }
  do.call(rbind, .test_results$rows)
}
