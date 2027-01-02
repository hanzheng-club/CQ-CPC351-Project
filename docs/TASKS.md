# Ownership and integration order

Owner labels are placeholders for four humans; replace with names before parallel work. Each human directs their own agent. These are local tasks; no remote issues are needed.

## First shared journey

Teammates 1 and 2 first agree on the audited canonical EV CSV. Build input CSV path + output directory -> validation -> accepted data and coverage CSV -> printed country/year summary. Demonstrate one valid input and one useful validation failure. This is the first complete journey, before either model. No real EV data is available locally yet.

Once that boundary is stable, Teammates 3 and 4 can implement against the same canonical table in separate clones. Integrate segmentation, then prediction, then run the complete demo. Later-year prediction evaluation must be agreed before model tuning.

## Small tasks

| ID / owner | Expected behaviour and completion checks | Dependencies / likely files | Suggested branch | Overlap |
|---|---|---|---|---|
| D1 / Teammate 2 | Audit/download historical EV shares, preserve metadata and licences; document countries, years, missingness and an explicit country list. Canonical table has unique keys and correct percent units. Confirm clustering and forecasting sample sufficiency. | None; data/raw/, data/processed/ev_country_year.csv, data/SOURCES.md, scripts/run.R (data preparation section) | codex/data-audit | Agree schema with T1; preserve existing CO2 files and data/README.md |
| I1 / Teammate 1 | Build CLI and validation-to-coverage journey. Accept two paths, save data/coverage, show actionable errors; valid input succeeds and duplicate/missing-column input fails nonzero. | D1 schema/sample; scripts/run.R, scripts/run.R --check; coordinate with T2 for scripts/run.R (data preparation section) | codex/first-journey | Own runner; do not edit T2 data module without agreement |
| S1 / Teammate 3 | Produce repeatable clusters and profiles in original units; justify year/k/scaling; verify one assignment per eligible country and fixed-seed reproducibility. | D1 audit and frozen schema; scripts/run.R (segmentation section), built-in checks, docs/SEGMENTATION.md | codex/segmentation | Uses shared data; T1 wires runner, T3 does not edit it |
| P1 / Teammate 4 | Build exact t-to-t+1 pairs and temporal splits; output held-out predictions plus baseline/RMSE/MAE. Check no future leakage, baseline and metric arithmetic, missing-year handling. | D1 audit and frozen schema; scripts/run.R (prediction section), built-in checks, docs/PREDICTION.md | codex/prediction | Uses shared data; coordinate years with T2, runner with T1 |
| D2 / Teammate 2 | Finalize source/exclusion audit and reproduction instructions; rerun data preparation from preserved raw sources and compare accepted keys/counts. | D1, I1; scripts/run.R (data preparation section), data/SOURCES.md | codex/data-reproduction | Coordinate input/path handling with T1 |
| S2 / Teammate 3 | Write interpretable cluster findings, limitations and one honestly evaluated AI suggestion; verify every reported value against saved output. | S1; docs/SEGMENTATION.md | codex/segmentation-findings | Provide results for T1 demo; discuss implications with T4 |
| P2 / Teammate 4 | Explain prediction errors, baseline comparison, limitations and one honestly evaluated AI suggestion. Report if regression fails to beat baseline. | P1; docs/PREDICTION.md | codex/prediction-findings | Provide results for T1 demo; no unsupported performance claims |
| I2 / Teammate 1 | Wire both modules, run complete journey on audited data, check outputs, document exact run/demo commands and actual check results. | I1, D2, S1, P1; scripts/run.R, scripts/run.R --check, README.md, AGENTS.md, PROGRESS.md | codex/integration-demo | Shared docs coordination; request module fixes from owners |

## Each teammate starts here

1. Teammate 1: confirm interfaces with T2, sketch runner argument/error handling, then implement I1 when a valid sample is ready.
2. Teammate 2: perform D1 first; settle data feasibility before the team commits to model details.
3. Teammate 3: inspect the source definitions and plan S1 evaluation; implement after D1 confirms adequate countries.
4. Teammate 4: plan temporal splits and the persistence baseline; implement P1 after D1 confirms enough consecutive years.

T3/T4 can prepare method notes during D1, but must not invent real observations or assume missing fields exist. All four review and practise explaining both methods for the oral defence.

## Shared-file coordination

T1 is the editor for README.md, AGENTS.md, PROGRESS.md and runner wiring. T2 owns data schemas/source documentation and proposes contract changes to T1; T3/T4 confirm downstream effects. T1 records agreed changes in CONTRACTS.md. Owners send handoff text rather than editing shared docs concurrently. Changes to dependencies require agreement; base R remains the default.

Use separate branches and clones, pull agreed interface changes before integration, and review diffs before merging. On a shared machine keep worker clones under Code/workspaces/; never commit that directory. Do not commit generated outputs or restricted downloads. Commit source metadata and reproducible acquisition instructions instead when redistribution is unavailable.

Handoff format: task and branch; changes/files; exact checks and results; remaining issues; contract/dependency impacts; next action for receiving owner. No product implementation is included in this planning setup.

## First draft handoff (2026-12-04)

A complete draft across D1/I1/S1/P1/I2 has been implemented at the user's request. Original task ownership remains the review allocation: T2 checks source definitions/coverage; T3 challenges clustering choices and profiles; T4 reviews temporal evaluation, collinearity and residuals; T1 reviews the runner and report integration. The initial implementation is not a substitute for each student's independent understanding or AI evaluation. No teammate's review is claimed complete.

## Coordination for the single script

All four owners now share scripts/run.R. Each owner edits only the labelled section for their task and its related checks. Teammate 1 integrates changes sequentially; concurrent workers still use separate branches and directories. The user authorised consolidation of the former modules and check file into this script.

## Current ownership: two linear scripts

This supersedes the earlier file allocation. T2 reviews the identical preparation/EDA sections in both scripts and coordinates changes to both. T3 owns the clustering section in scripts/problem1_segmentation.R. T4 owns the prediction section in scripts/problem2_prediction.R. T1 coordinates integration and documentation. Use separate branches/directories and avoid parallel edits to the same preparation block. There are no custom function definitions or shared R helper files. EV-02 refinements preserve this two-script ownership split and backward-compatible CSV schemas; report text/PDF synchronisation remains a separate follow-up phase.
