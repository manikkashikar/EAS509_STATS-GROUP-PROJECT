# Forecast methodology and selection

Owner: Sankeerth Reddy Eadara. Code: `R/05_challenger_models.R`, `R/06_rolling_origin.R`, `R/07_model_comparison.R`, `R/08_diagnostics.R`. Tests: `tests/test_forecast_models.R`.

## Candidates

| | Seasonal naive | ARIMA on log growth | ETS on log growth |
|---|---|---|---|
| Modelled variable | turnover | z(t) = log y(t) − log y(t − 12) | z(t) |
| Seasonal period | 12 | 12 | 12 |
| Differencing | none (repeats lag 12) | seasonal once (in z); d ≤ 1 by KPSS; D = 0 | seasonal once (in z) |
| Search | none | `auto.arima`, p, q ≤ 5, P, Q ≤ 2, AICc, stepwise, exact likelihood, constant allowed | `ets("ZZZ", additive.only = TRUE)`, damping by AICc |
| Update | refit each origin | orders re-selected each origin | components re-selected each origin |
| Point forecast | y(o + h − 12) | y(o + h − 12) × exp(ẑ), median | same |
| 90% interval | `snaive` | z interval, endpoints × y(o + h − 12) via exp | same |

## Rolling origin

`generate_forecasts()` loops over the 34 origins; history = months ≤ origin; forecasts stored; `score_forecasts()` attaches outcomes afterwards. Output schema: model, block, origin, target_month, horizon, training_start, training_end, actual, point_forecast, lower/upper_model_90, signed_error, absolute_error, squared_error, previous_year_turnover, threshold, fitted_spec.

## Fitted specifications across the 34 selection origins

From `outputs/tables/model_specifications.csv`: ARIMA orders varied (ARIMA(2,1,0)(0,0,2) at 13 origins, ARIMA(0,1,3)(0,0,2) at 8, ARIMA(5,0,1)(2,0,1) with constant at the last 6, others less often). ETS chose ETS(A,N,N) at every origin. No seasonal differencing was ever added by the search.

## Results

See README table; pooled from 102 records per model: ARIMA MAE 14.14 / RMSE 17.02, ETS 17.96 / 21.65, seasonal naive 37.91 / 45.48.

## Diagnostics

- Out-of-sample: ACF of ARIMA selection errors by origin (`outputs/figures/forecast_error_acf.png`, n = 34 per horizon). h = 1: no lag beyond ±0.34. h = 2, 3: lag-1 = 0.47, 0.54, the overlap effect.
- In-sample: Ljung-Box on residuals of the Mar 2014 fit (n = 372): p = 0.31 at lag 12, 0.54 at lag 24 (fitdf = 10). The lag-12 test has only 2 df.
- The diagnostic cannot show the model is correct; it shows no strong leftover autocorrelation in this sample. The positive mean selection error (underforecasting) is a separate issue that Investigation A addresses.
