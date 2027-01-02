# Shared contracts (proposed v1)

These are implementation targets, not existing functions. Teammate 1 coordinates changes; affected owners agree before implementation. Keep optional charging data out of required features until coverage is audited.

## Input and canonical table

The input is a UTF-8 comma-delimited CSV with a header, decimal points, no thousands separators, and one historical country-year row. Missing values are empty or NA. No database or HTTP interface is planned.

Required columns:

| Column | Type / unit | Rule |
|---|---|---|
| country | character | Nonempty display name |
| iso3 | character | Verified three-letter country code; exclude regional aggregates using an audited country list, not length alone |
| year | integer calendar year | Historical observation; one row per (iso3, year) |
| ev_sales_share_pct | numeric, percent 0-100 | Share of all new passenger cars sold that are BEV or PHEV |
| ev_stock_share_pct | numeric, percent 0-100 | Share of passenger cars in use that are BEV or PHEV |

Optional future column: public_chargers_per_1000_evs (nonnegative public charging points per 1,000 matching passenger EVs). Confirm denominator/vehicle scope first. No mixing shares in 0-1 with percentages. Zero must be explicitly observed. Do not sum BEV/PHEV and an already combined EV total. Preserve raw downloads unchanged with source metadata.

Proposed canonical path: data/processed/ev_country_year.csv. Keep required-column values missing when unavailable; validate numeric ranges on observed values, then report and exclude incomplete rows for each analysis. Retain extras in raw files, not as automatic model features. Audit exclusions and country/year coverage. Reject duplicate keys rather than averaging silently.

## Planned R boundaries

Source function files from the repository root; no functions execute an analysis simply when sourced. Return ordinary lists/data.frames; no hidden global state.

- scripts/run.R (data preparation section): `prepare_data(input_path)` returns list(data = canonical data.frame sorted by iso3/year, coverage = data.frame with metric and value character columns). Validate structure before analysis; include input/accepted/excluded row counts and missing counts in coverage.
- scripts/run.R (segmentation section): `segment_markets(data, output_dir, seed = 351)` returns list(assignments = data.frame, profiles = data.frame, selected_year = integer, k = integer). Use a common year with both shares complete for at least 10 countries; otherwise fail clearly. Latest eligible year is the default. Standardize both features; drop/report zero-variance features and fail if none remain. Examine k=2 through min(6, n-1), choose and justify using SSE/elbow and interpretable profiles; record choice, seed and scaling. One country per cluster assignment. No automated policy labels presented as ground truth.
- scripts/run.R (prediction section): `predict_adoption(data, output_dir)` returns list(predictions = data.frame, metrics = data.frame). For country year t, predict sales share at t+1 from sales share and stock share at t. Join exact consecutive years, never bridge a missing year. Baseline is sales share at t. Use lm; target units and error units are percentage points. Keep raw predictions, flag predictions outside 0-100, and discuss the linear model's limitation.
- scripts/run.R: coordinator-owned CLI taking exactly two arguments (input CSV path, output directory). Calls data preparation then both modules when integrated. Reject missing arguments, nonexistent inputs, or output paths containing existing named result files; never silently overwrite a previous run.

Prediction validation: with at least four distinct target years, reserve the last year for final testing and the preceding year for validation; train on earlier target years. Freeze choices after validation, refit on training plus validation, and evaluate once on the final year. Report row/country counts and fail if fitting is rank-deficient or a required split is empty. All training transformations use training rows only. Do not randomly split country-year rows or use future data. Report results as forecasting within observed markets, not evidence of causation or performance in unseen countries.

## Local outputs and states

Each run creates its output directory. CSV files use row.names=FALSE. PNG plots use explicit labels and units. The runner prints paths and a concise summary.

| Owner | File | Required contents |
|---|---|---|
| Integration/data | accepted_data.csv; coverage.csv | Canonical accepted rows; metric/value audit |
| Segmentation | clusters.csv | iso3, country, year, cluster (integer label) |
| Segmentation | cluster_profiles.csv; clusters.png | cluster, n_countries, mean sales/stock shares in original percent units; labelled comparison plot |
| Prediction | predictions.csv | iso3, country, target_year, actual_pct, predicted_pct, baseline_pct |
| Prediction | metrics.csv | split (validation/test), model (linear/persistence), n, rmse_pp, mae_pp |
| Prediction | prediction.png | Actual vs predicted sales shares for final test rows |

