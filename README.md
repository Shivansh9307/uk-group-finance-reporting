# UK Group Finance Reporting

UK central government reported as a corporate group: one SQL Server warehouse, one Power BI model and a 15-page report, with the numbers tied to the published files.

[![CI](https://github.com/Shivansh9307/uk-group-finance-reporting/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Shivansh9307/uk-group-finance-reporting/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Shivansh9307/uk-group-finance-reporting)](https://github.com/Shivansh9307/uk-group-finance-reporting/releases)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-green.svg)](LICENSE)
![Power BI Desktop, SQL Server 2022, TMDL and PBIR](https://img.shields.io/badge/Power%20BI%20Desktop%20%7C%20SQL%20Server%202022%20%7C%20TMDL%20%2B%20PBIR-F2C811)

## The business problem

What would UK central government look like if it reported like a corporate group? I treat HM Treasury's OSCAR II in-year releases
(31 of them, March 2019 to September 2026) as the ledger of one group: departments are business units and their arm's-length bodies
are the entities. The question is whether that ledger can be reported, reconciled to the published files and trusted the way a group
finance team would need: an income and expenditure statement, outturn against plan, restatements from release to release, real
terms, and a page of data controls. It is built and proved in Power BI Desktop alone: no Power BI service, no cloud.

## Headline numbers

| Check | Result | Evidence |
|---|---|---|
| Releases that tie to the published files, rows and exact sums | 31 of 31 | [file_control.csv](evidence/build/file_control.csv) |
| DAX tests that equal an independent SQL result | 133 of 133 | [dax_tests.csv](evidence/model/dax_tests.csv) |
| Security role cases that equal SQL | 173 of 173 | [rls_tests.csv](evidence/model/rls_tests.csv) |
| Plan variance cells, each with a verdict | 364 | [plan_variance_reconciliation.csv](evidence/full/plan_variance_reconciliation.csv) |
| Aggregation hit on 100 million rows | 0 statements sent to SQL Server | [aggregation_cases.json](evidence/aggregations/aggregation_cases.json) |

## What the numbers say

1. **The headline underspend is -1.3% on DEL, not -8.5%.** My first version set a voted limit (DEL) beside a forecast (AME) and
   showed -110.24bn. On DEL only, 2025-26 is -8.50bn on a plan of 645.98bn; AME is left out of the headline and reconciled
   apart. A mixed basis overstates the underspend. [Evidence](docs/insights.md#1-the-headline-underspend-is--13-on-del-not--85)
2. **AME is where the first look and the final figure part.** In 2024-25 resource AME is 471.2bn in the in-year files, 495.8bn in
   the annual file and 494.6bn in PESA December 2025, and the AME variance runs from 101.7bn to 125.2bn a year. Year-end
   provisions and impairments arrive after the in-year files stop. [Evidence](docs/insights.md#2-ame-is-where-the-first-look-and-the-final-figure-part)
3. **Defence capital DEL is 8.4% under plan in 2025-26, and an independent source agrees.** The Public Spending Statistics are
   within 0.3% of the outturn, so it is a real underspend and not a basis effect.
   [Evidence](docs/insights.md#3-defence-capital-del-is-84-under-plan-in-2025-26-and-an-independent-source-agrees)
4. **Paybill rose by 1.91bn in 2025-26, and the pay rate is most of it.** My bridge puts £1,546.4m in rate and £385.1m in volume,
   on the 76.8% of the paybill that I could map. It separates more staff from higher pay.
   [Evidence](docs/insights.md#4-paybill-rose-by-191bn-in-2025-26-and-the-pay-rate-is-most-of-it)
5. **The departments' own forecasts beat my simple methods once the flagged returns are out.** Their error is 31.4% with every
   return and 14.5% without the 268 flagged cells, and they are the most accurate of three methods in all five years (7.2% against
   14.4% and 10.6% in FY2021-22). A table that keeps unit errors says the opposite.
   [Evidence](docs/insights.md#5-the-departments-own-forecasts-beat-my-simple-methods-once-the-flagged-returns-are-out)

Seven more, including a source unit error and the NHS cash flow, are in [docs/insights.md](docs/insights.md).

## The report

![Executive summary: three panels, the 2025-26 variance to the DEL plan, the year-to-date variance to the phased plan and total outturn of all budgets, over outturn by year in 2025-26 prices and the ten largest departments](screenshots/01_executive_summary.png)

| | |
|---|---|
| <img src="screenshots/02_pnl_statement.png" width="440" alt="P&L statement"><br>**P&L statement**: the 39 lines of the group income and expenditure statement, with the prior year. | <img src="screenshots/03_variance.png" width="440" alt="Variance"><br>**Variance**: plan against outturn by Spending Review group as a bridge, and the reconciliation table. |
| <img src="screenshots/04_restatements.png" width="440" alt="Restatements"><br>**Restatements**: what each release changed, and the rows flagged as source errors. | <img src="screenshots/10_nhs_elimination_control.png" width="440" alt="NHS elimination control"><br>**NHS elimination control**: the sum of the provider accounts against the consolidated accounts I keyed by hand. |
| <img src="screenshots/11_pay_bridge.png" width="440" alt="Pay bridge"><br>**Pay bridge**: the paybill as volume, rate, mix, entry and exit. | <img src="screenshots/12_forecast_accuracy.png" width="440" alt="Forecast accuracy"><br>**Forecast accuracy**: the departments' forecasts against my run-rate and seasonal methods. |

All 15 pages, with the filters and the test behind each figure, are in [docs/pages.md](docs/pages.md). I followed the 30 steps of a
click test by hand in Desktop on one machine: 29 pass and 1 is observed, not verified
([click_test.csv](evidence/report/click_test.csv), [click-test.md](docs/click-test.md)). The 199 figures I read off the screenshots
equal the DAX test results ([screenshot_figures.csv](evidence/report/screenshot_figures.csv)).

## How it fits together

[![Architecture: sources, Python pipeline, SQL Server warehouse, Power BI model and report, with the tests and CI around them](docs/images/architecture.png)](docs/images/architecture.svg)

- Python fetches, parses and loads, and decides nothing about a number.
- Every business transform is T-SQL under [sql/](sql/README.md).
- The model reads one view per table and reshapes nothing.
- The report is built with the `pbir` command line only; no report file was edited by hand.

The flow as text and what is built on it: [docs/architecture.md](docs/architecture.md).

## Engineering highlights

| Capability | What I built | Evidence |
|---|---|---|
| Restatements | A revision-delta fact: a release adds rows and never edits one, and an as-at measure rebuilds any release | [ADR 0004](docs/adr/0004-revision-deltas-not-stacked-snapshots.md), [delta_invariant.csv](evidence/build/delta_invariant.csv) |
| Organisation history | A Type 2 organisation dimension on a durable key, with authored overrides | [ADR 0005](docs/adr/0005-type-2-organisation-and-durable-key.md) |
| Plan grain | A plan is compared only at the grain it is published at, enforced by DAX user-defined functions | [ADR 0006](docs/adr/0006-plan-grain-and-the-grain-guard.md) |
| Model design | Calculation groups and dynamic format strings for display unit, time and scenario | [model.md](docs/model.md), [format_strings.csv](evidence/model/format_strings.csv) |
| Security | Row-level and object-level security, tested against SQL for 173 role cases | [security.md](docs/security.md), [rls_tests.csv](evidence/model/rls_tests.csv) |
| Evidence ledger | A ledger of 1016 files that CI checks, because a hosted runner cannot run DAX; a one-measure commit turned only that job red | [evidence.md](docs/evidence.md#the-red-and-the-green-run), [ADR 0008](docs/adr/0008-evidence-ledger-not-dax-in-ci.md) |
| Negative controls | Three planted errors that the build must catch, and a restore that must go green | [reconciliation.md](docs/reconciliation.md#the-negative-control) |
| Independent recompute | Rows and exact sums of every release recomputed without the readers' code | [inyear_independent_control.csv](data/audit/inyear_independent_control.csv) |
| Composite model | DirectQuery detail with an Import aggregation; hits and misses traced with Extended Events | [aggregation_cases.json](evidence/aggregations/aggregation_cases.json), [ADR 0010](docs/adr/0010-composite-model-with-a-month-aggregation.md) |
| Refresh policy | The policy stored in the model; the date filter of the partition query shown reaching SQL Server | [xe_refresh_agg.csv](evidence/aggregations/xe_refresh_agg.csv) |
| Analysis Services | Monthly partitions, a month closed, three databases deployed, every year tied to SQL | [evidence/as/](evidence/as/), [ADR 0011](docs/adr/0011-analysis-services-side-car-not-incremental-refresh.md) |
| Model rules | 63 Best Practice Analyzer rules, 15 of them mine, run on every pull request | [bpa_counts.csv](evidence/bpa/bpa_counts.csv), [model.md](docs/model.md) |
| Report as code | 15 pages built and validated through the `pbir` command line | [pages.md](docs/pages.md), [tools/build_report.sh](tools/build_report.sh) |
| Excel | A PivotTable over the model with 924 cells, each equal to a DAX test | [pivot_cells.csv](evidence/excel/pivot_cells.csv), [excel.md](docs/excel.md) |
| Performance | Rewrites timed before and after, including the rewrites that did not help | [performance.md](docs/performance.md) |

## How I know the numbers are right

- **Every file is checked as it loads.** Rows read, loaded and quarantined equal the publisher's counts, the exact sum equals the
  control sum with tolerance 0, and a second control recomputes both without the readers' code.
  **Tested**: [reconciliation.md](docs/reconciliation.md#the-chain-source-by-source).
- **A control that cannot fail is not a control.** CI plants three errors in a throwaway database and requires the controls to go
  red, then green. **Tested**: [reconciliation.md](docs/reconciliation.md#the-negative-control).
- **The model is tested against the warehouse.** Each DAX test returns a grid from the open model; a SQL query that shares nothing
  with it returns the same grid. **Tested**: [model-testing.md](docs/model-testing.md).
- **The real facts are pinned.** Nothing derived, authored or synthetic can move a real total unnoticed
  ([register.md](docs/register.md), [real_fact_totals.csv](evidence/expected/real_fact_totals.csv)). The full list is in
  [evidence.md](docs/evidence.md#how-i-know-the-numbers-are-right-the-full-list).

## Taking it to the Power BI service

**Designed, not run.** I have no tenant and no capacity, so the service route is a design checked against Microsoft's documentation,
not against a service: deployment pipelines, tests over the XMLA endpoint in place of the evidence ledger, and an incremental
refresh policy in place of my own partition command. The blueprint is [docs/productionisation.md](docs/productionisation.md) and
the decision is [ADR 0012](docs/adr/0012-productionise-on-fabric-designed-not-run.md).

## Read more

| Reader | Start here |
|---|---|
| Finance reviewer | [insights](docs/insights.md), [reconciliation](docs/reconciliation.md), [pages](docs/pages.md), [limitations](docs/limitations.md) |
| BI engineer | [model](docs/model.md), [model-testing](docs/model-testing.md), [performance](docs/performance.md), [security](docs/security.md), [evidence](docs/evidence.md) |
| Architect | [architecture](docs/architecture.md), [productionisation](docs/productionisation.md), [decision records](docs/adr/README.md), [scale](docs/scale.md), [analysis-services](docs/analysis-services.md) |

Every page is listed in [docs/README.md](docs/README.md).

## Run it

You need Windows with SQL Server 2022 Developer and [uv](https://docs.astral.sh/uv/), and Power BI Desktop for the model and report.

```
uv run --project pipeline ukfr fetch --verify                          # every committed file equals its sha256
uv run --project pipeline ukfr build --scope committed --recreate --yes   # the warehouse, from the files in git
uv run --project pipeline pytest -q                                    # the tests
uv run --project pipeline ukfr ledger check                            # the evidence ledger
```

The full scope, the optional scale, Analysis Services and Excel parts, and the tool versions are in [docs/rebuild.md](docs/rebuild.md).

## Limits

I could not explain seven plan cells (each under 1bn), the capital DEL gap against the Public Spending Statistics, or the DSIT
hold-out; all three are named with their evidence in [docs/limitations.md](docs/limitations.md).

## Data and licence

All source data is public sector information under the Open Government Licence v3.0; sources and attribution are in [DATA_LICENCES.md](DATA_LICENCES.md).
The code is released under the MIT licence; see [LICENSE](LICENSE).
My design standard, [standards/design-rules.md](standards/design-rules.md), and the IBCS notes it builds on, [standards/ibcs.md](standards/ibcs.md), adapt the IBCS Standards and are under CC BY-SA 4.0, not MIT.
