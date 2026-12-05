# EV Market Analysis: first code draft

CPC351, Semester 1, 2026/2027. Two distinct problems: country segmentation (k-means) and next-year EV sales-share prediction (linear regression). All analysis uses base R; no extra packages are required.

## Run from this repository root

```powershell
& 'C:\Program Files\R\R-4.6.1\bin\Rscript.exe' scripts/run.R data outputs/draft-01
& 'C:\Program Files\R\R-4.6.1\bin\Rscript.exe' checks/smoke.R
```

If Rscript is on PATH, replace the executable path with Rscript. Choose a new output directory for each analysis run; an occupied directory is rejected. The smoke check expects the initial outputs/draft-01 run. CSV input in the canonical format can be supplied instead of the raw data directory.

## Scripts

- R/data.R: load, merge and validate sources; preserve unavailable values as NA.
- R/eda.R: distributions, descriptive statistics and year coverage.
- R/segmentation.R: latest eligible year, scaling, k=2..6 comparison, profiles and seed sensitivity.
- R/prediction.R: exact consecutive-year pairs, temporal evaluation and persistence baseline.
- scripts/run.R: input/output arguments and staged errors.
- checks/smoke.R: meaningful base R checks with explicitly labelled test fixtures.

## Demo

Run the analysis, inspect coverage.csv and eda.png, then clusters.png and cluster_profiles.csv, then metrics.csv and prediction.png. All outputs are under the chosen output folder. The holdout is 2025, not a forecast of an unobserved future year. Generate outputs/draft-01 to reproduce the report's measured first-draft results; generated outputs are ignored by Git. Re-running into that folder intentionally fails to protect results.

## Data and report

See data/SOURCES.md for definitions and source caveats, docs/CONTRACTS.md for shared interfaces, docs/TASKS.md for ownership, and PROGRESS.md for actual verification. Source CSV/JSON files are preserved. The full report draft is in [Google Docs](https://docs.google.com/document/d/17DxqmeX9UaSyzw_LIFCZVlhdITN6EbGN3RIIwQWG5UM/edit), with local copies in report/draft.txt and report/draft.pdf. The course brief is ../Project.pdf outside the repository.

No causal inference, charging analysis, web application or additional language is required. The team must review the results, add their own independent AI evaluations and understand both methods before submission.
