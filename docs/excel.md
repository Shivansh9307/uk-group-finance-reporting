# An Excel PivotTable over the model

Finance users open a model in Excel before they open anything else, so I checked that mine can be read that way. The
model open in Power BI Desktop runs its own local Analysis Services engine. Excel connects to it with an OLE DB
connection (the MSOLAP provider), builds PivotTables over the model's cube, and every cell can be compared with a DAX test
that SQL has already checked. Every claim below is labelled **tested** (with the command and the file that holds the
result) or **designed**.

![An Excel PivotTable of outturn by department of the current structure and financial year, in pounds thousand](../screenshots/14_excel_pivot.png)

## What it is

| Part | What it is |
|---|---|
| `tools/build_excel_pivot.ps1` | finds the engine of the open model (the way `tools/run_dax.ps1` does), starts Excel through COM, builds two PivotTables, reads the cells back, compares them with the expected values, takes the screenshot and saves the workbook |
| `excel/UKGroupFinance_pivot.xlsx` | the workbook it saved: sheet `Outturn` and sheet `Plan`, each a PivotTable over the cube `Model` |
| `evidence/excel/pivot_cells.csv` | one row per cell of the two PivotTables: the value in Excel, the expected value, the difference and a status |
| `screenshots/14_excel_pivot.png` | the grid of the `Outturn` sheet |

The two PivotTables:

| Sheet | Rows | Columns | Value | Expected values it is compared with |
|---|---|---|---|---|
| `Outturn` | Department Number and Department of the current structure | Financial Year | measure `Outturn` | `tests/expected/720_outturn_by_year_department.csv`, the expected values of DAX test 720, written by a SQL query over `dw.fact_outturn` |
| `Plan` | Spending Review Group and Plan Source Code | Financial Year | measure `Plan` | `tests/expected/722_plan_by_year_group_source.csv`, the expected values of DAX test 722, written by a SQL query over `dw.fact_plan` |

The measures are the model's own; the PivotTable adds no calculation. Amounts are pounds thousand, spending positive and
income negative, and the cells show them in the model's format string (`£3,372,477k`).

## How to run it

With the model open in Desktop and its data refreshed (`powershell.exe -NoProfile -File tools\run_dax.ps1 -Refresh`), from
the repository root, in Windows PowerShell 5.1:

```
powershell.exe -NoProfile -File tools\build_excel_pivot.ps1 -Screenshot screenshots\14_excel_pivot.png -CellsCsv evidence\excel\pivot_cells.csv -Workbook excel\UKGroupFinance_pivot.xlsx
```

The server and the database are read from the running Desktop process, so nothing about the engine is written in the
script; the port changes every session. The script closes the Excel it started and no other. It exits 1 if any cell
differs.

## Result (tested)

Run on 2 December 2026 against the model refreshed from the full-scope database, with Microsoft Excel from Office 16
(desktop) and the MSOLAP provider it brought with it:

| Sheet | Cells in the PivotTable | Cells in the expected values | Equal | Different | Only in one side |
|---|---:|---:|---:|---:|---:|
| `Outturn` | 537 | 537 | 537 | 0 | 0 |
| `Plan` | 387 | 387 | 387 | 0 | 0 |

A cell is equal when Excel's value and the expected value differ by less than 0.00005, a tenth of the precision of the
amounts; Excel holds a double, and the largest cell is 1,062,180,217 thousand, 13 significant digits with the four
decimals, within what a double carries. In fact every difference in the file is 0.0000. The comparison reads the cells from the sheet after the
PivotTable is built, so a PivotTable that showed a different grain, or left a cell out, would fail it. Result file:
[evidence/excel/pivot_cells.csv](../evidence/excel/pivot_cells.csv) (924 cells, every status `equal`).

The `Plan` pivot has no filter on the plan measure and no choice of plan source beyond the row field, so every cell is a
plan source at the grain it is published at, as in test 722. The report's headline uses DEL only; this pivot does not.

## What it does not prove

- It proves that the model can be read from Excel, and that the measures give the same cells there as in a DAX query. It
  says nothing about grand totals or subtotals: I switched them off and did not compare them. The plan grain guard
  ([ADR 0006](adr/0006-plan-grain-and-the-grain-guard.md)) can blank a plan total that spans plan sources, so I compared
  cells only.
- The connection uses my Windows identity on a local engine. I did not connect as a role, so row-level security was not
  tested from Excel (it is tested with `tools/run_rls_tests.ps1`, [security.md](security.md)).
- A published model read from Excel through the service ("Analyze in Excel") is **designed, not run**: no service is used.
- The workbook keeps the values the PivotTables showed. Its connection names the port and database of the session that
  built it, which have ended, so a refresh fails until the script is run again against an open model. I scanned the
  unzipped workbook (`docProps`, the connection, the sheets) for an author, a last-modified-by name, a path under a user
  folder and the machine name: none is there; the connection holds only `localhost`, a port and the database's identifier.
- The screenshot is taken from Excel's own window buffer (`PrintWindow`), cropped to the grid, so it shows neither the
  title bar (which holds the file name) nor the ribbon. The crop is set for a 1920 x 1080 screen at 150 per cent scaling; on
  another screen the crop parameters change.

## What I found

- A Power BI model is the cube named `Model` to Excel. The measure is `[Measures].[Outturn]` and a column is
  `[Table].[Column]`.
- I set the tabular layout and repeated every row label, and switched the totals off, so that each row of the sheet carries
  its own labels and the cells can be read back one row at a time.
- A department number such as `003` comes back from Excel as text and must be compared as text; a number that lost its
  leading zeros would match the wrong department, so the script compares department numbers as three digits.
- A screen capture of the Excel window caught Desktop instead, even with Excel set always on top; I did not find why.
  `PrintWindow` draws a window from its own buffer, did not depend on what lay over it, and is what the script uses.