States: not started -> validating -> prepared -> segmented -> predicted -> complete. On failure print `ERROR [stage]: reason; suggested action` to stderr and exit nonzero. Successful CLI runs exit zero. R modules use stop() for invalid inputs; the CLI adds the stage context. If a later stage fails, earlier files may remain: report a partial run and do not claim completion. Use a new output directory to retry.

## Source audit gate

Before freezing scope, confirm actual EV downloads, countries, historical years, definitions and reuse permissions. Record the audit in data/SOURCES.md (to be created by Teammate 2). Existing co-emissions-per-capita.csv and its metadata remain optional and unchanged; do not join them automatically. If coverage cannot support these two analyses, propose a scope/contract adjustment before implementation proceeds.

## Implemented first draft (2026-12-04)

The user's request for the complete first code draft authorizes implementation across the planned task boundaries. Modules above now exist. Changes from the proposal: prepare_data accepts either the raw data directory (outer merge) or a canonical CSV; accepted_data.csv is the canonical artifact under each output folder, rather than a second copy under data/processed. Clustering compares k=2..6 using SSE and selects the highest mean silhouette, with smaller k winning ties. Profiles and the elbow plot support interpretation. This explicit rule avoids a subjective undocumented k choice. Base R computes silhouettes directly; no dependencies added.

The runner rejects any nonempty output directory. Additional outputs include EDA, scaling, k selection, seed stability, exact-year pairs, split counts, coefficients, residual plots and sessionInfo. predictions.csv adds an out_of_bounds flag without clipping predictions. Observed source names and units are documented in data/SOURCES.md. Validation in smoke.R covers keys, schema, range, consecutive-year alignment, error calculations, chronological splits and reproducible clusters.

## Single-script implementation (current)

At the user's request, scripts/run.R now contains every analysis function, built-in check and the main runner. No other R files are required. Function interfaces, input schema and analysis outputs are retained. Run `Rscript scripts/run.R --check` for independent verification, or `Rscript scripts/run.R data outputs/new-run` for the complete analysis. Sourcing the file defines functions without running the CLI; RStudio users can call `main(c("data", "outputs/new-run"))`. This section supersedes earlier references to separate modules.

For Ctrl+Enter use, section 7 supplies input_path and output_dir. Definitions load first; the final top-level block invokes main() with those values in an interactive session. Source continues to load definitions for an explicit main() call. Interactive failures raise an R error rather than terminate the session; CLI failures still exit nonzero.

## Current implementation: two linear scripts

The user's latest instruction supersedes all earlier module/single-runner plans. scripts/problem1_segmentation.R and scripts/problem2_prediction.R are independent top-level scripts with no custom or anonymous functions. Source executes the full script; Ctrl+Enter proceeds through actual analysis statements. Both start with editable input_dir/output_dir and optionally accept the same two paths through Rscript. Input is the directory containing the original OWID CSVs; the former canonical-CSV input mode and --check command are no longer entry points.

Preparation is repeated to keep each script independently runnable. The country/year schema, percent units, missing-value handling, aggregate exclusions and model outputs remain unchanged. Each script owns its relevant outputs and assertions. Errors use stop() with nonzero CLI exit and do not terminate an interactive R session. Choose a fresh output folder; partial outputs can remain after failure. No new dependencies.

## EV-02 implementation refinements (current)

Preserves the two standalone linear scripts and all existing CSV column schemas while tightening validation, EDA alignment and diagnostics:

- Both scripts validate `input_dir`, both required OWID CSV paths, and exact fourth-column indicator headers (`Share of new cars that are electric`, `Share of car stocks that are electric`) before creating `output_dir`.
- `year_coverage.csv` continues to record full merged dataset coverage (`2010-2025`) in both scripts.
- `scripts/problem1_segmentation.R` computes `descriptive_statistics.csv` and `eda.png` on the selected-year clustering sample (`45` countries in 2025), reports any dropped zero-variance features, orders cluster labels by the first retained feature, computes `pair_agreement` in `cluster_stability.csv` over unordered distinct pairs (excluding self-pairs), and adds `cluster_diagnostics.txt` with within-cluster spread, z-score extremes and outlier/scaling sensitivity.
- `scripts/problem2_prediction.R` constructs exact-year pairs (`iso3_target_year` row identifiers for diagnostic traceability) and chronological splits before EDA, computes `descriptive_statistics.csv` and `eda.png` strictly on the `462` initial training pairs for `ev_sales_share_pct`, `ev_stock_share_pct` and `actual_pct`, exports `validation_predictions.csv` (matching the `predictions.csv` schema) without altering existing files, and records VIF, top Cook's distance rows, and pre-holdout Cook's D > 1 coefficient sensitivity in `model_summary.txt`.
