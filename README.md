# EV Market Analysis

CPC351, Semester 1, 2026/2027. Basic R only, with two independent analytical problems.

## RStudio: Ctrl+Enter

Set the working directory to Code. Open either script, edit input_dir and output_dir at the top, and run from top to bottom with Ctrl+Enter. Source also executes the entire script. Each script reads the data itself, so neither depends on the other being run first.

- scripts/problem1_segmentation.R: preparation, EDA, k-means, cluster profiles and seed sensitivity.
- scripts/problem2_prediction.R: preparation, EDA, exact next-year pairs, chronological regression evaluation and persistence baseline.

There are no custom or anonymous function definitions, main() wrapper, or sourced R helpers. Built-in R functions and plain loops perform the analysis. Objects remain in the RStudio environment for inspection. The small preparation section is repeated so each problem is self-contained.

## Command line (from Code)

```powershell
Rscript scripts/problem1_segmentation.R data outputs/problem1-01
Rscript scripts/problem2_prediction.R data outputs/problem2-01
```

On Windows, if Rscript is not on PATH, replace `Rscript` with the full path to `Rscript.exe` (for example `& 'C:\Program Files\R\R-4.6.1\bin\Rscript.exe'` or a user-installed `Rscript.exe`). With no arguments, each script uses its editable default paths. Input is the directory containing the two original OWID CSVs. Choose a new output folder for each run: existing nonempty folders are rejected to protect results, and missing input paths stop execution before creating the output folder. Invalid data stops execution; earlier output files may remain after a later failure.

## Outputs and checks

Both scripts save `accepted_data.csv`, `coverage.csv` and `year_coverage.csv` (full merged dataset coverage, 2010-2025), plus problem-specific `descriptive_statistics.csv` and `eda.png`. Problem 1 describes the selected-year clustering sample (45 countries in 2025) and saves `clusters.csv`, `cluster_profiles.csv`, `cluster_selection.csv`, `cluster_scaling.csv`, `cluster_stability.csv`, `cluster_diagnostics.txt`, `clusters.png`, `cluster_selection.png` and `sessionInfo.txt`. Problem 2 describes the 462 initial training pairs (current sales share, current stock share and next-year sales share) and saves `prediction_pairs.csv`, `prediction_splits.csv`, `coefficients.csv`, `predictions.csv`, `validation_predictions.csv`, `metrics.csv`, `model_summary.txt`, `prediction.png`, `residual_diagnostics.png` and `sessionInfo.txt`. Numerical shares use percent and prediction errors use percentage points.

Lightweight inline `stopifnot()` assertions run within each script for key uniqueness, exact indicator headers, assignment and split completeness, seed reproducibility, chronology and all validation/test error calculations. Model CSV outputs retain backward-compatible schemas and identical numerical results for the selected clustering (`k = 2`) and chronological regression/baseline metrics. Source definitions and limitations are in `data/SOURCES.md`; contracts and team review allocation are in `docs/CONTRACTS.md` and `docs/TASKS.md`.

## Report

[Google Doc](https://docs.google.com/document/d/17DxqmeX9UaSyzw_LIFCZVlhdITN6EbGN3RIIwQWG5UM/edit), with local copies under report/. The brief is ../Project.pdf outside this repository. Complete student AI evaluations and review both methods before submission. See PROGRESS.md for actual verification and outstanding limitations.
