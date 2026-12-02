# Blueprint: taking this project to the Power BI service and Fabric

Everything on this page is **designed, not run** ([ADR 0002](adr/0002-power-bi-desktop-only.md)). I have no tenant, no capacity
and no service principal. The left column of each table is what I tested in Desktop, with the file. The right column is a design
I checked against Microsoft Learn (pages at the end), not against a service. The decision is in
[ADR 0012](adr/0012-productionise-on-fabric-designed-not-run.md).

## Today and in the service

| Today (tested in Desktop, with file) | In the service (**designed**) |
|---|---|
| The `Server` and `Database` parameters in `model/UKGroupFinance.SemanticModel/definition/expressions.tmdl`; every table is one `Sql.Database(Server, Database)` view | One deployment pipeline, a parameter rule per stage for `Server` and `Database`. Learn says data source rules do not work on a parametrised source, so parameters are the right tool here. Rules cannot be made in the Dev stage, and I own the model so I can make them |
| The scale model's refresh policy: basic, year granularity, one incremental year, `RangeStart`/`RangeEnd`; the date filter reaching SQL Server is tested ([evidence/aggregations/xe_refresh_agg.csv](../evidence/aggregations/xe_refresh_agg.csv)); Desktop never applies it ([performance.md](performance.md#the-refresh-policy)) | The service makes the yearly partitions at the first refresh and refreshes the last year. See "Why the revision deltas suit it" below |
| `tools/deploy_as.ps1`: Tabular Editor 2 `-D` to `_dev`, `_test`, `_prod` on a local Analysis Services instance, one SQL source for all three ([analysis-services.md](analysis-services.md)) | Deployment pipelines Dev, Test, Prod, one workspace each, with rules for the source of each. The same three stages, but real ones: three sources, not one |
| Roles `Department Analyst` and `Restricted Viewer`, 173 of 173 cases passing with an invented user map ([security.md](security.md)) | Entra ID security groups as role members. Viewers get the app audience. Admins, members and contributors bypass the roles on a model they can edit, so report readers are never given a workspace role above viewer |
| The evidence ledger, because CI has no engine to run DAX ([ADR 0008](adr/0008-evidence-ledger-not-dax-in-ci.md)) | CI runs `tests/dax` and the role cases against the Test workspace over the XMLA read-write endpoint as a service principal. The ledger stays as a second check on the committed files |
| BPA in the `model-bpa` job on the real model | Unchanged. It becomes a gate that must pass before `deploy-test` starts |
| The Analysis Services side-car, 100 monthly partitions made by my own command ([ADR 0011](adr/0011-analysis-services-side-car-not-incremental-refresh.md)) | Retired. The refresh policy makes and rolls the partitions, so I would not keep a hand-made set beside it |

### Why the revision deltas suit it

`Fact Outturn` holds revision deltas ([ADR 0004](adr/0004-revision-deltas-not-stacked-snapshots.md)): a release adds one row
per changed line and never edits an earlier row. A release only touches its own financial year (**tested**: `sql/tests/303`).
So a new release appends rows to the current year's partition, and the closed years do not need reprocessing. That is the
shape incremental refresh wants. Exceptions I know of, all **designed**:

- The fact view carries `period_key`, not a date. A policy needs a date/time column for `RangeStart` and `RangeEnd`, so I would
  add the period start date to the view, as the scale aggregation view already has.
- A rebuild that changes organisation versions or keys ([ADR 0005](adr/0005-type-2-organisation-and-durable-key.md)) can
  change rows in closed years. That needs a refresh of the named partitions over XMLA, not the scheduled one.
- Learn says republishing from Desktop removes the partitions and their data. I would deploy metadata only, and I tested a
  related thing locally: a deploy with `-P` replaces partitions, `-KeepPartitions` keeps them ([ADR 0011](adr/0011-analysis-services-side-car-not-incremental-refresh.md)).

## Source control and release

All **designed**.

1. Git integration on the Dev workspace, connected to a feature branch of this GitHub repository. Learn lists GitHub, and lists
   the semantic model and the report as supported items, with the semantic model still marked preview. The `model/` folder
   already holds the TMDL and PBIR files it reads.
2. Merge to `main` runs the existing four jobs. A new job `deploy-test` then deploys the model to the Test workspace.
3. `deploy-prod` waits for a manual approval on a GitHub environment, then deploys to Prod.
4. Deployment is either Tabular Editor 2 `-D` to the workspace's XMLA address (I already use `-D -O -C -E -W`), or the
   deployment pipelines REST APIs, which Learn documents for automation. `fabric-cicd` is an alternative I have not checked
   on Learn and would not rely on before I had read its own documentation.
5. The service principal: an Entra app registration; the tenant setting "Service principals can call Fabric public APIs"
   limited to one security group that holds it; the XMLA setting on the tenant; XMLA read-write on the capacity; the
   principal added to the workspace as Member or Admin; its secret in the GitHub environment secrets, never in the repository.
   Learn says a service principal cannot be a role member and does not work with RLS or OLS, so the role cases connect with the
   `Roles` property (the principal is a workspace admin, who need not be in the role), and the case list needs real test
   accounts in place of my invented user map. That is a rewrite of `tools/run_rls_tests.ps1` I have not done.

## Data and refresh

