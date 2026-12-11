# Documentation index

Every page in `docs/`, one line each, grouped by who I wrote it for. The project README is [../README.md](../README.md).
Every claim in these pages is labelled **tested** (with the command and the result file) or **designed**.

## For a finance reviewer

| Page | What it holds |
|---|---|
| [insights.md](insights.md) | twelve findings from the model, each with its figure and its file |
| [reconciliation.md](reconciliation.md) | from the published file to the warehouse: the controls, the plan variance reconciliation, the known residuals |
| [pages.md](pages.md) | the fifteen report pages, what each shows, which filters are fixed, which test is behind each figure |
| [click-test.md](click-test.md) | the thirty steps I followed by hand in Desktop, and what happened |
| [manual-steps.md](manual-steps.md) | the clicks in Desktop that `pbir` cannot make (alt text bound to a measure, tab order), and how I check them after Save |
| [limitations.md](limitations.md) | the gaps I know about, what I designed and did not run, what I would do next |
| [open-questions.md](open-questions.md) | the questions about the data that I could not settle |
| [register.md](register.md) | every real, authored, derived and synthetic table, and why it cannot reach a real total |
| [data-sources.md](data-sources.md) | where each file comes from, what is committed and what is fetched |
| [data-dictionary/](data-dictionary/outturn.md) | one page per data set: [outturn](data-dictionary/outturn.md), [plans](data-dictionary/plans.md), [plan phasing](data-dictionary/plan-phasing.md), [statement](data-dictionary/statement.md), [annual restated](data-dictionary/annual-restated.md), [in-year raw](data-dictionary/inyear-raw.md), [organisation](data-dictionary/organisation.md), [current structure](data-dictionary/current-structure.md), [NHS trust accounts](data-dictionary/tac.md), [workforce](data-dictionary/workforce.md), [forecast returns](data-dictionary/forecast-returns.md), [allocation](data-dictionary/allocation.md) |
| [profiling/](profiling/oscar-inyear.md) | what I found in each source before I designed the load: [in-year](profiling/oscar-inyear.md), [annual extracts](profiling/oscar-annual-extracts.md), [annual budgets](profiling/oscar-annual-bud.md), [plan sources](profiling/plan-sources.md), [organisation keys](profiling/organisation-keys.md), [NHS trust accounts](profiling/tac.md), [workforce](profiling/workforce.md), [forecast returns](profiling/forecast-returns.md), [cross-checks and deflators](profiling/cross-checks-and-deflators.md) |

## For a BI engineer

| Page | What it holds |
|---|---|
| [model.md](model.md) | the semantic model: tables, relationships, measures, calculation groups, the analyzer rules |
| [model-reference.md](model-reference.md) | the reference of the model's objects, written from the open model |
| [model-testing.md](model-testing.md) | how a DAX test is written and compared with SQL, and how to add one |
| [performance.md](performance.md) | the slow measures before and after, with the rewrites that did not help |
| [security.md](security.md) | row-level and object-level security, and how the role cases are tested |
| [evidence.md](evidence.md) | the evidence ledger, what CI checks, the red and green run, the release workflow |
| [pipeline.md](pipeline.md) | the build pipeline, the stages, CI, the tests |
| [rebuild.md](rebuild.md) | how to rebuild it, and the tools and versions |
| [spikes/](spikes/desktop_capabilities.md) | what Desktop and the tools can and cannot do: [Desktop](spikes/desktop_capabilities.md), [report authoring](spikes/pbir_coverage.md), [environment](spikes/environment.md), [CI](spikes/ci.md) |

## For an architect

| Page | What it holds |
|---|---|
| [architecture.md](architecture.md) | the flow from source to report, and what is built on it; the picture is [images/architecture.svg](images/architecture.svg) |
| [productionisation.md](productionisation.md) | a design for the Power BI service and Fabric, **designed, not run** |
| [adr/](adr/README.md) | the twelve decision records |
| [scale.md](scale.md) | the 100-million-row replica and the composite model |
| [analysis-services.md](analysis-services.md) | the partition side-car on Analysis Services |
| [excel.md](excel.md) | the Excel PivotTable over the model |
| [beyond-the-report.md](beyond-the-report.md) | the table of the scale, side-car and Excel results |
