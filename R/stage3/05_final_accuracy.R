# Final-block accuracy in AUD millions. Reuses the Stage 2 MAE/RMSE helpers.
# Pooled RMSE is computed from all 48 squared errors of a model, not by
# averaging the three horizon RMSEs.

final_accuracy_pooled <- function(scored) {
  out <- metrics_pooled(scored)
  names(out)[names(out) == "records"] <- "final_forecasts"
  out$mean_signed_error <- vapply(out$model, function(m) mean(scored$signed_error[scored$model == m]), numeric(1))
  out$label <- MODEL_LABELS[out$model]
  out[order(match(out$model, FINALISTS)), c("model", "label", "final_forecasts", "MAE", "RMSE", "mean_signed_error")]
}

final_accuracy_by_horizon <- function(scored) {
  out <- metrics_by_horizon(scored)
  out$label <- MODEL_LABELS[out$model]
  out[order(match(out$model, FINALISTS), out$horizon),
      c("model", "label", "horizon", "n", "MAE", "RMSE", "mean_signed_error")]
}