- **Option A (designed): the SQL Server warehouse stays where it is.** An on-premises data gateway, installed on a Windows
  machine that can reach it, lets the service run a scheduled refresh of the Import model after each HM Treasury
  publication. Learn: the gateway makes outbound connections only. `ukfr build` stays the way the warehouse is made.
- **Option B (designed): Fabric.** A Lakehouse holds the raw files and the sha256 manifest. A Fabric Warehouse runs the
  `sql/` transforms. One Data Pipeline runs: fetch, build, controls (any failing control stops the run), semantic model
  refresh, DAX smoke tests, alert. I grepped `sql/` for what it uses that Learn's Warehouse pages restrict:

| In `sql/` | Fabric Warehouse, per Learn (designed) |
|---|---|
| `PRIMARY KEY`, `UNIQUE`, `FOREIGN KEY` enforced; `CHECK` | Keys are accepted only as `NOT ENFORCED`, so the loader would have to prove them (I already have tests for keys). `CHECK` is not mentioned on the page: to test |
| `decimal(38,31)` in the raw exact amounts and `decimal(38,x)` elsewhere | `decimal` is supported; I have not found its precision limit on the pages I read: to test |
| `nvarchar`, `tinyint` (many files) | Not supported for tables: `varchar` and `smallint` instead, so a rewrite of the table definitions |
| `CLUSTERED COLUMNSTORE INDEX` (7 files) | Not mentioned: storage is managed by the service, so I would drop the statements and test the result |
| `#temp` tables (7 files) | Session-scoped temp tables are supported |
| `MERGE`, `IDENTITY`, `SEQUENCE` | I found no `MERGE` statement and no `IDENTITY` or `SEQUENCE` in `sql/`; Learn lists `MERGE` and identity columns as supported |
| `sp_addextendedproperty`, `STRING_AGG`, `CROSS APPLY`, window functions | Not on the page I read: to test one by one |
| Triggers, synonyms, recursive queries | Not supported. I have not checked whether any CTE of mine is recursive |

Which first: Option A. It changes no SQL, so the DAX tests and the full-scope expected values stay valid and I would prove
the service first (deployment, rules, security, refresh). Option B rewrites table definitions and moves every control, which is
a second project on top of the first.

Import stays for the main model ([ADR 0003](adr/0003-import-not-directquery.md)). Direct Lake is a candidate only for the
100-million-row scale fact ([ADR 0010](adr/0010-composite-model-with-a-month-aggregation.md)). Learn says Direct Lake tables
have no model partitions and no user-defined aggregations, so it would replace the month aggregation I built, not sit
beside it, and it needs a Fabric capacity. I did not test Direct Lake.

## Governance and operations

All **designed**; no prices, sizes or timings.

- Sensitivity labels from Microsoft Purview Information Protection on the model and the report. Learn says this needs Purview
  licensing.
- Endorsement: promoted in Dev and Test, certified in Prod, by me as the owner.
- Lineage and impact analysis from the workspace lineage view, before I change a table the report uses.
- Refresh failure alerts: an alert step in the Data Pipeline, and the monitoring hub for the history.
- The activity and audit log through Purview Audit. Learn lists the XMLA operations that are logged, so my CI's connections
  would show there.
- Capacity monitoring with the Capacity Metrics app.

## What I would change in the repo first

All **designed**.

1. Add the period start date to `dw.v_model_fact_outturn` and a `RangeStart`/`RangeEnd` policy to the real model, with a test.
2. Replace the invented user map in `tools/run_rls_tests.ps1` input with test accounts, and connect with `Roles`.
3. Point `tools/deploy_as.ps1` at a workspace XMLA address, keeping `-D -O -C -E -W`, and leave `-P` out.
4. Add `deploy-test` and `deploy-prod` jobs to `.github/workflows/ci.yml`, after `model-bpa`.
5. Add a job that runs `tests/dax` against Test and compares with `tests/expected`.
6. Keep `ukfr ledger check` as it is.
7. Parameter rules per stage, written down in `docs/`, since a rule lives in the pipeline and not in the repository.

## What this does not prove

- No step here ran. Every feature name and limit comes from the Learn pages below and could have changed.
- It says nothing about speed, cost or capacity size.
- My role cases passed on the local engine as me ([security.md](security.md)); how they behave behind Entra ID I do not know.

## Microsoft Learn pages used

- [Git integration overview](https://learn.microsoft.com/en-us/fabric/cicd/git-integration/intro-to-git-integration)
- [Deployment pipelines overview](https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/intro-to-deployment-pipelines)
- [Deployment rules](https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/create-rules)
- [Incremental refresh overview](https://learn.microsoft.com/en-us/power-bi/connect-data/incremental-refresh-overview)
- [XMLA endpoint](https://learn.microsoft.com/en-us/fabric/enterprise/powerbi/service-premium-connect-tools)
- [Service principals with XMLA](https://learn.microsoft.com/en-us/fabric/enterprise/powerbi/service-premium-service-principal)
- [On-premises data gateway](https://learn.microsoft.com/en-us/data-integration/gateway/service-gateway-onprem)
- [Warehouse T-SQL surface area](https://learn.microsoft.com/en-us/fabric/data-warehouse/tsql-surface-area) and [data types](https://learn.microsoft.com/en-us/fabric/data-warehouse/data-types)
- [Direct Lake overview](https://learn.microsoft.com/en-us/fabric/fundamentals/direct-lake-overview)
- [Governance and compliance](https://learn.microsoft.com/en-us/fabric/governance/governance-compliance-overview)
