# Stage 3 rubric checklist (40 points)

## Final evaluation (8)

| Requirement | Status | Evidence | File |
|---|---|---|---|
| Final block scored once under the frozen settings | Complete | preflight 67/67; manifest shows one run (10 Dec 2026, 00:38-00:46 UTC); `evaluate` refuses to overwrite | `outputs/stage3/evaluation_manifest.txt`, `preflight_checks.csv` | Each of us reproduces with `--reproduce`
| Two finalists, 16 origins, 3 horizons, 96 forecasts | Complete | tests "two finalists, 48 forecasts each" and "16 dated errors per model-horizon" | `outputs/stage3/tables/final_forecasts.csv`
| Final MAE and RMSE (pooled and by horizon) | Complete | Table 2, Table B1 | `final_accuracy.csv`, `final_horizon_accuracy.csv`
| Four finalist-interval combinations: covered/total, mean width, mean Winkler | Complete | Table 3, Table C2; 192 records | `final_interval_summary.csv`, `final_interval_by_horizon.csv`, `final_interval_records.csv`
| Six-policy final replay with the frozen policy unchanged; N and E | Complete | N = 16, E = 5; Table 1, Tables D1-D2 | `final_decisions.csv`, `final_policy_costs.csv`
| Costs at r = 1.25, 2.5, 5 and comparison with the baseline | Complete | frozen policy 11.5 vs always flag 11.0 at r = 2.5 (−AUD 30,000) | `frozen_policy_comparison.csv`, `final_policy_rankings.csv`
| Cost sensitivity and limitations | Complete | memo section 4; break-even r ≈ 2.33 | `MSA_Memo.pdf`

## Investigation (16)

| Requirement | Status | Evidence | File |
|---|---|---|---|
| Route fixed in advance | Complete | registration commit 4507b39 is an ancestor of the freeze and of the first calibration-output commit c62b1c3; the file has not changed since | `investigation_a_registration.md`, `preflight_checks.csv`
| Big enough calibration sample | Complete | 34 errors per hypothesis (minimum 30) | `investigation_a_calibration.csv`
| Correct method (NW lag 2, no prewhitening, adjust, df 33, Holm, alpha 0.05, delta 4.0) | Complete | Stage 2 function reused; NW SE and Holm checked by hand in the tests | `R/stage3/08_investigation_calibration.R`, `tests/test_stage3_investigation.R`
| Raw and Holm p-values, effects, 95% CIs, conclusions | Complete | Table 4, Tables E1-E2 | `investigation_a_calibration.csv`
| Final-date check (direction and size at every horizon) | Complete | 16 per horizon, descriptive only, no p-values; direction reversed | `investigation_a_final.csv`, `investigation_a_comparison.csv`
| Main figure | Complete | Figure 1 | `outputs/stage3/figures/investigation_a_bias.png`
| Interpretation for the planner, with a limitation | Complete | memo section 3, Appendix E | `MSA_Memo.pdf`

## Reproducibility and handoff (10)

| Requirement | Status | Evidence | File |
|---|---|---|---|
| Quarto source, R code, data, software versions | Complete | | `MSA_Memo.qmd`, `R/`, `data/`, `outputs/stage3/sessionInfo.txt` | |
| Saved forecasts, actions and investigation output with identifying fields | Complete | tests "required identifying fields present" | `outputs/stage3/tables/` 
| Memo render command works | Complete (development environment) | rendered 10 Dec 2026 with Quarto 1.11.9 | `MSA_Memo.pdf` | Confirm in a clean clone |
| Forecast/action command works | Complete (development environment) | `Rscript issue_forecast.R --origin 2017-06` matches the saved record; information-isolation test passes | `issue_forecast.R` | Confirm in a clean clone |
| Clean-clone reproduction by a teammate | Not verified | | `docs/stage3/reproduction_verification.md` | A teammate runs it and signs |
| Teammate verifies an output; authors and reviewers named | Incomplete | reviews assigned, results not recorded yet | `docs/stage3/output_reviews.md`, `CONTRIBUTIONS.md` | Each of us records our review |
| Signed contributions | Incomplete | table ready, not signed | `CONTRIBUTIONS.md` | Each of us signs our own row |

## Communication and log (6)

| Requirement | Status | Evidence | File | Still to do |
|---|---|---|---|---|
| Clear recommendation at the start of the memo | Complete | memo page 1 | `MSA_Memo.pdf` | All three of us agree on the wording |
| Explicit review trigger | Complete | written before the final block was opened | `docs/stage3/review_trigger.md`, memo page 1 | |
| Four reasoned decision-log entries | Complete (team to confirm) | five Stage 3 entries | `decision_log.md` | Confirm during PR review |
| Memo ≤ 4 pages, appendix in the same PDF | Complete | memo ends on page 4; appendix starts on page 5 | `MSA_Memo.pdf` | Re-check after any edit |

