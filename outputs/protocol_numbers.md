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
