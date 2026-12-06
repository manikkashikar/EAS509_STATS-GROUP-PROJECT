# Decision log

## Stage 1 decisions (inherited)

The repository did not contain a Stage 1 `decision_log.md`; the only Stage 1 file is `MSA_Stage1.pdf`. The inherited decisions below are taken from that report (submitted by Nov 24, 2026). We do not assign them new dates.

- Threshold and costs: shortfall if turnover < 1.02 × same month last year; miss AUD 150,000, false alarm AUD 60,000, r = 2.5. (Report sections 2-3.)
- Split: preliminary split training Apr 1982 - Dec 2010, selection 2011-2013, calibration 2014-2015, test 2016-2018. Replaced in Stage 2, see below. (Section 4.)
- Model: seasonal difference of log turnover, because the PCA loadings did not survive dropping 1983-1989. Primary metric MAE. (Sections 3, 7.)
- Investigation: not chosen in Stage 1; chosen in Stage 2 (Investigation A).

## Stage 2 decisions

### Use the assignment's Stage 2 study dates

Date: 2026-12-03

Decision: Training Apr 1982 - Jun 2011, selection Jul 2011 - Jun 2014, calibration Jul 2014 - Jun 2017, final Jul 2017 - Dec 2018.

Alternative considered: keep the Stage 1 split (selection 2011-2013, calibration 2014-2015, test 2016-2018).

Evidence: the Stage 2 instructions give these retail dates explicitly (34 / 34 / 16 origins). The Stage 1 calibration block of 24 months would give only 22 eligible origins, below the 30 errors per hypothesis Investigation A needs.

Reason: compliance with the assignment; not chosen from results. No turnover after Dec 2010 was used in Stage 1, and no model was fitted on the old split.

What would change our mind: nothing; the dates are fixed by the assignment.

### Three candidate models, all on the same origins

Date: 2026-12-03 (before the selection run)

Decision: seasonal naive; ARIMA on z(t) = log y(t) − log y(t − 12) via `auto.arima` (d ≤ 1, D = 0, P, Q ≤ 2, AICc); ETS on z(t) with additive components only.

Alternative considered: calendar regression with fixed month effects as the third model; ARIMA on log y with D = 1.

Evidence: Stage 1 PCA stability check showed the seasonal shape changed after the 1980s, which argues against fixed month effects. z(t) can be negative, so multiplicative ETS components are invalid.

Reason: both challengers follow the Stage 1 modelling consequence. Modelling z directly makes the back-transformation explicit; setting D = 0 prevents a second seasonal difference.

What would change our mind: a fitting failure at some origin, or a diagnostic showing seasonal structure left in the errors.

### Seasonal log difference and point-forecast convention

Date: 2026-12-03 (before the selection run)

Decision: forecast z, convert with y(o + h − 12) × exp(ẑ). This is the conditional median of turnover. Intervals are converted the same way.

Alternative considered: bias-adjusted mean exp(ẑ + σ²/2).

Evidence: MAE is minimised by the median; the adjustment would add a small amount to every forecast.

Reason: matches the MAE metric. Investigation A then tests the bias of exactly this median forecast, which is what the planner sees.

What would change our mind: a requirement to report mean forecasts.

### Primary MAE convention

Date: 2026-12-03 (fixed in `R/config.R` before the selection run)

Decision: challenger = lowest MAE at h = 1 on selection data.

Alternative considered: MAE pooled over h = 1-3.

Evidence: the planner acts only on h = 1.

Reason: the metric should measure the forecast that drives the decision.

What would change our mind: a planner who also acted at longer leads.

### Expanding-window update

Date: 2026-12-03 (before the selection run)

Decision: refit every model at every origin on all data from Apr 1982 to the origin; re-select ARIMA orders and ETS components each time.

Alternative considered: fixed-length rolling window; fitting once at the start of the block.

Evidence: 29+ years of history; Stage 1 found change in the 1980s but no break around 2000.

