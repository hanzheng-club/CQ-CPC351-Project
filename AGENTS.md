# Agent instructions

Read README.md, docs/CONTRACTS.md, docs/TASKS.md, and PROGRESS.md; inspect the relevant files and Git status before editing. These docs describe a planned basic R project, not an existing implementation.

- Work only on the human owner's assigned task. Preserve unrelated edits and existing data. All development for this chat stays under the designated Code directory.
- Use ordinary Git and the teammate's existing agent runtime. Each concurrent worker needs a separate branch AND working directory. Prefer one clone per teammate on their own machine. On a shared machine, place separate clones beneath Code/workspaces/; never share a working checkout. Do not run agents against the same branch directory.
- Branch names and file ownership are in docs/TASKS.md. Integrate through reviewed branches in dependency order; do not force-push or change another person's branch. Do not commit or push unless your human requests it.
- Keep code readable for basic R users: explicit functions, read.csv/write.csv, stats::kmeans and stats::lm, no extra frameworks. No third-party dependency without a documented proposal to the team.
- Before changing shared schemas, function signatures, outputs, dependencies, or owned files, flag the proposed change and downstream effects to the human owner. Update contracts and obtain affected owners' agreement before implementing it. Do not silently change units or feature definitions.
- Use only information available at prediction time. Split by target year; fit preprocessing on training rows. Never substitute missing EV values with zero. Never use scenario projections as observed outcomes.
- Run checks relevant to the changed behaviour. Report exact commands and outcomes, including failures and checks that could not run. Do not claim the product runs while only docs exist.
- Hand off with: task/branch, changed files and behaviour, actual verification, unresolved issues, contract impacts, and what teammates should do next. Record significant status in PROGRESS.md through its coordinator; avoid competing edits to that shared file.

## Verification

README.md contains verified R runtime commands and the local absolute-path fallback. Run them before implementation. For documentation changes use `git diff --check` and inspect the changed paths with `git status --short`. There is no test suite or product entry point yet.

When the first script exists, its owner must add a real smoke command here and in README.md. Use base R stopifnot checks for meaningful failures: duplicate keys, invalid shares, missing required columns, year leakage, cluster reproducibility, and baseline/error calculations. Tiny fabricated fixtures are allowed only as clearly labelled tests, never as the analytical dataset. Avoid a test framework until needed.

## Current implementation checks

From the repository root after the draft-01 run: `Rscript checks/smoke.R`. See README for the local absolute-path Rscript fallback and the real runner invocation. Product modules now exist; earlier planning-only statements above are historical. Read PROGRESS.md for the current status.
