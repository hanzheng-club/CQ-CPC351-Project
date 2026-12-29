# Agent instructions

Read README.md, docs/CONTRACTS.md, docs/TASKS.md and PROGRESS.md, then inspect relevant code and Git status before editing. Development for this chat stays under Code.

- Use two independent, top-to-bottom base R scripts: scripts/problem1_segmentation.R and scripts/problem2_prediction.R. Do not introduce custom/anonymous function definitions, main() wrappers, source() helpers or third-party packages. Built-in R functions and plain loops are permitted.
- Keep edits within the assigned task. Preserve unrelated work and original data. Flag changes to shared data formats, dependencies or outputs before implementing them.
- Concurrent work uses separate branches and directories. Coordinate the repeated preparation sections across both scripts; do not share a working checkout.
- Validate source columns, keys, years and percentages. Never replace unavailable shares with zero or use future targets to fit earlier forecasts.
- Run the relevant script with a fresh output directory and inspect its actual results. Keep lightweight stopifnot checks for meaningful invariants. Record failures and checks that could not run.
- Handoff: changes, verification commands/results, remaining issues and effects on teammates. Update PROGRESS.md. Do not commit or push unless requested.

Verification commands are in README.md. The previous runner and --check mode have been removed; each script contains its own validation and assertions.
- Include spaces around infix operators and after commas in both scripts. Preserve colon sequences and $/index syntax according to standard R formatting.
- Separate numbered script sections with two blank lines before the heading and one after; leave blank lines between major analysis steps.
