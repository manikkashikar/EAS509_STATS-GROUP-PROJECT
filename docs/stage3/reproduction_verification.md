# Clean-clone reproduction

```bash
git clone https://github.com/manikkashikar/EAS509_STATS-GROUP-PROJECT.git msa-clean
cd msa-clean
git rev-parse HEAD
Rscript run_stage3.R preflight
Rscript run_stage3.R evaluate --reproduce     # optional, about 8 minutes; compares with the saved results
quarto render MSA_Memo.qmd --to pdf
Rscript issue_forecast.R --origin 2017-06
```

Things to check:

- both required commands finish without errors and `MSA_Memo.pdf` is created;
- `issue_forecast.R` prints three dated forecasts (Jul, Aug, Sep 2017), the threshold (1.02 × last year's value) and the action for Jul 2017;
- the printed Jul 2017 forecast and flag match `outputs/stage3/tables/final_forecasts.csv` and `final_decisions.csv` (Challenger / point, origin 2017-06) to 0.0001 AUD million;
- if you ran the reproduction, `outputs/stage3/reproduction/reproduction_check.csv` is all TRUE;
- `git show freeze` still points to 1f6d517.

| Field | Entry |
|---|---|
| Verifier | |
| Date | |
| Commit (`git rev-parse HEAD`) | |
| Operating system | |
| R version | |
| Quarto version | |
| Commands run | |
| Outputs checked | |
| Result (pass / fail) | not yet run |
| Limitations or differences | |
| Signature (typed name and date) | |

## Development environment (this is not the clean-clone check)

The saved evaluation outputs were produced on Linux with R 4.3.3, forecast 9.0.2, sandwich 3.1-3 and lmtest 0.9-40 (`outputs/stage3/sessionInfo.txt`). Our Stage 2 run used R 4.6.1 on macOS. Before the final block was opened, all 204 frozen calibration forecasts were recomputed on the Linux setup using development data only. Every fitted ARIMA order matched the committed Stage 2 run, and no point forecast or interval bound differed by more than 0.00001 AUD million. The same comparison can be re-run with `Rscript run_stage3.R envcheck` and gives the same result (`outputs/stage3/tables/environment_check.csv`). So the platform difference does not change the frozen calculations. This still does not replace the teammate check above.