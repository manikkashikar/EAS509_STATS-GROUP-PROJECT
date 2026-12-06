# Stage 2 rubric checklist

Status as of 2026-12-06, after the registration commit (4507b39) and the calibration run. Grades are decided by the instructor; this list only points to evidence.

## A. Forecast methodology (20)

| Requirement | Status | Evidence / file | Remaining action |
|---|---|---|---|
| Three models: seasonal naive, ARIMA, ETS | Complete | `R/03_seasonal_naive.R`, `R/05_challenger_models.R` | |
| Seasonal period 12 | Complete | `CONFIG$frequency`; `as_monthly_ts()` | |
| Stage 1 log-difference consequence kept | Complete | z(t) in `seasonal_log_growth()`; D = 0 test | |
| Forecasts and errors in AUD millions | Complete | `reconstruct_turnover()`; `selection_forecasts.csv` | |
| Correct split, 34 selection origins, 3 horizons | Complete | `data_checks.csv`; tests | |
| Same origins/horizons for every model | Complete | test "identical origin/target/horizon sets" | |
| Predeclared MAE convention (h = 1) | Complete | `CONFIG$selection_metric`; decision log | |
| MAE and RMSE by horizon + pooled | Complete | `selection_metrics.csv`, `selection_metrics_pooled.csv`, `model_comparison.png` | |
| Challenger from selection data only | Complete | `selected_challenger.csv` (ARIMA) | |
| Diagnostic | Complete | `forecast_error_acf.png`, `challenger_ljung_box.csv` | |
| Update rule documented | Complete | protocol section 3 | |
| No future data | Complete | `load_series()` guard, `assert_history_ends_by()`, tests | |

## B. Intervals and replay (10)

| Requirement | Status | Evidence / file | Remaining action |
|---|---|---|---|
| Model-based 90% for both finalists | Complete | `calibration_forecasts.csv`, `prediction_intervals.png` | |
| Empirical 90%, k-th order statistic, n stated, ≥ 20 | Complete | `empirical_radii.csv` (n = 34, k = 32) | |
| Six horizon-specific radii | Complete | `empirical_radii.csv`; protocol section 7 | |
| Bound method fixed before replay; lower endpoint | Complete | `CONFIG$replay_interval`; decision log | |
| Six policies, h = 1, N = 34, N and E | Complete | `calibration_decisions.csv`; protocol section 7 | |
| Cost at r/2, r, 2r; constant identities | Complete | `calibration_policy_costs.csv`, `policy_cost_comparison.png`; tests | |
| Seasonal naive duplicate rows kept | Implemented, tested | tests | |
| Policy selected with predeclared tie-break | Complete | `selected_policy.csv`; protocol section 7 | Record in decision log (Manik, cycle 3) |
| Complete `protocol.md` | Complete, awaiting approvals | `protocol.md` sections 6-7 | Three approvals in section 9 |
| Commit tagged `freeze` | Not done | | Tag after approval, by Dec 7 11:59 p.m. |

## C. Team video (12)

| Requirement | Status | Evidence / file | Remaining action |
|---|---|---|---|
| Script with dated decision, model comparison, structure check, feasibility count, open question | Complete | `docs/stage2_video_script.md` | |
| Each member explains a teammate's choice | Complete in script | script | Record |
| 6-8 minutes, permitted host, link opens | Not verified | | Record/upload; note submission status in the script file |

## D. Investigation A (design, graded in Stage 3)

| Requirement | Status | Evidence / file | Remaining action |
|---|---|---|---|
| Challenger from selection only; three hypotheses; signed error; units | Complete | `investigation_a_registration.md` | |
| Familywise alpha, Holm, delta = 4.0, NW lag 2 | Complete (approved by all three, issue #7) | registration file | |
| 34 expected errors per horizon (≥ 30) | Complete | `investigation_feasibility.csv` | |
| Registration committed before calibration errors | Complete | commit 4507b39 (2026-12-06 16:58 ET), merged in PR #8 before the calibration run | |
| Planned table/figure, limitations, consequence | Complete | registration sections 18-22 | |
| No final-period analysis | Complete | guard; no final phase | |

Tests: `Rscript run_stage2.R verify` -> `outputs/tables/test_results.csv`.
