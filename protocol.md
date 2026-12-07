# Stage 2 freeze protocol

Project: Forecasting NSW clothing turnover for a shortfall decision (EAS 509 Project 2)
Team: MSA (Manik Kashikar, Sankeerth Reddy Eadara, Anvesh Sadam)
Course: EAS 509 Statistical Learning and Data Mining II, Fall 2026
Protocol version: 1.0
Freeze date: 2026-12-06 (commit tagged `freeze`)

Everything below is fixed for Stage 3.

## 1. Data and information rules

- Source: `tsibbledata::aus_retail` (ABS 8501.0, table 11), https://tsibbledata.tidyverts.org/reference/aus_retail.html
- Series: New South Wales, Clothing retailing, Series ID A3349399C, monthly turnover in AUD millions.
- Information rule: each month's value is treated as available when that month closes. At origin o only months ≤ o are used. This is an assumption; real release dates are later.
- Blocks: initial training Apr 1982 - Jun 2011 (351 months); selection Jul 2011 - Jun 2014 (36); calibration Jul 2014 - Jun 2017 (36); final Jul 2017 - Dec 2018 (18).
- Eligibility: an origin counts only if all three targets (o + 1, o + 2, o + 3) fall inside the block; the first origin is the month before the block starts.
- Origins: selection 34 (Jun 2011 - Mar 2014), calibration 34 (Jun 2014 - Mar 2017), final 16 (Jun 2017 - Sep 2018).
- Horizons: 1, 2, 3 months. Action lead: 1 month. Final replay: 16 decisions.
- Split change from Stage 1: the Stage 1 report used a preliminary split (training to Dec 2010, selection 2011-2013, calibration 2014-2015). Stage 2 uses the assignment's dates above instead; the 24-month calibration block would give only 22 origins, fewer than the 30 Investigation A needs. No turnover after Dec 2010 was used in Stage 1, and no model was fitted on the old split (see `decision_log.md`).

## 2. Business decision

- Shortfall: Turnover(t) < 1.02 × Turnover(t − 12) (strict; equality is not a shortfall).
- Action on a flag: cut next month's open-to-buy budget by 10% and bring a planned promotion forward.
- Miss: AUD 150,000 (5% of AUD 15M stock left over, 20% markdown). False alarm: AUD 60,000 (AUD 40,000 lost margin + AUD 20,000 early promotion).
- Primary ratio r = 2.5; sensitivity r = 1.25 and r = 5. Cost = r × misses + false alarms (false-alarm units); AUD cost = 150,000 × misses + 60,000 × false alarms.

## 3. Forecast methodology

- Benchmark (finalist 1): seasonal naive, Forecast(o + h) = Turnover(o + h − 12), `forecast::snaive`.
- Challenger (finalist 2): ARIMA on seasonal log growth (`arima_logdiff`), selected on selection data.
- Selection rule: lowest MAE at h = 1 (AUD millions) among the two non-benchmark candidates. Selection MAE h = 1: ARIMA 12.76, ETS 15.28, seasonal naive 37.48.
- Challenger specification: z(t) = log Turnover(t) − log Turnover(t − 12); `forecast::auto.arima(z, d = NA, max.d = 1, D = 0, max.D = 0, seasonal = TRUE, max.p = 5, max.q = 5, max.P = 2, max.Q = 2, ic = "aicc", stepwise = TRUE, approximation = FALSE, allowdrift = TRUE, allowmean = TRUE)`, frequency 12. The seasonal difference is applied once, when building z.
- Reconstruction: Forecast(o + h) = Turnover(o + h − 12) × exp(ẑ(o + h)); this is the conditional median. Interval endpoints are converted the same way.
- Update rule: expanding window from Apr 1982; at every origin the order is re-selected and the model refitted on months ≤ o.
- Fitting failures: a failure stops the run with the model and origin named; no origin is silently skipped. None occurred in selection.
- Software: R 4.6.1, forecast 9.0.2, sandwich 3.1-3, lmtest 0.9-40 (full session in `outputs/sessionInfo.txt`). Code: `R/03_seasonal_naive.R`, `R/05_challenger_models.R`, `R/06_rolling_origin.R`.

## 4. Prediction intervals

- Model-based 90%: from the fitted model at each origin (`level = 90`). Seasonal naive: `snaive` interval on the turnover scale. Challenger: 90% interval for z, endpoints converted with Turnover(o + h − 12) × exp(·). No truncation or other support constraint.
- Empirical 90%: for each finalist and horizon, sort the n calibration absolute errors |actual − forecast| and take the k-th smallest, k = ceiling(0.90 × (n + 1)); interval = point ± q. With n = 34, k = 32. Six horizon-specific radii, no pooling. Code: `R/10_empirical_intervals.R`.
- Radii for Stage 3: the six numbers in section 7, unchanged.

## 5. Operational policy rules

| Policy | Flag when |
|---|---|
| Seasonal naive / point | seasonal naive point < threshold |
| Seasonal naive / lower | seasonal naive model-based lower 90% < threshold |
| Challenger / point | challenger point < threshold |
| Challenger / lower | challenger model-based lower 90% < threshold |
| Always flag | every month |
| Never flag | never |

