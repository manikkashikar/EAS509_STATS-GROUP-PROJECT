# Contributions

Split of Stage 2 work. Each member ran, checked and committed their own part from their own GitHub account, and reviewed another member's pull request.

| Member | Implementation | Statistical analysis | Documentation | Testing and review | PR |
|---|---|---|---|---|---|
| Manik Kashikar | `R/config.R`, `R/01_prepare_data.R` (data guard), `R/02_stage1_structure.R`, `R/03_seasonal_naive.R`, `R/04_dated_decision.R`, `run_stage2.R` | Series validation, chronological split and origin counts, Stage 1 events/PCA/stability reproduction, seasonal naive intervals, Mar 2012 decision trace | `docs/data_and_structure.md`; README data and Stage 1 sections; protocol sections 1-2 | `tests/test_data_and_baseline.R`; reviews Anvesh's PR (thresholds, radii, replay classifications) || [#1](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/1), [#4](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/4), [#6](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/6), [#11](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/11) |
| Sankeerth Reddy Eadara | `R/05_challenger_models.R`, `R/06_rolling_origin.R`, `R/07_model_comparison.R`, `R/08_diagnostics.R` | Log-growth ARIMA and ETS, back-transformation, rolling-origin selection, MAE/RMSE, error ACF and Ljung-Box, challenger choice | `docs/forecast_methodology.md`; README models section; protocol section 3 | `tests/test_forecast_models.R`; reviews Manik's PR (data prep, seasonal naive, block boundaries) || [#2](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/2), [#5](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/5), [#12](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/12) |
| Anvesh Sadam | `R/09_investigation_registration.R`, `R/10_empirical_intervals.R`, `R/11_decision_replay.R`, `R/12_investigation_a.R`, `R/13_protocol.R` | Investigation A registration (hypotheses, delta, lag, Holm), empirical radii, six-policy replay and cost sensitivity, policy selection | `investigation_a_registration.md`, `docs/intervals_and_policy.md`; README intervals and Investigation A; protocol sections 4-7 | `tests/test_intervals_and_policies.R`, `tests/helpers.R`; reviews Sankeerth's PR (rolling origin, back-transformation, leakage) || [#3](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/3), [#8](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/8), [#9](https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT/pull/9) |

Shared: `README.md`, `decision_log.md`, `protocol.md`. All three approved the registration in issue #7 and approve the protocol before the `freeze` tag.

## Stage 3

Planned split (about one third each). The "Verification performed", "Commit/PR" and signature columns are filled in by each member after doing the work; nothing in them is pre-filled.

| Member | Technical work | Authored outputs | Reviews (teammate output) | Verification performed | Commit/PR |
|---|---|---|---|---|---|
| Manik Kashikar | Freeze verification, Stage 3 data access, final six-policy replay, frozen-policy vs baseline comparison, `issue_forecast.R` | `R/stage3/01_final_data.R`, `02_final_replay.R`, `03_policy_comparison.R`, `11_issue_forecast.R`, `issue_forecast.R`, `tests/test_stage3_data_and_replay.R`; `final_data_checks` / `preflight_checks.csv`, `final_decisions.csv`, `final_policy_costs.csv`, `frozen_policy_comparison.csv`, `final_policy_costs.png`; memo recommendation, cost sensitivity, Appendix A and D | Anvesh's `investigation_a_calibration.csv` (Holm p-values, n, practical-threshold classification) | | |
| Sankeerth Reddy Eadara | Final rolling-origin forecasts for both finalists, MAE/RMSE, model-based and frozen empirical intervals, Winkler scores, diagnostics | `R/stage3/04_final_forecasts.R`, `05_final_accuracy.R`, `06_interval_evaluation.R`, `07_final_diagnostics.R`, `tests/test_stage3_forecasts_and_intervals.R`; `final_forecasts.csv`, `final_accuracy.csv`, `final_horizon_accuracy.csv`, `final_interval_records.csv`, `final_interval_summary.csv`, `final_interval_by_horizon.csv`, forecast/accuracy/interval figures; memo accuracy and interval sections, Appendix B and C | Manik's `final_decisions.csv` and `issue_forecast.R` (re-derive one decision by hand, run the command) | | |
| Anvesh Sadam | Registered Investigation A (calibration tests, final descriptive check, figure), Quarto memo integration and rendering, reproduction coordination | `R/stage3/08_investigation_calibration.R`, `09_investigation_final.R`, `10_investigation_figure.R`, `tests/test_stage3_investigation.R`, `MSA_Memo.qmd`, `MSA_Memo.pdf`; `investigation_a_calibration.csv`, `investigation_a_final.csv`, `investigation_a_comparison.csv`, `investigation_a_bias.png`; memo Investigation A section, Appendix E and G | Sankeerth's `final_interval_summary.csv` and `final_horizon_accuracy.csv` (recompute one Winkler score and one horizon MAE) | | |

Shared: `run_stage3.R`, `README.md`, `decision_log.md`, `CONTRIBUTIONS.md`, memo sections 4 and Appendix F/H. Output reviews are recorded in `docs/stage3/output_reviews.md`; the clean-clone check in `docs/stage3/reproduction_verification.md`.

### Stage 3 signed acknowledgments

Each member signs only for themselves, after running their part and reading the memo.

| Member | I authored | I reviewed | I ran the code | I understand the implementation | Signature (typed name) | Date |
|---|---|---|---|---|---|---|
| Manik Kashikar | | | | | | |
| Sankeerth Reddy Eadara | | | | | | |
| Anvesh Sadam | | | | | | |
