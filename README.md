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

On this machine, replace Rscript with `& 'C:\Program Files\R\R-4.6.1\bin\Rscript.exe'`. With no arguments, each script uses its editable default paths. Input is the directory containing the two original OWID CSVs. Choose a new output folder for each run: existing nonempty folders are rejected to protect results. Invalid data stops execution; earlier output files may remain after a later failure.

## Outputs and checks

Both scripts save accepted_data.csv, coverage.csv, descriptive_statistics.csv, year_coverage.csv and eda.png. Problem 1 adds cluster assignments/profiles, selection scores, scaling, seed sensitivity and figures. Problem 2 adds predictor-target pairs, chronological splits, coefficients, predictions, metrics and diagnostic plots. Numerical shares use percent and prediction errors use percentage points.

Lightweight assertions run within each script for the relevant key, assignment, chronology and error properties. The two linear implementations were executed and their CSV outputs matched the preceding implementation. Source definitions and limitations are in data/SOURCES.md; contracts and team review allocation are in docs/CONTRACTS.md and docs/TASKS.md.

## Report

[Google Doc](https://docs.google.com/document/d/17DxqmeX9UaSyzw_LIFCZVlhdITN6EbGN3RIIwQWG5UM/edit), with local copies under report/. The brief is ../Project.pdf outside this repository. Complete student AI evaluations and review both methods before submission. See PROGRESS.md for actual verification and outstanding limitations.
