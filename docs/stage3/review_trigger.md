# Review trigger

| Item | Setting |
|---|---|
| What we watch | (1) the mean one-month signed error of the ARIMA challenger (actual − forecast, AUD millions); (2) the running decision cost of the challenger point rule compared with always flag, at r = 2.5 |
| Horizon | h = 1 only, because that is the lead time the planner acts on |
| Window | the most recent 12 released months (a rolling year), checked every month once 12 decisions have been scored |
| Threshold | start a review if \|mean signed error\| ≥ 4.0 AUD million (the practical bias size we registered for Investigation A), **or** if the challenger point rule has cost more than always flag over the same window |
| Who reviews | the merchandise planner and the analyst who maintains the forecasts |
| Action | check the data feed and the latest fitted ARIMA orders, look again at bias and the cost assumptions, and decide whether a change is worth testing on new data. The trigger does not switch the model or the policy by itself. |

The first part catches forecast drift that is as large as the bias Investigation A already called important for operations. The second part catches the situation the planner actually cares about: the warning rule no longer beating the simplest alternative.

A 12-month window is short and both numbers are noisy. A single extra miss moves the rolling cost by 2.5 units. So the trigger only starts a review. It does not make a decision on its own.
