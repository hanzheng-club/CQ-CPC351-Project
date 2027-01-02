# Sources and audit

Two OWID CSV exports downloaded 2026-12-04, with matching JSON metadata, are the raw inputs. Do not modify them.

- electric-car-sales-share.csv: Entity, Code, Year, Share of new cars that are electric; percent of new passenger car sales, BEV plus PHEV.
- share-car-stocks-electric.csv: Entity, Code, Year, Share of car stocks that are electric; percent of passenger cars in use, BEV plus PHEV.
- https://ourworldindata.org/electric-car-sales
- https://ourworldindata.org/grapher/electric-car-sales-share
- https://ourworldindata.org/grapher/share-car-stocks-electric
- Underlying source: International Energy Agency, Global EV Outlook; https://www.iea.org/data-and-statistics/data-tools/global-ev-data-explorer

Both JSON files give percent units and 2010-2025 coverage. The chart-level citation says Global EV Outlook 2026 but column-level citation says 2025; preserve this discrepancy and confirm the edition before final submission. OWID's current article attributes its data to the 2026 release. IEA explorer indicates CC BY 4.0; cite IEA and OWID, and confirm the exact export's reuse terms before redistribution.

Audited source labels with regional aggregates are World, Europe, European Union (27), Rest of World. These are explicitly excluded, not treated as countries. All remaining observed labels were inspected; preserve their supplied three-letter codes. Newly added sources require another audit.

Full outer merge on Code and Year: 817 raw sales rows, 672 raw stock rows, 121 aggregate source rows excluded, 769 unique country-year rows for 60 countries (2010-2025). There are 12 missing sales shares and 158 missing stock shares after merging; 599 complete rows. No missing shares are replaced with zero. No duplicate country-year keys or out-of-range observed shares passed validation. Complete 2025 coverage is 45 countries. Data is an uneven sample, not all countries worldwide.

Reproduction: run `scripts/problem1_segmentation.R` and `scripts/problem2_prediction.R` with `data` as the first argument and a fresh output folder as the second. `accepted_data.csv` is the canonical merged table, `coverage.csv` is its audit, and `year_coverage.csv` shows full-dataset sample counts by year. No projections were imported. Original source files remain directly under `data/` for compatibility with the user's downloads.
