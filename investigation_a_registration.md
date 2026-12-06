# Investigation A registration: which forecast horizons show meaningful bias?


(Remove the line above only after all three members tick the approval boxes at the end, then commit this file on its own. `Rscript run_stage2.R calibration` refuses to run while this marker is present or while the file is uncommitted.)

## 1. Team and project

Team MSA (Manik Kashikar, Sankeerth Reddy Eadara, Anvesh Sadam), EAS 509 Statistical Learning and Data Mining II, Fall 2026, Project 2. Series: `tsibbledata::aus_retail`, New South Wales, Clothing retailing, Series ID A3349399C, monthly turnover in AUD millions.

## 2. Registration date

Drafted 2026-12-03 from selection-only evidence. The registration date is the date of the commit that removes the PENDING marker; the commit hash is recorded in `protocol.md`. No calibration forecast or calibration error of the challenger had been generated when this draft was written.

## 3. Selected challenger

ARIMA on seasonal log growth (`arima_logdiff`): `forecast::auto.arima` fitted to z(t) = log Turnover(t) − log Turnover(t − 12), frequency 12, d chosen by KPSS with max.d = 1, D = 0, p, q ≤ 5, P, Q ≤ 2, constant allowed, AICc, stepwise search with exact likelihood. Orders are re-selected at every origin. It was chosen on selection data only (origins Jun 2011 to Mar 2014).

## 4. Model-selection metric

Mean absolute error in AUD millions at horizon 1 (the action lead). Selection MAE at h = 1: ARIMA 12.76, ETS 15.28, seasonal naive 37.48.

## 5. Forecast-update rule

Expanding window from Apr 1982. At each origin the model is refitted on all months up to and including the origin; forecasts for h = 1, 2, 3 are stored before outcomes are attached. Point forecast = Turnover(o + h − 12) × exp(ẑ), the conditional median on the original scale.

## 6. Hypotheses (three, one per horizon, two-sided)

| ID | Horizon | H0 | H1 |
|---|---:|---|---|
| H1 | 1 month | Mean signed error at h = 1 equals 0 | Mean signed error at h = 1 differs from 0 |
| H2 | 2 months | Mean signed error at h = 2 equals 0 | Mean signed error at h = 2 differs from 0 |
| H3 | 3 months | Mean signed error at h = 3 equals 0 | Mean signed error at h = 3 differs from 0 |

## 7. Signed-error definition

e(o, h) = Actual(o + h) − Forecast(o + h | o). A positive mean means the challenger underforecasts; a negative mean means it overforecasts. A mean near zero does not mean the forecasts are accurate, because positive and negative errors cancel.

## 8. Units

AUD millions, original turnover scale (after back-transforming from log growth).

## 9. Familywise significance level

Familywise alpha = 0.05 across the three hypotheses.

## 10. Multiple-testing adjustment

Holm: `p.adjust(raw_p, method = "holm")` over the three raw p-values.

## 11. Smallest practically important bias

delta = 4.0 AUD million (absolute mean signed error). Approved by Manik Kashikar on 2026-12-03 before any calibration error was generated; to be confirmed by the other two members below.

## 12. Justification for delta

The planner flags a month when the forecast falls below 1.02 × last year's same month. Over the selection period the gap between last year's value and that flag line averaged 7.1 to 7.2 AUD million (2% of a previous-year level of about 357 AUD million), and mean selection-period turnover was 393.3 AUD million. A persistent bias of 4.0 AUD million, about 1% of monthly turnover, moves the forecast more than halfway across that gap on its own, which is enough to change flags in months where growth is near 2%. Smaller biases are well inside normal month-to-month error (challenger selection MAE at h = 1 was 12.8 AUD million). delta is a turnover-forecast quantity; it is not derived from the AUD 150,000 miss cost, which measures a different thing.

## 13. Dependence-aware test

