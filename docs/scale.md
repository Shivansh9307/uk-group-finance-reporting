# The scale replica

`scale.fact_outturn` is a copy of the real outturn fact repeated 152 times, 100,100,208 rows, so that I can test a
model, a query or an aggregation against a fact of the size where design choices start to matter (DirectQuery,
aggregations, a composite model). The real fact has 658,554 rows; nothing about it needs 100 million rows, and this page
says plainly that the copy is a test rig and not data. Every claim is labelled **tested** (with the command and the result
file), **observed** (I saw it once or twice and kept no result file) or **designed** (not run).

## What it is, and what it is not

| It is | It is not |
|---|---|
| `dw.fact_outturn` repeated N times, every key and every amount unchanged, plus `replica_id` (0 is the real copy, 1 to N-1 are repeats) and `is_replica` | a forecast, a projection or a second source |
| labelled `SCALE REPLICA` in the table description, in the README register and in the schema it lives in (`scale`) | part of any real total: no table, view, model partition or report of the real warehouse names it |
| built by `ukfr scale build`, outside `ukfr build` | built by CI's normal build, by `--scope committed` or by `--scope full` |

Because the copies are exact, a total over all replicas is exactly N times the real total, to the last decimal. That is
the point of the choice. I considered adding noise to the amounts so that the replicas would look more like different data,
and decided against it: noise would give me a table whose totals cannot be checked, and a performance test does not need
varied values (the engine's compression is the one thing exact copies flatter, and I say so below). With exact copies the
tie is a test that can fail (`sql/tests/962`), and so is "replica 0 is the real fact row for row" (`sql/tests/963`).

## How it is built

```
uv run --project pipeline ukfr build --scope full --recreate --yes     # the warehouse, in a scratch database
uv run --project pipeline ukfr scale build --factor 152                # the replica
uv run --project pipeline ukfr scale build --target-rows 100000000     # the same, the factor chosen from the row count
```

`--database` names another database, `--out-dir` another place for the evidence file, and a database called
`UKGroupFinance` is refused without `--yes`.

- The SQL is in `sql/scale/`: `960_fact_outturn.sql` creates the table (a clustered columnstore index, a check constraint
  that keeps `is_replica` in step with `replica_id`, the descriptions) and `audit.scale_build`; `965_load_replicas.sql`
  fills it. Both files carry `-- scope: scale`, a scope that `ukfr build` never selects and that `ukfr scale build` selects
  alone (**tested**: `pipeline/tests/test_scale_files.py::test_only_the_scale_build_runs_the_scale_sql_files`).
- The load is set-based: one `INSERT ... SELECT` per block of 8 replicas straight from `dw.fact_outturn`, with `TABLOCK`,
  into a database in the SIMPLE recovery model, so the rows go into compressed row groups with minimal logging. Python only
  sets the factor (a session value the SQL reads) and runs the files; no row passes through it.
- The factor for about 100 million rows is the smallest N with N times 658,554 at or above 100,000,000, which is 152
  (151 times 658,554 is 99,441,654; 152 times it is 100,100,208). **Tested**: `pipeline/tests/test_scale_files.py`.
- `ukfr build` does not touch the replica: `audit.table_counts` leaves the `scale` schema out by name, and the export of
  the audit tables to `evidence/build` skips `audit.scale_build`, whose own file is `evidence/scale/scale_build.csv`.
  A database that holds the replica therefore writes the same files to `evidence/build` as one that does not.
  **Tested**: `pipeline/tests/test_scale.py::test_the_table_counts_rebuilt_with_the_replica_present_are_the_same_and_leave_the_replica_out`
  runs `sql/audit/090_table_counts.sql` again in a database that holds the replica, requires the counts to be unchanged and
  to name no scale table, exports every audit table to a temporary folder (never `evidence/build`), requires that no
  `scale_build.csv` is among them and, in a committed-scope database, that `table_counts.csv` equals the committed copy
  byte for byte. CI runs it after the factor-2 build.

## Result of the full-factor run (tested)

Command: `ukfr scale build --factor 152` in a database built with `ukfr build --scope full --recreate --yes`
(SQL Server 2022 Developer on the development machine, default instance, `max server memory` 8 GB). Result file:
[`evidence/scale/scale_build.csv`](../evidence/scale/scale_build.csv), which is `audit.scale_build` as the build wrote it, including the row-group counts. It is the second full-factor run
(the first, 175.1 s, was before the row-group columns existed); the load time varies by a few seconds between runs.

| Measure | Value |
|---|---:|
| Factor N | 152 |
| Rows in `scale.fact_outturn` | 100,100,208 |
| Rows in `dw.fact_outturn` | 658,554 |
| Total of `amount_delta` in the replica (GBP thousand) | 1,382,995,342,098.272 |
| Total of `amount_delta` in the real fact (GBP thousand) | 9,098,653,566.436 |
| The replica total divided by N | 9,098,653,566.436 (difference 0) |
| Load time (the insert loop) | 179.5 s |
| Table size, `sp_spaceused` reserved | 608.1 MB |
| Table size, `sp_spaceused` data | 593.8 MB |
| Row groups, and how many are compressed | 152 and 152 |

The size is small because the replicas are exact repeats: a columnstore index stores each distinct value once per row group
and run-length encodes the rest, and the replicas repeat the same values. A table of 100 million different
rows would be much larger. A performance test of storage size on this table says almost nothing; a test of query plans,
storage-engine scans and the shape of a composite model says what it should, and that is what the table is for. At
factor 2 on a database built with `--scope committed` (the CI path) the table holds 1,317,108 rows and is 8.1 MB. I
observed loads of 6.8 s and 7.5 s locally and 4.2 s in one CI run; these are observations, not a committed result file.

Total per fiscal year, real against replica divided by N. This is the output of one run of this query against the
full-factor database (**observed**, not a committed result file; `sql/tests/962` asserts the same tie, and a finer one, on every run):

```sql
SELECT r.financial_year,
       SUM(CASE WHEN s.replica_id = 0 THEN s.amount_delta END) AS real_total,
       CAST(SUM(s.amount_delta) / COUNT(DISTINCT s.replica_id) AS decimal(38,4)) AS scale_total_over_n,
       SUM(s.amount_delta) - COUNT(DISTINCT s.replica_id) * SUM(CASE WHEN s.replica_id = 0 THEN s.amount_delta END) AS difference
FROM scale.fact_outturn AS s JOIN dw.dim_release AS r ON r.release_key = s.release_key
GROUP BY r.financial_year ORDER BY r.financial_year;
```

| Financial year | Real total | Replica total / N | Difference |
|---|---:|---:|---:|
| 2018-19 | 749,955,441.0000 | 749,955,441.0000 | 0.0000 |
| 2019-20 | 968,856,707.0000 | 968,856,707.0000 | 0.0000 |
| 2020-21 | 1,139,607,242.0000 | 1,139,607,242.0000 | 0.0000 |
| 2021-22 | 1,236,285,677.0000 | 1,236,285,677.0000 | 0.0000 |
| 2022-23 | 1,006,364,326.5456 | 1,006,364,326.5456 | 0.0000 |
| 2023-24 | 1,160,485,035.6297 | 1,160,485,035.6297 | 0.0000 |
| 2024-25 | 1,227,863,150.0000 | 1,227,863,150.0000 | 0.0000 |
| 2025-26 | 1,293,643,283.2744 | 1,293,643,283.2744 | 0.0000 |
| 2026-27 | 315,592,703.9863 | 315,592,703.9863 | 0.0000 |

These are sums of revision deltas over every release of the year, so a year's figure is not the year's outturn (that is the
sum up to its last release); they are only the numbers the two tables must agree on.

## Tests

| Test | What it proves | Runs |
|---|---|---|
| `sql/tests/961_scale_replica_rows_are_n_exact_copies_of_the_real_rows.sql` | the row count is N times the real count; the replica ids are exactly 0 to N-1; each replica has the real row count, amount sum, key sums and row checksum; `audit.scale_build` records what the table holds | replica built |
| `sql/tests/962_scale_totals_per_release_year_and_control_budget_are_n_times_the_real_totals.sql` | for every release, financial year and control budget, rows and total are exactly N times the real ones (decimal), N being the factor `audit.scale_build` records, so a replica that never loaded fails; the same for each year and in total | replica built |
| `sql/tests/963_scale_replica_zero_is_the_real_fact_row_for_row.sql` | replica 0 against `dw.fact_outturn`, every distinct row with its multiplicity, `EXCEPT` in both directions | replica built |
| `sql/tests/964_nothing_in_the_real_warehouse_reads_the_scale_schema.sql` | no object outside the `scale` schema references it (`sys.sql_expression_dependencies`, check constraints excluded, plus the text of every module and every foreign key); this covers `dw`, `stg`, `audit` and every `dw.v_model_` view | always |
| `sql/tests/965_scale_table_is_labelled_a_replica_and_typed_like_the_real_fact.sql` | the description begins `SCALE REPLICA`; same columns and types as `dw.fact_outturn` plus the two replica columns; no float; `is_replica` agrees with `replica_id` (that keys and amounts are unchanged is 961 to 963) | replica built |
| `pipeline/tests/test_scale_files.py` | the scale files are run by nothing but `ukfr scale build`; the factor arithmetic; no SQL file, model file or report file names the schema; no model partition names the schema, by table name or as a `Schema = "scale"` navigation step, and the guard is itself tested on strings that must and must not match; the committed evidence file is consistent (rows equal N times the real rows, total equals N times the real total, at least 100 million rows, all row groups compressed, started from the real rows of the full build) | always |
| `pipeline/tests/test_scale.py` | the row count by the partition statistics (a second route), the index type and row groups (also against the audit row), the audit file against the table, and that the table counts and the audit export, rebuilt with the replica present, leave it out | replica built |
| `sql/tests/980_scale_detail_view_keeps_every_row_and_amount_and_is_labelled.sql` and `981_scale_aggregation_view_equals_a_recompute_of_the_replica_and_n_times_the_real_fact.sql` | the two views the scale model reads keep every row and amount of the replica; the aggregation view equals a recompute from the replica and N times the real fact, is decimal(19,4), and both are labelled | replica built |
| `pipeline/tests/test_scale_model.py` | the scale model's tables and measures are labelled, the modes are the composite design, the aggregation types equal the detail types, the policy filters RangeStart and RangeEnd, the scale DAX results equal 152 times the real expected values cell by cell, the hit and the misses agree, the traces show a hit that sent nothing to SQL Server and a miss that sent one statement, the refresh capture shows the date predicate | always |

A test marked `scale` skips when the replica is not built, and fails when `UKFR_REQUIRE_SCALE=1`. A single planted error
(one amount in one replica moved by 0.0001) made 961 and 962 fail, and a view over the replica made 964 fail, on a
factor-2 database (**observed** once by hand, not a committed test; I restored both and the tests passed again).

CI: the job `pipeline-sql` has one added step, `Scale replica at factor 2`, after the database tests. It runs
`ukfr scale build --factor 2` in the database the committed build just made and then `pytest -m scale` with
`UKFR_REQUIRE_SCALE=1`. A second call then reruns 821, 964, the register test and the audit export test with the replica present, so that the
exclusions they carry are exercised. The ordinary database-test step is now `pytest -m "db and not scale"`.

## Does the scale model need a replica-specific key?

No, for what I intend. A composite model that reads this table in DirectQuery with an Import aggregation table groups by
the real keys; the aggregation table is a sum, so the 152 copies collapsing into one aggregated row of 152 times the amount
is correct and is what the tie checks. The detail table keeps its 100 million rows for the queries that miss the
aggregation. `replica_id` is there to make the rows distinct and to let a query separate the real copy from the repeats.
If a later test needs a detail grain that does not collapse (for example a distinct count over a row key), `replica_id`
together with the existing keys is unique, so no real key has to change. I did not add a replica-specific release or
organisation key, because it would break the "every key unchanged" property that makes the tie exact.

## How the scale model reads it

The scale model is a separate semantic model, `model_scale/UKGroupFinanceScale.pbip` (TMDL for the model, one blank report page so that Desktop opens the project). It reads
`scale.v_model_fact_outturn` for the fact and the real `dw.v_model_*` dimension views for everything else, so the dimensions are those of the real model and only the fact is large. The real model, the real
report and every `dw.v_model_` view keep reading `dw.fact_outturn` only; test 964 and `pipeline/tests/test_scale_files.py` are what stop that changing by accident, and `pipeline/tests/test_scale_model.py` checks that nothing under `model/` names the scale model.

| Part | What it is | Status |
|---|---|---|
| `sql/scale/980_v_model_fact_outturn.sql` | the detail view: the replica with the keys the scale model relates to, no join and no filter | **tested**: `sql/tests/980`, rows, key sums and amount equal the table |
| `sql/scale/981_v_model_fact_outturn_month_agg.sql` | the aggregation view: month x department x account x release, 128,005 rows, `amount_delta` decimal(19,4), `row_count`, `period_start_date` | **tested**: `sql/tests/981`, one row per distinct key combination counted a second way, rows and amount add up, each year equals the replica summed on `dw.dim_period` and 152 times the real fact |
| `Fact Outturn (scale)` | DirectQuery on the detail view | **tested**: the misses in [performance.md](performance.md#scale-the-aggregation-the-refresh-policy-and-the-as-at-measure-on-100-million-rows) read it |
| `Fact Outturn Month Agg (scale)` | Import, hidden, user-defined aggregations (`GroupBy` x 4, `Sum`, `Count` of rows), a refresh policy | **tested**: hit, misses, tie and refresh folding in performance.md; the policy itself is stored and never applied in Desktop |
| The nine dimensions | the real views, Dual | **tested**: the hits go through Fiscal Year via Fiscal Period (a snowflake), Department, Account and Release |
| The refresh policy as the service would run it, partitions by year | `refreshPolicy` in TMDL | **designed, not run** (Desktop never materialises the partitions) |
| The model in the service, a gateway, an incremental refresh run | none | **designed, not run**: no service is used |

Its totals are checked against the real model's totals multiplied by N, never added to them (the per-year table is in performance.md). Tests: `tests/dax_scale/` with `tests/expected_scale/`, results in
`evidence/scale/dax_results/`, compared with `ukfr dax-compare --dax-dir tests/dax_scale --expected-dir tests/expected_scale --results-dir evidence/scale/dax_results --evidence evidence/scale/dax_tests.csv` (8 of 8 pass).
They are not in `tests/dax`, so the real model's tests, expected values and ledger are unchanged. The expected values come from `ukfr expected --dax-dir tests/dax_scale --sql-dir tests/expected_scale`.

How to run it: build the replica as above (the same command creates the two views), `Start-Process model_scale\UKGroupFinanceScale.pbip`, wait until the window title is `UKGroupFinanceScale`, then
`powershell.exe -NoProfile -File tools\run_dax_tests.ps1 -QueryDir tests\dax_scale -OutDir evidence\scale\dax_results -WindowTitle "UKGroupFinanceScale*" -Refresh`. Data is lost when Desktop closes. The refresh reads the aggregation view once (about 2.7 s) and never reads the DirectQuery view.

A planted error made the two new SQL tests fail (**observed** once by hand, not a committed test): with replica 7 filtered out of each view, test 980 reported 99,441,654 rows against 100,100,208 and test 981 reported the row count, the total and every financial year; I restored both views from their files and both tests returned no row again.
