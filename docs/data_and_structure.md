# Data preparation and Stage 1 continuity

Owner: Manik Kashikar. Code: `R/config.R`, `R/01_prepare_data.R`, `R/02_stage1_structure.R`, `R/03_seasonal_naive.R`, `R/04_dated_decision.R`. Tests: `tests/test_data_and_baseline.R`.

## Data checks (`outputs/tables/data_checks.csv`)

All pass: Series ID A3349399C only; 441 months from 1982-04 to 2018-12 with no duplicates or gaps (checked on the date column only, so final-block turnover is not read); 387 development months to Jun 2014 in the selection phase with no missing values and minimum turnover 72.9; block lengths 351 / 36 / 36 / 18; eligible origins 34 / 34 / 16.

## Data guard

`load_series(cutoff)` reads the file, keeps the selected series, drops every row after `cutoff` and only then returns. A cutoff after 2017-06 stops with an error. Each forecasting function calls `assert_history_ends_by(history, origin)`.

## Stage 1 reproduction

| Quantity | Stage 1 report | Reproduced |
|---|---|---|
| Events Apr 1983 - Dec 2010 | 120 / 333 (36.0%) | 120 / 333 |
| 1983-1989 / 1990s / 2000-2010 | 17/81, 51/120, 52/132 | same |
| Jan 2010 seasonal naive | 360.8 vs 317.2, error −43.6 | same |
| Raw-volume PC1 | 98.1%, abs cor 1.00 | 98.07%, 0.99995 |
| Shape PC1 / PC2 | 34.1% / 21.8% (55.8%) | 34.10% / 21.75% (55.85%) |
| Drop 1983-1989 abs cos PC1 / PC2 | 0.76 / 0.77 | 0.762 / 0.769 |
| Drop 2001-2007 abs cos PC1 / PC2 | 0.99 / 0.98 | 0.993 / 0.982 |
| Refit PC1 vs full PC2 | 0.60 | 0.601 |
| Squared cosine with full PC1-PC2 plane | 0.94 / 0.85 | 0.942 / 0.848 |
| December ratio by period | 1.54 / 1.50 / 1.55 | 1.535 / 1.505 / 1.547 |
| January ratio | 0.82 -> 0.93 | 0.817 -> 0.933 |

Updated count for the Stage 2 initial training block, reported separately: 123 / 339 (36.3%), Apr 1983 - Jun 2011. The threshold is not changed.

## Seasonal naive property

Forecast = y(t − 12) and threshold = 1.02 × y(t − 12), so for positive turnover the point forecast is always below the threshold and the seasonal naive point policy flags every month. Its model-based lower endpoint is below the point forecast, so the lower-bound policy also flags every month. Both behave exactly like always flag.

## Dated decision (Mar 2012 -> Apr 2012)

`outputs/tables/dated_decision.csv`: previous-year 340.1, threshold 346.902; seasonal naive 340.1 (lower 305.6) flags; ARIMA 356.0 does not flag, lower 324.2 flags; actual 338.2 is a shortfall. Challenger point = miss (2.5 units, AUD 150,000); challenger lower and seasonal naive = true positives (0).
