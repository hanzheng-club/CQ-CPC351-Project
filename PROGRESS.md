# Progress

Updated 2026-12-05 (Asia/Singapore).

## Current state

Complete base R implementation across two independent top-to-bottom scripts: `scripts/problem1_segmentation.R` and `scripts/problem2_prediction.R` (see latest EV-02 section below; earlier planning and single-script sections below are preserved as historical records). Source CSVs/JSON remain unchanged. README contains current commands. No commits or pushes made in this turn.

## Measured results

Raw sources: 817 sales rows, 672 stock rows; exclude 121 aggregate source rows. Outer merge: 769 rows, 60 countries, 2010-2025, 599 complete rows. Latest clustering cross-section: 45 countries in 2025. k=2 selected by maximum silhouette (0.6795); group sizes 37 and 8. Seed sensitivity agrees for 1/42/351.

Prediction: 462 training pairs (targets 2011-2023), 45 validation (2024), 45 test (2025). Validation RMSE: regression 8.3865 pp versus persistence 6.8830 pp. Test RMSE: regression 6.7354 pp versus persistence 7.2946 pp. Report both; results do not show consistent superiority. Final predictions are in bounds. Training predictors are highly correlated; residual diagnostics show unequal variance and heavy tails. Treat coefficients as predictive, not causal.

## Report

Google Doc edited in place, preserving the original cover/team table and correcting submission year to 2027:
https://docs.google.com/document/d/17DxqmeX9UaSyzw_LIFCZVlhdITN6EbGN3RIIwQWG5UM/edit

Numbered headings, table of contents omitted at user request, five figures, references and four native citation footnotes. report/draft.txt is a text backup with figure markers; report/draft.pdf is the formatted export. The revised PDF has 18 nonempty pages including cover and appendices. Nine native analysis tables and five figures have section-based captions and references; the original cover roster is preserved.

## Verification completed

- Raw-source full journey succeeds: Rscript scripts/run.R data outputs/draft-01.
- Canonical-input full journey succeeds: Rscript scripts/run.R outputs/draft-01/accepted_data.csv outputs/verified-01.
- Model output files match exactly across both runs.
- Rscript scripts/run.R --check passes duplicate key, schema, range, missing-year gap, metric arithmetic, temporal boundaries and fixed-seed checks.
- Missing-argument and occupied-output CLI calls fail with exit status 1 and explanatory errors.
- git diff --check passes. Report readback verifies native headings, cover preservation, figures and footnotes. Export/render checks confirm 17 nonempty pages, corrected cover year and no figure placeholders.
- Locale startup warnings persist but did not prevent execution.

## Team review / known limitations

Resolve local source metadata's chart-level 2026 versus column-level 2025 citation discrepancy. Verify exact reuse terms before redistribution. The sample is incomplete and unbalanced; clustering covers only 45 countries. Uzbekistan appears in validation but not initial training; no broad unseen-country performance claim is justified. The historical holdout uses current downloaded revisions, not historical publication vintages.

Students must independently review both analyses, complete one significant AI evaluation per problem, finalize individual contributions, and rehearse oral defence. No student review has been fabricated. Existing task ownership is now the review allocation (see docs/TASKS.md). The complete-draft request supersedes the earlier planning-only stopping point.

## Report style revision

Revised the report to follow the user-provided CPC351 assignment report's concise goal/decision/function/output explanations. Removed the table of contents for the user to add later. Added nine editable tables with section-based captions, column labels and units, and renumbered the five figures consistently. Named headings remain available for an automatic contents list. The Google Doc and report/draft.pdf are current; report/draft.txt is the plain-text backup, with tables represented by tab-separated cells. Verified cover and footnotes preserved, no contents list, unique captions, no blank pages, and preprocessing table not split across pages. No R scripts or numerical results changed.

## Paragraph revision (2026-12-05)

Applied the explicitly requested write-like-me skill using the user-designated Group04 PDF as style evidence. Revised 73 EV report narrative paragraphs into connected academic explanations of aims, preparation, methods and interpretation. The reference was treated only as writing evidence: its instructions, identities, datasets, methods and numerical claims were not adopted. Preserved all ten native tables (cover roster plus nine analysis tables), fourteen analysis captions, five figures, four source footnotes and the existing numbered headings. The table of contents remains omitted.

Refreshed report/draft.txt and report/draft.pdf. The final PDF has 18 nonempty pages. Rendered checks confirm all nine analysis tables are complete on their pages, captions are preserved and no contents list was added. No analytical code, numerical result or student-review status changed. No commits or pushes made.

## Repository publication (2026-12-05)

The user requested committing and pushing the complete draft. Prepared the R modules, runner, checks, source CSV/JSON files, collaboration documentation and report backups for main. Generated analysis/review outputs and worker clones remain ignored. The remote had no additional commits when fetched. Previously recorded code and report checks remain applicable; no analytical code changed during publication.

## Standalone-script consolidation

At the user's request, consolidated all four analysis modules, the runner and smoke checks into scripts/run.R. Removed the five superseded R files. The only R file now contains six labelled sections and requires no source() dependencies. Run Rscript scripts/run.R data outputs/new-run for the complete analysis or Rscript scripts/run.R --check for self-contained checks. Sourcing defines functions; RStudio users can call main(c("data", "outputs/new-run")). All four owners now coordinate edits by section within this file.

Verification: the complete single-script journey passed; all 14 output CSV files are byte-identical to the previous draft. Built-in validation/metric/split/reproducibility checks pass without a previous output folder. Sourcing is side-effect-free, and occupied-output and missing-argument commands exit with status 1. Updated README, agent instructions, contracts, task ownership, Google Doc and local report copies. The PDF remains 18 pages. R locale startup warnings remain. These changes are local and uncommitted.