- Bound policies use the model-based lower endpoint in both replays (chosen before the calibration replay).
- One decision per eligible origin at h = 1.
- Selection rule: lowest cost at r = 2.5; ties broken by fewer misses, then the simpler policy (always flag, never flag, seasonal naive point, seasonal naive lower, challenger point, challenger lower), then that fixed order.
- Seasonal naive / point is identical to always flag by construction (last year's value is always below 1.02 × itself). Rows are kept.
- The selected policy is applied unchanged to the 16 final decisions. A different policy suggested by final results would be reported only as a proposal for later data.

## 6. Investigation A

- Registration: `investigation_a_registration.md`, commit `4507b39d8900200294511037fc97e2e6aae9790a` (from `git log -- investigation_a_registration.md`).
- Hypotheses: mean signed error of the challenger = 0 at h = 1, 2, 3 (two-sided).
- Signed error: actual − forecast, AUD millions.
- Familywise alpha 0.05, Holm adjustment.
- Practical bias threshold: 4.0 AUD million.
- Test: `lm(error ~ 1)` on errors ordered by origin; `sandwich::NeweyWest(lag = 2, prewhite = FALSE, adjust = TRUE)`; `lmtest::coeftest(df = n − 1)`.
- Sample size: 34 calibration errors per hypothesis expected (minimum 30); realised counts in section 7.
- Output: table of n, mean, direction, NW SE, raw p, Holm p, practical importance, conclusion; figure of means with 95% intervals and ±4.0 lines (`R/12_investigation_a.R`).
- Stage 3: run the same table on final-block challenger errors (16 per horizon) and describe direction and size at each horizon, whether or not any calibration test was significant.

## 7. Calibration results (frozen)

### Empirical 90% radii (frozen for Stage 3)

| Model | Horizon | n | k | q (AUD million) |
|---|---:|---:|---:|---:|
| ARIMA on seasonal log growth | 1 | 34 | 32 | 34.04 |
| ARIMA on seasonal log growth | 2 | 34 | 32 | 32.86 |
| ARIMA on seasonal log growth | 3 | 34 | 32 | 31.80 |
| Seasonal naive | 1 | 34 | 32 | 52.40 |
| Seasonal naive | 2 | 34 | 32 | 52.40 |
| Seasonal naive | 3 | 34 | 32 | 52.40 |

### Calibration replay (N = 34 decisions, E = 11 shortfalls)

| Policy | Misses | False alarms | Cost r = 1.25 | Cost r = 2.5 | Cost r = 5 | AUD at r = 2.5 |
|---|---:|---:|---:|---:|---:|---:|
| Seasonal naive / point | 0 | 23 | 23.00 | 23.00 | 23.00 | 1,380,000 |
| Seasonal naive / lower | 0 | 23 | 23.00 | 23.00 | 23.00 | 1,380,000 |
| Challenger / point | 6 | 2 | 9.50 | 17.00 | 32.00 | 1,020,000 |
| Challenger / lower | 0 | 23 | 23.00 | 23.00 | 23.00 | 1,380,000 |
| Always flag | 0 | 23 | 23.00 | 23.00 | 23.00 | 1,380,000 |
| Never flag | 11 | 0 | 13.75 | 27.50 | 55.00 | 1,650,000 |

Selected policy: **Challenger / point** (misses 6, false alarms 2, cost 17.00 at r = 2.5; tied at r = 2.5: Challenger / point; best at r = 1.25: Challenger / point; best at r = 5: Always flag).

Investigation A realised calibration errors per horizon: h = 1: 34, h = 2: 34, h = 3: 34 (minimum 30).
Registration commit: 4507b39d8900200294511037fc97e2e6aae9790a 2026-12-06T16:58:19-05:00

## 8. Reproducibility and safeguards

- Commands: `Rscript run_stage2.R selection`, `registration`, `calibration`, `verify`, `protocol` (see README).
- Outputs: `outputs/tables/`, `outputs/figures/`, `outputs/sessionInfo.txt`, `outputs/tables/test_results.csv`.
- Safeguards: `load_series()` refuses any cutoff after Jun 2017 and drops later rows before returning; the selection phase uses data to Jun 2014; every model call checks that its history ends at the origin; the calibration phase refuses to run until the registration is committed; there is no final-evaluation phase in Stage 2 code.
- Stage 3 procedure: raise the cutoff to Dec 2018 in a Stage 3 commit after the `freeze` tag; generate final forecasts for both finalists at the 16 origins with the frozen settings; apply the frozen policy and the six frozen radii once; run the six-row table and Investigation A on final dates.
- Post-freeze changes: none to the series, event rule, costs, models, settings, radii, policy or Investigation A. Any correction is a new commit after `freeze`, explained in `decision_log.md`.

## 9. Team approval

This protocol was reviewed and approved by all three team members (Manik Kashikar, Sankeerth Reddy Eadara, Anvesh Sadam) through GitHub pull request reviews before the `freeze` tag.
