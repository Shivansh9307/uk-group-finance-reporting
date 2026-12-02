# Rebuild it, and the tools I used

## How to rebuild it

You need a Windows machine with Power BI Desktop, SQL Server 2022 (the Developer edition is free) and [uv](https://docs.astral.sh/uv/).
The pipeline needs Python 3.14, which uv finds or fetches.

```
# 1. every committed file equals its sha256 in the manifest
uv run --project pipeline ukfr fetch --verify

# 2. build the warehouse from the files in git (the 31 in-year releases, Estimates and PESA)
uv run --project pipeline ukfr build --scope committed --recreate --yes

# 3. the tests, and the evidence ledger
uv run --project pipeline pytest -q
uv run --project pipeline ukfr ledger check
```

The build reads `UKFR_SQL_*` environment variables (server, database, an optional SQL login); the default is the instance
`localhost`, database `UKGroupFinance`, Windows authentication. A scratch database is `UKFR_SQL_DATABASE=<name>`. All the
variables and options are in [docs/pipeline.md](pipeline.md#run-it-locally).

The full run of the tests, which counts the scale and side-car tests too, needs the full-scope database with the replica built
into it and `UKFR_REQUIRE_DB=1 UKFR_REQUIRE_SCALE=1` set: `uv run --project pipeline pytest -q`.

The full scope adds the restated annual files, the Public Spending Statistics, the OSCAR Plans, the NHS trust accounts, the
departmental workforce files and the forecast returns, which are downloaded, not in git: set `UKFR_DATA_DIR` to a folder, run `ukfr fetch`, then `ukfr build --scope full --recreate --yes`
([docs/data-sources.md](data-sources.md#running-it)). The model's data-controls tables need this scope.

The three parts beyond the report are optional and each is described in its own page:

```
# the 100-million-row replica and the two views the scale model reads (the load took 179.5 s here)
uv run --project pipeline ukfr scale build --factor 152
# the Analysis Services side-car: needs the local Analysis Services instance running (I never start or stop it from the tools)
uv run --project pipeline ukfr as-sidecar create --cutoff 202602 --recreate --grant-read-to "NT SERVICE\MSSQLServerOLAPService"
powershell.exe -NoProfile -File tools\deploy_as.ps1 -Action Deploy
# the Excel PivotTable: with model/UKGroupFinance.pbip open in Desktop and refreshed
powershell.exe -NoProfile -File tools\build_excel_pivot.ps1 -Screenshot screenshots\14_excel_pivot.png -CellsCsv evidence\excel\pivot_cells.csv
```

The first is [docs/scale.md](scale.md), the second [docs/analysis-services.md](analysis-services.md) (which also
lists what it leaves on the machine: a SQL login, four databases) and the third [docs/excel.md](excel.md).

The model and report are read by Power BI Desktop alone:

1. Open `model/UKGroupFinance.pbip` in Desktop. Its parameters `Server` and `Database` point at `localhost` and
   `UKGroupFinance`.
2. Refresh the data. Desktop does not keep it between sessions, so I refresh through the engine:
   `powershell.exe -NoProfile -File tools\run_dax.ps1 -Refresh` (Windows PowerShell 5.1).
3. The first read of the deflator and CPI files over the web may ask once for anonymous access; only the person at the keyboard
   can answer it.
4. To rerun the DAX tests and compare them with SQL: `powershell.exe -NoProfile -File tools\run_dax_tests.ps1 -Refresh`, then
   `uv run --project pipeline ukfr dax-compare` ([docs/model-testing.md](model-testing.md#run-the-suite)). The order for
   refreshing all the evidence is in [docs/evidence.md](evidence.md#how-to-refresh-it).

## Tools and versions

| Tool | Version | Used for |
|---|---|---|
| Power BI Desktop (Microsoft Store build) | 2.159.1231.0 | the model and report; compatibility level 1702; no service |
| SQL Server Developer | 2022, 16.0.1000.6 | the warehouse |
| Python with uv | 3.14, uv 0.12 | `pipeline/`: fetch, read, load, evidence tooling |
| Tabular Editor 2 | 2.29.0 | model scripts, and the Best Practice Analyzer in CI (63 rules: 48 standard and 15 mine) |
| DAX Studio command line (`dscmd`) | 3.6.2 | DAX queries, benchmarks and the VertiPaq export |
| `pbir` command line | 0.9.33 | the only tool that writes the report |
| Fab Inspector command line | 4.0.0 | report rules in CI |
| SQL Server Analysis Services (Tabular), the instance that came with SQL Server Developer | 16.0.42.209 | the partition side-car; no service of Power BI |
| Microsoft Excel (Office 16 desktop) with the MSOLAP provider, driven through COM | 16.0 | the PivotTable over the model (`tools/build_excel_pivot.ps1`) |

The environment is recorded in [docs/spikes/environment.md](spikes/environment.md), and what Desktop can and cannot do in
[docs/spikes/desktop_capabilities.md](spikes/desktop_capabilities.md) and
[docs/spikes/pbir_coverage.md](spikes/pbir_coverage.md); CI is described in [docs/spikes/ci.md](spikes/ci.md).
