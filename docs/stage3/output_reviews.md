# Stage 3 output reviews

Each of us reviews one output made by a teammate. Write down what you actually recomputed and what you found. Leave "Result" blank until the check is done.

| Reviewer | Output reviewed (author) | Check to do | What was done | Result | Date | Signature |
|---|---|---|
| Manik Kashikar | `outputs/stage3/tables/investigation_a_calibration.csv` (Anvesh) | Recompute the three Holm-adjusted p-values from the raw p-values; confirm n = 34 and df = 33 for each horizon; check each conclusion against the registered rule (Holm p < 0.05 and \|mean\| ≥ 4.0)
| Sankeerth Reddy Eadara | `outputs/stage3/tables/final_decisions.csv` and `issue_forecast.R` (Manik) | Work out one Challenger / point decision by hand (threshold, flag, outcome, cost); run `Rscript issue_forecast.R --origin 2017-06` and compare with the saved row
| Anvesh Sadam | `outputs/stage3/tables/final_interval_summary.csv` and `final_horizon_accuracy.csv` (Sankeerth) | Recompute one Winkler score by hand from `final_interval_records.csv` (pick an interval that missed) and one horizon MAE from `final_forecasts.csv`

Notes for the reviews: the only ARIMA model-based interval that missed is origin 2018-03, h = 1 (target Apr 2018). The Challenger / point rows for origins 2017-06, 2017-12 and 2018-09 are the ones used in our individual traces.