For each horizon separately: order the 34 errors by origin, fit `lm(error ~ 1)`, compute `sandwich::NeweyWest(fit, lag = 2, prewhite = FALSE, adjust = TRUE)`, and test the intercept with `lmtest::coeftest(fit, vcov. = V, df = n - 1)`, two-sided.

## 14. Lag choice

Newey-West lag = 2 origins for all three horizons. Reason: forecasts at h = 3 from neighbouring origins share up to two target months, so errors can be correlated up to two origins apart. Selection-only evidence agrees: the challenger's selection-error autocorrelations at lag 1 were 0.09 (h = 1), 0.47 (h = 2) and 0.54 (h = 3), and at lag 2 were 0.16, 0.15 and 0.30. Nothing beyond lag 2 exceeded the ±0.34 band (n = 34). The lag was fixed before any calibration error was seen and will not be changed.

## 15. Standard-error and degrees-of-freedom conventions

HAC standard error of the intercept from the Newey-West estimator above, with finite-sample adjustment and no prewhitening; t reference distribution with n − 1 = 33 degrees of freedom; two-sided p-value 2 × P(T > |t|).

## 16. Sample-size requirement

At least 30 dated calibration errors per hypothesis. If fewer than 30 valid errors exist at a horizon, that hypothesis is reported as infeasible rather than tested.

## 17. Expected eligibility counts (from dates only)

| Horizon | Calibration origins | Expected errors | Minimum |
|---:|---|---:|---:|
| 1 | Jun 2014 to Mar 2017 | 34 | 30 |
| 2 | Jun 2014 to Mar 2017 | 34 | 30 |
| 3 | Jun 2014 to Mar 2017 | 34 | 30 |

Total 102 errors; each hypothesis uses its own 34. The final block (Stage 3) gives 16 origins per horizon.

## 18. Planned output

One table per block with: horizon, n, mean signed error, direction, Newey-West SE, 95% interval, raw p, Holm-adjusted p, practical importance, conclusion; and one figure (`R/12_investigation_a.R::plot_investigation_a`) of mean signed error by horizon with 95% intervals and ±delta lines.

## 19. Statistical interpretation rules

A horizon has statistically established bias if its Holm-adjusted p-value is below 0.05. A larger adjusted p-value means the data do not establish bias; it is not evidence of zero bias.

## 20. Practical interpretation rules

| Holm p < 0.05 | abs(mean) ≥ 4.0 | Conclusion |
|---|---|---|
| yes | yes | meaningful bias |
| yes | no | significant but below delta (not operationally important) |
| no | yes | large estimate, not established: monitor |
| no | no | no evidence of meaningful bias |

## 21. Limitations

- 34 errors per horizon give limited power; a bias of 4.0 may go undetected.
- The three horizons share origins and target months, so the three tests are not independent; Holm controls the familywise rate without assuming independence.
- Newey-West with lag 2 on 34 points is an approximation; standard errors can be too small in short samples.
- The automatic ARIMA order changes across origins, so the "challenger" is a procedure, not one fixed model.
- The calibration period (Jul 2014 to Jun 2017) may not represent later conditions.
- Selection-only illustration already showed positive mean errors (5.5, 8.0, 9.8 AUD million); this motivated the investigation but the registered test uses only calibration errors.

## 22. Planned operational consequence

If a horizon shows meaningful positive bias (underforecasting), the challenger's point rule will tend to flag shortfalls that do not happen (more false alarms); a negative bias would hide shortfalls (more misses). The frozen Stage 3 policy is not changed by this result. Any bias correction would be reported as a proposal to test on later data.

## Stage 3 procedure

Run the same table on the challenger's final-block errors (16 per horizon) and describe bias direction and size at each horizon even if no calibration hypothesis was significant. Final-block counts are below 30, so they are described, not tested.

## Team approval

- [x] Manik Kashikar
- [x] Sankeerth Reddy Eadara
- [x] Anvesh Sadam
