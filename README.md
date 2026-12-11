# EAS 509 Project 2: Forecasting NSW clothing turnover for a shortfall decision

Team MSA (Manik Kashikar, Sankeerth Reddy Eadara, Anvesh Sadam), EAS 509 Statistical Learning and Data Mining II, University at Buffalo.

A merchandise planner at a NSW clothing chain forecasts statewide clothing turnover for the next three months at every month close and acts on the one-month-ahead forecast: if it falls below 1.02 times the same month last year, the planner cuts next month's open-to-buy budget by 10% and brings a promotion forward. Statewide turnover is used as a planning signal for the chain; it is not the chain's own sales. Stage 2 compares three forecasting models, builds two kinds of 90% interval for two finalists, replays six warning policies on calibration dates, and registers Investigation A (which horizons show meaningful bias?).

Key files: [`protocol.md`](protocol.md) (frozen protocol), [`investigation_a_registration.md`](investigation_a_registration.md), [`decision_log.md`](decision_log.md), [`CONTRIBUTIONS.md`](CONTRIBUTIONS.md).

## Stage 3 at a glance (Evaluate and Report)

**Team memo:** [`MSA_Memo.pdf`](MSA_Memo.pdf) (4-page memo + appendix), source [`MSA_Memo.qmd`](MSA_Memo.qmd).