Reason: uses all released information, same for every model.

What would change our mind: evidence that old data hurt recent forecasts (a rolling window would be a Stage 3 proposal, not a change to the frozen rule).

### Selected challenger

Date: 2026-12-03 (after the selection run)

Decision: ARIMA on seasonal log growth.

Alternative considered: ETS on seasonal log growth.

Evidence: selection MAE h = 1: ARIMA 12.76, ETS 15.28, seasonal naive 37.48 AUD million. ARIMA is also lower at h = 2, 3 and on RMSE (`outputs/tables/selection_metrics.csv`).

Reason: predeclared rule.

What would change our mind: nothing in Stage 2; the choice is frozen.

### Investigation A hypotheses

Date: 2026-12-03 (after challenger selection; before any calibration forecast)

Decision: three two-sided hypotheses, mean signed error (actual − forecast) = 0 at h = 1, 2, 3, familywise alpha 0.05, Holm.

Alternative considered: one pooled test across horizons; one-sided tests for underforecasting.

Evidence: selection-only errors leaned positive, but the direction could differ in calibration.

Reason: the question is which horizons are biased, so one test per horizon; two-sided because either direction matters (underforecasting gives false alarms, overforecasting gives misses).

What would change our mind: nothing after registration.

### Practical bias threshold

Date: 2026-12-03 (approved by Manik Kashikar before any calibration forecast; Sankeerth and Anvesh to confirm in the registration file)

Decision: delta = 4.0 AUD million.

Alternative considered: 7.0 (full 2% flag margin) and 2.0 (0.5% of turnover).

Evidence: selection mean turnover 393.3 AUD million; average gap between last year's value and the flag line 7.1-7.2 AUD million; challenger selection MAE at h = 1 12.8.

Reason: a persistent bias of about 1% of turnover moves the forecast more than halfway to the flag line, enough to change borderline decisions.

What would change our mind: nothing after registration.

### Newey-West lag

Date: 2026-12-03 (drafted; confirmed by the team in the registration)

Decision: lag 2 origins, no prewhitening, finite-sample adjustment, t with n − 1 df.

Alternative considered: lag 3; block bootstrap.

Evidence: selection-error ACF of the challenger: lag 1 = 0.09, 0.47, 0.54 and lag 2 = 0.16, 0.15, 0.30 for h = 1, 2, 3; nothing outside ±0.34 beyond lag 2. h = 3 forecasts from neighbouring origins share up to two targets.

Reason: covers the overlap structure; matches the assignment default.

What would change our mind: nothing after registration.

### Interval method for the bound policies

Date: 2026-12-03 (before the calibration replay)

Decision: model-based 90% lower endpoint for both finalists in both replays.

Alternative considered: empirical radii.

Evidence: empirical radii come from calibration outcomes; at early calibration origins fewer than 20 past errors exist.

Reason: avoids leakage; same method for both models.

What would change our mind: nothing for Stage 2/3.

### Policy tie-breaking

Date: 2026-12-03 (before the calibration replay; team to confirm)

Decision: lowest cost at r = 2.5, then fewer misses, then simpler policy (always flag, never flag, seasonal naive point, seasonal naive lower, challenger point, challenger lower).

Alternative considered: lowest cost at r = 5 as the second key.

Evidence: misses are the costlier error; seasonal naive point and always flag are identical by construction, so a tie between them is certain.

Reason: deterministic and set before seeing results.

What would change our mind: nothing after the replay.

### Selected operational policy

Date: (to be filled from the calibration run)

Decision:

Alternative considered:

Evidence: `outputs/tables/calibration_policy_costs.csv`

Reason: predeclared rule above.

What would change our mind:

### Final protocol approval

Date: (date of the `freeze` commit)

Decision: approve `protocol.md` and tag `freeze`.

Evidence: `outputs/tables/test_results.csv`, `docs/rubric_checklist.md`.
