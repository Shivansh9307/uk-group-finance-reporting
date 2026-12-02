# Architecture

The picture is [images/architecture.svg](images/architecture.svg). The diagram below is the same flow in text, and the paragraphs after it say what is built on the ledger.

## How it fits together

```mermaid
flowchart LR
  subgraph SRC["Published sources, Open Government Licence"]
    S1["HM Treasury OSCAR II in-year releases<br/>Estimates, PESA, Spending Review tables<br/>OSCAR annual and forecast files"]
    S3["NHS trust accounts<br/>departmental workforce files"]
    S2["HM Treasury GDP deflators<br/>ONS CPI"]
  end
  subgraph PIPE["pipeline/ (Python, uv)"]
    P1["fetch and verify sha256<br/>read, check, bulk load"]
  end
  subgraph DB["SQL Server 2022: UKGroupFinance"]
    D1["raw, stg, quarantine"]
    D2["dw: star schema, revision-delta fact"]
    D3["audit: control tables"]
    D4["authored, synthetic: labelled, never in a real total"]
    D1 --> D2
    D2 --> D3
  end
  M["Import semantic model, TMDL<br/>model/UKGroupFinance.SemanticModel"]
  R["PBIR report, 15 pages<br/>model/UKGroupFinance.Report"]
  S1 --> P1 --> D1
  S3 --> P1
  D4 --> D2
  D2 --> M
  D3 --> M
  S2 -. "read by Power Query" .-> M
  M --> R
  subgraph EXT["Also built and tested"]
    X1["Scale replica (100M rows) and<br/>composite scale model"]
    X2["Analysis Services side-car:<br/>monthly partitions"]
    X3["Excel PivotTable over the model"]
  end
  D2 --> X1
  D2 --> X2
  M --> X3
  subgraph CHK["Tests and CI around it"]
    T1["sql/tests: assertions on every load"]
    T2["tests/dax vs tests/expected: model vs SQL"]
    T3["tests/rls: role cases vs SQL"]
    T4["evidence/ledger.json: hash of model and evidence"]
    T5["CI: model-bpa, evidence-ledger, pipeline-sql, report-checks"]
  end
  D2 -.- T1
  M -.- T2
  M -.- T3
  T2 --> T4
  T3 --> T4
  T4 --> T5
```

Python fetches, parses and loads, and decides nothing about a number; every business transform is T-SQL under
[sql/](../sql/README.md). The model reads one view per table and does not reshape anything. The report is built with the `pbir`
command line only. How each stage works: [docs/pipeline.md](pipeline.md), [docs/model.md](model.md),
[docs/pages.md](pages.md), [docs/scale.md](scale.md), [docs/analysis-services.md](analysis-services.md) and
[docs/excel.md](excel.md). Where each source comes from: [docs/data-sources.md](data-sources.md).

## What is built

What would UK central government look like if it reported like a corporate group? I treat HM Treasury's OSCAR II in-year
releases (31 of them, March 2019 to September 2026) as the ledger of one group: departments are business units and their
arm's-length bodies are the entities. On that ledger I built the reporting a group finance team would ask for: an income and
expenditure statement, outturn against plan and against a phased plan, how each figure was restated from release to release,
everything in real terms, and a page of data controls. The plans come from the Estimates and PESA tables, the deflators from
HM Treasury and the CPI from the ONS.

More parts sit on that ledger. The NHS trusts and foundation trusts, the one part of the group with statutory accounts,
add a balance sheet with its restatements, an indirect cash flow set against the published one, and a control of the sum of
their accounts against the consolidated NHS provider accounts. The departmental workforce files add a bridge of the paybill
into volume, rate and mix, and the departments' own monthly forecast returns are scored against two forecasts of mine. An
allocation rule of mine spreads one real pool by payroll full-time equivalent, with a synthetic what-if on top. I also tested the
design at scale (a 100-million-row copy of the fact behind a composite model with an aggregation), on a local Analysis Services
instance (partitions that close a month) and from Excel (a PivotTable over the model).

It is one SQL Server warehouse, one Power BI semantic model and one report with 15 pages, built and proved in Power BI Desktop
alone: no Power BI service, no cloud.

I wrote it so that a reader can check it. The totals tie to the published files, every claim in the docs points at the command
and the result file behind it, and where the source is wrong or I could not explain a gap I say so and leave the number in
view.
