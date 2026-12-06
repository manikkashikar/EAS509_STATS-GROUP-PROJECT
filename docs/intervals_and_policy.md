# Intervals, decision replay and Investigation A

Owner: Anvesh Sadam. Code: `R/09_investigation_registration.R`, `R/10_empirical_intervals.R`, `R/11_decision_replay.R`, `R/12_investigation_a.R`, `R/13_protocol.R`. Tests: `tests/test_intervals_and_policies.R`.

## Order of work

1. Selection phase done; challenger chosen (ARIMA on log growth).
2. Registration drafted from selection evidence only (`investigation_a_registration.md`).
3. All three members approve; the PENDING marker is removed; the file is committed on its own.
4. Only then: `Rscript run_stage2.R calibration`. The script checks the commit and stops otherwise.
5. `Rscript run_stage2.R protocol`, paste numbers into `protocol.md` section 7, approve, tag `freeze`.

## Empirical radius

`empirical_radius()`: sort |errors|, n ≥ 20, k = ceiling(0.9(n + 1)), q = a(k). Uses the order statistic, not `quantile()`. Six radii (2 finalists × 3 horizons), n = 34 and k = 32 expected. Coverage of the empirical interval on the same calibration errors is labelled descriptive.

## Replay

`replay_decisions()` takes h = 1 records only, one per origin, and computes flag, miss, false alarm, true positive, true negative and cost at r = 1.25, 2.5, 5 for six policies. `policy_cost_table()` reports N, E, misses, false alarms, costs and AUD cost; miss and false-alarm rates are NA (undefined) when their denominator is 0. `select_policy()` applies the predeclared tie-break.

Expected identities (tested): always flag misses 0, false alarms N − E, cost N − E; never flag misses E, cost r × E; seasonal naive point and lower identical to always flag.

## Testing without opening calibration

The tests run the whole replay and radius code on the selection records (already opened) and on a synthetic six-decision example. Checks on real calibration outputs are reported as "not verified" until the calibration phase has run.