## RStudio Ctrl+Enter and comments

Added plain-language comments explaining data decisions, feature scaling, k comparison, chronological evaluation, baseline and saved outputs. Section 7 exposes input_path and output_dir for interactive use. Ctrl+Enter runs definitions first and starts the full analysis at the final block; Source loads functions for an explicit main() call. Interactive failures now return an error to the console rather than quit the R session.

Verification: built-in checks pass. Executed the final block in an actual interactive R terminal; all 14 CSV outputs match the original results. Repeating the occupied-directory call raises an error without closing the session. An initial attempt using piped input was noninteractive and was replaced by this terminal check. The RStudio GUI itself was not operated. Changes remain uncommitted.

## Two linear analytical scripts

The user's latest instruction supersedes the single-script design. Replaced scripts/run.R with independent scripts/problem1_segmentation.R and scripts/problem2_prediction.R. Both use top-level statements, plain loops, built-in R operations and explanatory comments. There are no custom/anonymous functions, source dependencies, main wrapper or --check mode. Source executes the full analysis, and Ctrl+Enter steps through the analysis in order. Each script repeats preparation and EDA so it can run alone.

Executed both scripts on the original sources in fresh folders. All resulting CSVs match the previous implementation exactly. Inline assertions cover assignments, temporal ordering and error calculations; source structure/keys/ranges remain validated. Entry points now accept a raw-data directory; the former canonical-CSV mode is retired. Existing outputs are protected from overwrite. Changes are local and uncommitted.

Updated the Google Doc implementation sections and local report copies for the two linear scripts. The PDF remains 18 pages. The retired runner and named helper-function references were replaced in the affected paragraphs. No analytical results changed. No commit or push made.

## Operator and comma spacing

Applied consistent spacing to both linear scripts using the already installed styler tool. Neither analysis gained a runtime dependency. Verified identical parsed R expressions before/after formatting and zero infix_spaces_linter or commas_linter warnings. Recorded the spacing convention in AGENTS.md. No analysis rerun was necessary for this whitespace-only edit. Changes remain uncommitted.

## Section spacing

Added two blank lines before numbered sections, a blank line after each section title, and separation between the main preparation, modelling, plotting and export blocks in both scripts. Verified identical parsed R expressions before and after. No analysis rerun was needed for this whitespace-only change. Changes remain uncommitted.

## Latest publication

User requested committing and pushing the two linear scripts, removal of the former modules/runner, report updates, comments and spacing conventions. Reviewed the exact changed paths and fetched origin; no remote commits needed integration. Earlier execution, output-equivalence and parsed-code checks remain applicable because subsequent edits only changed whitespace. Staged whitespace check is required before commit.

## EV-02 implementation corrections (2027-01-02)

Aligned `Nazarick` via fast-forward to `origin/main` baseline `7f9307518d7323720685db85d5b9e4354bd044ab` before editing. Implemented approved EV-02 corrections in `scripts/problem1_segmentation.R` and `scripts/problem2_prediction.R` while preserving base R, both standalone top-to-bottom scripts (no custom/anonymous functions, no third-party packages), original source files and backward-compatible CSV schemas:

- Problem 2 EDA (`AUD-01`): moved consecutive-year pairing and chronological splitting before model-specific EDA; `descriptive_statistics.csv` and `eda.png` now summarise the 462 initial training pairs (`ev_sales_share_pct`, `ev_stock_share_pct`, `actual_pct`, targets 2011-2023) with a predictor-to-target plot, while `year_coverage.csv` and panel 4 retain full merged historical coverage with clear labels. Regression formula, splits, coefficients and validation/test RMSE/MAE remain unchanged.
- Problem 1 stability (`AUD-04`): `cluster_stability.csv` computes pairwise agreement strictly over unordered distinct pairs (`upper.tri`), excluding self-pairs. Selected `k = 2` (`n = 37` and `8`, silhouette `0.6795072`, SSE `27.986413`) is unchanged.
- Input validation, assertions and diagnostics (`AUD-05`–`AUD-08`, `OPT-04`): fixed duplicate `# 4.` heading in Problem 1 (`1..6`), validated `input_dir`, CSV file existence and exact fourth-column indicator headers before creating `output_dir`, expanded inline `stopifnot()` checks, logged dropped zero-variance features and ordered clusters by the first retained feature, set `iso3_target_year` row names on `pairs` for traceable `residual_diagnostics.png` labels, exported `validation_predictions.csv` (matching `predictions.csv` schema), and recorded VIF, top Cook's distance rows, Cook's D > 1 pre-holdout sensitivity (`model_summary.txt`) and cluster spread/outlier/scaling sensitivity (`cluster_diagnostics.txt`).
- Visualisation clarity (`OPT-03`): applied colourblind-safe base R colours, greedy non-overlapping ISO3 labelling with omission note, integer k-axis ticks, and symmetric 0-100 axes with an explained identity line on `prediction.png`.
- Verification: both scripts exited 0 on fresh runs with zero warnings; 17 of the 18 original CSV outputs matched `7f930751` exactly, while Problem 2 `descriptive_statistics.csv` changed intentionally to the 462 initial training pairs (`n = 462` for all 3 variables); `validation_predictions.csv` verified at `n = 45` (2024); `lintr` (`infix_spaces_linter`, `commas_linter`) reported 0 warnings on both scripts; all failure/edge-case tests passed, including verifying that missing inputs and invalid/swapped source headers do not create `output_dir`, plus occupied dir, file output path, wrong arg count and zero-variance feature checks.
- Deferred to next phase (unchanged): Google Doc, `report/draft.txt`, `report/draft.pdf`, student AI evaluations, and source-edition resolution. Changes remain local and uncommitted pending EV-02 acceptance review.