**The two required commands** (run from the repository root after the setup in [Reproducing](#reproducing)):

```bash
quarto render MSA_Memo.qmd --to pdf          # renders MSA_Memo.pdf from the saved Stage 3 outputs
Rscript issue_forecast.R --origin 2017-06    # forecasts h = 1-3 and the planner's action at a supplied origin
```

`issue_forecast.R` accepts any origin from `2011-06` to `2018-12`, loads only turnover up to that month, refits both finalists with the frozen settings, prints the three dated forecasts with model-based and frozen empirical 90% intervals and thresholds, and applies the frozen Challenger / point rule at h = 1. It rejects malformed or unsupported origins with a message.

**Final evaluation (frozen protocol, scored once on 2026-12-10).** Freeze tag `freeze` → commit 1f6d517; Investigation A registration 4507b39 precedes it and the calibration run. Final block Jul 2017 - Dec 2018, 16 origins (Jun 2017 - Sep 2018), 96 point forecasts, 192 interval records, 16 one-month decisions.

| Model | Final MAE | Final RMSE | MAE h = 1 |
|---|---:|---:|---:|
| Seasonal naive | 18.62 | 20.93 | 19.28 |
| ARIMA on seasonal log growth | 14.06 | 19.15 | 15.31 |

| Finalist / interval (90%) | Covered | Mean width | Mean Winkler |
|---|---:|---:|---:|
| Seasonal naive, model-based | 48 / 48 | 80.9 | 80.9 |
| Seasonal naive, empirical | 48 / 48 | 104.8 | 104.8 |
| ARIMA, model-based | 47 / 48 | 97.7 | 98.8 |
| ARIMA, empirical | 42 / 48 | 65.8 | 88.3 |

Decision replay, N = 16, E = 5 shortfalls (costs in false-alarm units of AUD 60,000):

| Policy | Misses | False alarms | r = 1.25 | r = 2.5 | r = 5 |
|---|---:|---:|---:|---:|---:|
| Challenger / point (frozen) | 3 | 4 | 7.75 | 11.50 | 19.00 |
| Always flag (= both seasonal naive rules and challenger / lower) | 0 | 11 | 11.00 | 11.00 | 11.00 |
| Never flag | 5 | 0 | 6.25 | 12.50 | 25.00 |

The frozen rule cost 0.5 units (AUD 30,000) more than always flag at r = 2.5; in calibration it had been 6 units cheaper. **Recommendation:** keep the rule only as a monitored rule and open its review now; the proposed review trigger ([`docs/stage3/review_trigger.md`](docs/stage3/review_trigger.md)) is met on the final data.

**Investigation A.** Registered calibration tests (34 errors per horizon, Newey-West lag 2, Holm): mean errors +0.69, +1.39, +2.12 AUD million, Holm p = 1.000 at all three horizons, so no evidence of meaningful bias. Final descriptive check (16 errors per horizon, not tested): −2.89, −3.65, −5.24, i.e. the direction reversed to overforecasting, with h = 3 beyond the 4.0 threshold.

**Main limitation.** Only 16 final decisions; one extra miss changes a policy's cost by 2.5 units.

Stage 3 files: [`run_stage3.R`](run_stage3.R), [`issue_forecast.R`](issue_forecast.R), `R/stage3/`, `tests/test_stage3_*.R`, `outputs/stage3/` (tables, figures, `evaluation_manifest.txt`, `sessionInfo.txt`), `docs/stage3/` (rubric checklist, review trigger, reproduction record, output reviews, individual trace template). Stage 2 code and outputs are unchanged.

## Stage 1 continuity

The submitted report is [`MSA_Stage1.pdf`](MSA_Stage1.pdf) (unchanged). Stage 2 keeps its choices:

- Event: month t is a shortfall if Turnover(t) < 1.02 × Turnover(t − 12). Equality is not a shortfall. The threshold is known at the origin.
- Costs: miss AUD 150,000, false alarm AUD 60,000, ratio r = 2.5; sensitivity at 1.25 and 5. Cost = r × misses + false alarms, in false-alarm units.
- Primary metric: MAE in AUD millions.
- Structure: PCA on 28 annual profiles (1983-2010) divided by their annual mean. PC1 34.1%, PC2 21.8%. Dropping 1983-1989 changed the loadings (|cos| 0.76, 0.77); dropping 2001-2007 did not (0.99, 0.98), so neither component was stable under our 0.90 rule.
- Consequence: model z(t) = log Turnover(t) − log Turnover(t − 12) (year-over-year log growth) rather than fixed month effects. A shortfall is z(t) < log 1.02 = 0.0198.

`Rscript run_stage2.R selection` reproduces all of these numbers from the data (`outputs/tables/stage1_*.csv`, `outputs/figures/annual_profiles.png`, `outputs/figures/pca_stability.png`), including the Dec 2009 seasonal-naive hand check (Jan 2010: forecast 360.8, actual 317.2, error −43.6, threshold 368.016, shortfall). On the Stage 2 initial training block (Apr 1983 to Jun 2011) there are 123 events in 339 eligible months (36.3%); the Stage 1 figure of 120 / 333 (36.0%) is unchanged.

## Data

`tsibbledata::aus_retail`, New South Wales, Clothing retailing, Series ID A3349399C, monthly turnover in AUD millions, ABS 8501.0 table 11, Apr 1982 to Dec 2018 (441 months, no gaps or duplicates). `data/nsw_clothing_retail.csv` holds this one series, copied from the course CSV of `aus_retail`. We assume each value is available when its month closes; real ABS release dates are later, so this is a simplification.

`load_series()` in `R/01_prepare_data.R` removes every month after the requested cutoff before returning data and refuses any cutoff after Jun 2017, so no Stage 2 code can read final-block turnover. The selection phase uses data to Jun 2014 only.

## Evaluation design

| Block | Dates | Months | Eligible origins (h = 1-3) |
|---|---|---:|---:|
| Initial training | Apr 1982 - Jun 2011 | 351 | |
| Selection | Jul 2011 - Jun 2014 | 36 | 34 (Jun 2011 - Mar 2014) |
| Calibration | Jul 2014 - Jun 2017 | 36 | 34 (Jun 2014 - Mar 2017) |
| Final (opened in Stage 3) | Jul 2017 - Dec 2018 | 18 | 16 (Jun 2017 - Sep 2018) |

An origin counts only if all three targets fall inside the block. These dates come from the Stage 2 assignment and replace the preliminary Stage 1 split (training to Dec 2010, 24-month calibration). The 24-month calibration block would have given 22 origins, fewer than the 30 Investigation A needs. See `decision_log.md`.

## Forecasting models

All three are refitted at every origin on an expanding window (Apr 1982 to the origin) and forecast h = 1, 2, 3.

| Model | Specification |
|---|---|
| Seasonal naive (benchmark) | Forecast = Turnover(o + h − 12); 90% intervals from `forecast::snaive` |
| ARIMA on seasonal log growth | `auto.arima` on z(t), frequency 12, d ≤ 1, D = 0 (z is already seasonally differenced), P, Q ≤ 2, AICc |
| ETS on seasonal log growth | `ets` on z(t), additive components only (z can be negative), damping chosen by AICc |

Challenger forecasts are converted back with Turnover(o + h − 12) × exp(ẑ), which is the conditional median of turnover; interval endpoints are converted the same way. All errors are in AUD millions, signed error = actual − forecast.

### Selection results (306 records, 34 origins × 3 horizons × 3 models)

| Model | MAE h=1 | RMSE h=1 | MAE h=2 | RMSE h=2 | MAE h=3 | RMSE h=3 | Pooled MAE | Pooled RMSE |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Seasonal naive | 37.48 | 45.17 | 37.80 | 45.39 | 38.44 | 45.90 | 37.91 | 45.48 |
| ARIMA on log growth | **12.76** | 14.99 | 14.11 | 17.07 | 15.56 | 18.80 | 14.14 | 17.02 |
| ETS on log growth | 15.28 | 18.60 | 18.44 | 21.93 | 20.16 | 24.06 | 17.96 | 21.65 |

The challenger is the ARIMA model (lowest h = 1 MAE, our predeclared rule). It also wins on every other horizon and on RMSE, so the choice does not depend on the convention. Finalists: seasonal naive and ARIMA on seasonal log growth.

Seasonal naive does poorly here because turnover in the selection months was on average about 9% above the same month a year earlier, and repeating last year's value misses all of that growth. Only 7 of the 36 selection months (19.4%) were shortfalls.

### Diagnostic

`outputs/figures/forecast_error_acf.png` shows the ACF of the challenger's out-of-sample selection errors by horizon (n = 34 each). At h = 1 no lag is outside ±0.34. At h = 2 and h = 3 the lag-1 autocorrelation is 0.47 and 0.54, which is expected because forecasts from neighbouring origins overlap in their targets; this is why Investigation A uses Newey-West errors with lag 2. A Ljung-Box test on in-sample residuals of the Mar 2014 fit gives p = 0.31 (lag 12) and 0.54 (lag 24), so the model leaves little autocorrelation in z. Two limits: the residual test is in-sample, and 34 errors cannot detect weak dependence. The fitted ARIMA orders changed across origins (see `outputs/tables/model_specifications.csv`), so the challenger is a procedure rather than one fixed model.

The selection errors also lean positive (mean 5.5, 8.0 and 9.8 AUD million at h = 1, 2, 3): the challenger tended to underforecast. This is what Investigation A will test on calibration data.

## Prediction intervals and decision replay

Both finalists get a model-based 90% interval (from the fitted model at each origin) and an empirical 90% interval (point ± q, with q the k-th smallest of n calibration absolute errors, k = ceiling(0.9(n + 1)); n = 34 gives k = 32). Six radii, one per finalist and horizon, no pooling.

The replay uses one decision per calibration origin at h = 1 (N = 34) and six policies: seasonal naive point and lower bound, challenger point and lower bound, always flag, never flag. Bound policies use the model-based lower endpoint (fixed before the replay, because empirical radii are estimated from outcomes that earlier calibration decisions could not have seen). Seasonal naive point forecast equals last year's value, which is always below 1.02 × that value, so the seasonal naive point policy flags every month and behaves exactly like always flag. Its lower bound is below its point, so it also always flags. The three identical rows are kept.

Policy choice: lowest cost at r = 2.5, then fewer misses, then the simpler policy (constant, then seasonal naive, then challenger), then the fixed table order.

Calibration results (radii, N, E, misses, false alarms, costs, selected policy) are produced by `Rscript run_stage2.R calibration`, which only runs after `investigation_a_registration.md` is committed. They are then copied into `protocol.md`.

### Calibration results (frozen, run after registration commit 4507b39)

| Finalist | h = 1 | h = 2 | h = 3 |
|---|---:|---:|---:|
| ARIMA on seasonal log growth, empirical radius q | 34.04 | 32.86 | 31.80 |
| Seasonal naive, empirical radius q | 52.40 | 52.40 | 52.40 |

n = 34, k = 32 for every radius (AUD million).

Replay at h = 1: N = 34 decisions, E = 11 shortfalls.

| Policy | Misses | False alarms | Cost r = 1.25 | Cost r = 2.5 | Cost r = 5 |
|---|---:|---:|---:|---:|---:|
| Challenger / point | 6 | 2 | 9.50 | 17.00 | 32.00 |
| Always flag (= SN point, SN lower, challenger lower) | 0 | 23 | 23.00 | 23.00 | 23.00 |
| Never flag | 11 | 0 | 13.75 | 27.50 | 55.00 |

Selected policy: **Challenger / point** (lowest cost at r = 2.5). At r = 5 always flag would be cheaper. Full table: `protocol.md` section 7.

## Investigation A

Question: at which horizons does the challenger show meaningful bias? Three two-sided hypotheses, mean signed error = 0 at h = 1, 2, 3, each tested on 34 calibration errors (minimum 30). Newey-West standard error with lag 2, no prewhitening, finite-sample adjustment, t with 33 df, Holm adjustment at familywise alpha 0.05. Practically important bias: |mean| ≥ 4.0 AUD million. Full registration: [`investigation_a_registration.md`](investigation_a_registration.md). A selection-only illustration of the procedure is in `outputs/tables/investigation_a_selection_illustration.csv`. Stage 3 describes the final-block bias (16 errors per horizon).

## Reproducing

Software used for the Stage 3 run: R 4.3.3 with `forecast` 9.0.2, `sandwich` 3.1-3, `lmtest` 0.9-40, `knitr`, `rmarkdown`; Quarto 1.11.9 with XeLaTeX (`outputs/stage3/sessionInfo.txt`). The frozen Stage 2 run used R 4.6.1 with the same three package versions (`outputs/sessionInfo.txt`); `Rscript run_stage3.R envcheck` shows the two setups give the same fitted ARIMA orders and forecasts to within 0.00001 AUD million.

```r
install.packages(c("forecast", "sandwich", "lmtest", "knitr", "rmarkdown"))
```

Quarto: <https://quarto.org/docs/get-started/> (a LaTeX engine is needed for PDF; `quarto install tinytex` provides one). The data are in the repository (`data/nsw_clothing_retail.csv`); no credentials or other files are needed.

### Stage 3 (from the repository root)

```bash
Rscript run_stage3.R preflight              # freeze, settings and calendar checks; reads no final turnover
Rscript run_stage3.R evaluate               # the one-time final evaluation (refuses to overwrite saved results)
Rscript run_stage3.R evaluate --reproduce   # re-run it into outputs/stage3/reproduction/ and compare (~8 min)
Rscript run_stage3.R investigation          # registered Investigation A tests + final descriptive check
Rscript run_stage3.R figures                # redraw figures from saved tables
Rscript run_stage3.R verify                 # Stage 2 + Stage 3 tests -> outputs/stage3/tables/verification_results.csv
Rscript run_stage3.R envcheck               # optional (~15 min): recompute frozen calibration forecasts in your setup
quarto render MSA_Memo.qmd --to pdf         # memo + appendix (uses saved outputs only)
Rscript issue_forecast.R --origin 2017-06   # forecast and action at a supplied origin
```

The saved results in `outputs/stage3/` are committed, so the two required commands work from a clean clone without re-running the evaluation. Clean-clone verification record: [`docs/stage3/reproduction_verification.md`](docs/stage3/reproduction_verification.md).

### Stage 2

```bash
Rscript run_stage2.R selection      # about 7 minutes; data to Jun 2014
Rscript run_stage2.R registration   # feasibility counts; checks the registration commit
Rscript run_stage2.R calibration    # locked until the registration is committed
Rscript run_stage2.R verify         # tests -> outputs/tables/test_results.csv
Rscript run_stage2.R protocol       # numbers for protocol.md -> outputs/protocol_numbers.md
```

```
R/            Stage 2: config, data guard, Stage 1 structure, models, rolling origin, metrics,
              diagnostics, registration, empirical intervals, replay, Investigation A
R/stage3/     Stage 3: final data access and freeze checks, final forecasts, accuracy, intervals,
              replay, policy comparison, investigation, figures, issue_forecast
tests/        Stage 2 tests and tests/test_stage3_*.R
outputs/      Stage 2 tables/figures (unchanged); outputs/stage3/ for all final results
docs/         Stage 2 notes; docs/stage3/ for Stage 3 records
```

## Limitations

Stage 3: the final block has only 16 one-month decisions and 16 errors per horizon from overlapping forecast paths, so policy and interval comparisons are fragile; the costs are planning assumptions and the frozen rule's ranking flips near r = 2.33. Stage 2 notes:

- Month-close availability is assumed; actual ABS releases come later.
- Costs are planning assumptions, not measured losses.
- Selection covers a single three-year growth period, so the challenger's advantage may be partly period-specific.
- 34 calibration decisions is a small sample for choosing a policy; a one-decision change moves costs by 1 to 2.5 units.

Open question: does the challenger's lower forecast error turn into fewer costly warnings once misses cost 2.5 times as much as false alarms, given that its selection forecasts ran low on average?

## Team and submission

Contributions, output authorship and reviews: [`CONTRIBUTIONS.md`](CONTRIBUTIONS.md), [`docs/stage3/output_reviews.md`](docs/stage3/output_reviews.md). Requirement-by-requirement status: [`docs/stage3/rubric_checklist.md`](docs/stage3/rubric_checklist.md). Individual traces are prepared and submitted by each student (template: [`docs/stage3/individual_trace_template.md`](docs/stage3/individual_trace_template.md)). The repository must be private with instructor access for the final submission.

## References

- Australian retail trade turnover, `tsibbledata::aus_retail`: https://tsibbledata.tidyverts.org/reference/aus_retail.html
- `p.adjust` (Holm): https://stat.ethz.ch/R-manual/R-devel/library/stats/html/p.adjust.html
- `sandwich::NeweyWest`: https://sandwich.r-forge.r-project.org/reference/NeweyWest.html
- Hyndman, R. J., et al. `forecast` package (`snaive`, `auto.arima`, `ets`): https://pkg.robjhyndman.com/forecast/
