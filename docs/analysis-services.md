# The Analysis Services partition side-car

This is a small second model that runs on the Analysis Services Tabular instance on my machine (SQL Server 2022 Developer,
version 16.0, instance `localhost`), next to the Power BI Desktop model that the report uses. It holds a slice of the real
outturn fact in one Import partition per fiscal month, so that I can show what closing a month looks like when the data
has partitions: add one partition, process it, and check that the engine's figures still tie to SQL. Every claim below is
labelled **tested** (with the command and the file that holds the result) or **designed** (not run).

**Analysis Services partitions, not Power BI incremental refresh.** There is no refresh policy, no `RangeStart` or
`RangeEnd` parameter and no Power BI service anywhere in it. The side-car needs only the local Analysis Services service,
which I never start or stop from these tools (starting it needs an elevated shell, which only I can open).

## What it is, and what it is not

| It is | It is not |
|---|---|
| a compatibility-1600 Tabular model in TMDL (`model_as/definition`) with five tables: `Fact Outturn` and four dimensions | the semantic model of the report (that one is compatibility 1702, opens only in Desktop, and has 50-odd tables) |
| one Import partition per fiscal month on the fact, 99 of them at the start, each a query with `WHERE period_key = <yyyypp>` | a stand-in for Power BI incremental refresh, which is not used: nothing here detects a change, rolls a window or keeps a refresh policy |
| real rows only: every row is a row of `dw.fact_outturn` in the warehouse, unchanged | a place for synthetic, authored or scale data: the side-car database has only the schemas `dw` and `audit`, **tested** (`test_the_side_car_fact_up_to_the_cut_off_is_the_source_fact_up_to_the_cut_off_row_for_row`) |
| a simulation of a month-end close: one fiscal month of real rows copied from the warehouse into the side-car, one partition added and processed | a feed: the data is already in the warehouse, and I choose when each month "arrives" |
| deployed to three databases on the one instance, `UKGroupFinance_dev`, `_test` and `_prod`, by the Tabular Editor 2 command line | a release pipeline: all three read the same SQL database, so they hold the same data |

## The pieces

| Path | What it is |
|---|---|
| `sql/dw/985` to `989` (`v_as_fiscal_period`, `v_as_release`, `v_as_account`, `v_as_department`, `v_as_fact_outturn`) | one view per model table, `-- scope: full`. They read `dw.dim_*` and `dw.fact_outturn` by their usual names; the fact view has no join and no filter, so the partition queries add up to the table |
| `pipeline/src/ukfr/as_sidecar.py`, `ukfr as-sidecar create`, `close-month`, `tie` | builds the side-car SQL database, closes a month, compares the engine's figures with SQL |
| `model_as/definition/` | the model: the provider data source `SideCarSql`, the tables, four relationships, the measures `Outturn`, `Outturn at Latest Release` and `Outturn Rows`, and the 99 monthly partitions |
| `te/scripts/as_monthly_partitions.csx` | the Tabular Editor script that writes the partitions into the TMDL (one per month the side-car fact holds, from the environment variable `UKFR_AS_PERIODS`) |
| `tools/deploy_as.ps1` | `-Action Generate` runs that script through `tools/run_te_script.ps1`; `-Action Deploy` deploys to dev, test and prod and processes each |
| `tools/as_partitions.ps1` | `Process`, `List` (partition, state, last processed, rows) and `AddMonth` |
| `tools/as_query.ps1` | runs a DAX file against a database of the instance and writes a CSV (`tools/run_dax.ps1` finds the engine of an open Desktop window, so it cannot reach this instance) |
| `tools/as_deploy_checks.ps1` | the two deployment checks on the test database (a failed month is removed; what a redeploy does to a closed month), written command by command to `evidence/as/deploy_checks.txt` |
| `model_as/queries/outturn_by_fiscal_year.dax` | the query the tie uses |
| `evidence/as/` | what the engine did, as run (see Evidence) |
| `pipeline/tests/test_as_sidecar.py` | the tests (see Tests) |

The side-car SQL database is `UKGroupFinance_as`: the four dimension tables whole and `dw.fact_outturn` up to a cut-off
fiscal month (period key 202602, that is 2026-27 period 2), 652,668 of the warehouse's 658,554 rows, plus the ledger
`audit.as_month_load` with one row per month loaded. It is built from the warehouse database, which is only read.
The Analysis Services service account cannot read it by itself: `ukfr as-sidecar create --grant-read-to <account>` creates a
login for the account and adds it to `db_datareader` in the side-car database, and nothing else. The data source says
`impersonateServiceAccount`, so processing reads SQL as that account. This is a SQL Server change, not a change to the
Analysis Services service.

The five `v_as_*` files sit in `sql/dw/` so that they read the warehouse tables by their usual names. A `--scope full` build
of the warehouse also creates them there, where nothing reads them; `ukfr as-sidecar create` runs the same files in the
side-car database. A committed-scope build, which is what CI runs, does not create them.

Why `-- scope: full`, when the views read only tables that a committed-scope build also creates: to keep them out of CI's
committed build, which has no use for them. The framework has no scope for a side-car file and I did not add one. In a full
build they are harmless, and nothing in the warehouse or the report's model reads them.

## How it runs

```
uv run --project pipeline ukfr as-sidecar create --cutoff 202602 --recreate --grant-read-to "NT SERVICE\MSSQLServerOLAPService"
powershell.exe -NoProfile -File tools\deploy_as.ps1 -Action Generate -MaxPeriod 202602   # the 99 starting partitions into the TMDL (no change when nothing moved)
powershell.exe -NoProfile -File tools\deploy_as.ps1 -Action Deploy            # TMDL to dev, test, prod; process each
powershell.exe -NoProfile -File tools\as_partitions.ps1 -Action List -Database UKGroupFinance_prod -Out evidence\as\partitions_prod_before.csv
uv run --project pipeline ukfr as-sidecar close-month --period 202603 --as-database UKGroupFinance_prod
powershell.exe -NoProfile -File tools\as_query.ps1 -Query model_as\queries\outturn_by_fiscal_year.dax -Database UKGroupFinance_prod -Out evidence\as\prod_outturn_by_year_after.csv
uv run --project pipeline ukfr as-sidecar tie --dax-csv evidence\as\prod_outturn_by_year_after.csv --out evidence\as\tie_sidecar_after.csv
uv run --project pipeline ukfr as-sidecar tie --database UKGroupFinance --dax-csv evidence\as\prod_outturn_by_year_after.csv --out evidence\as\tie_source_after.csv
powershell.exe -NoProfile -File tools\as_deploy_checks.ps1 -Rows 5886     # on the test database, after the close: evidence\as\deploy_checks.txt
```

The Tabular Editor options for the deployment are `-D localhost <database> -O -C -P -E -W`: overwrite an existing database
(`-O`), deploy the data source (`-C`) and the partitions (`-P`), return a non-zero exit code when the engine reports an error
(`-E`), warn about unprocessed objects (`-W`). There are no roles and no role members in the model, so `-R` and `-M` are
left out. The three tools that touch the engine are Windows PowerShell 5.1 scripts: the Tabular Object Model and ADOMD.NET
libraries are .NET Framework builds.

**The month-end close** (`ukfr as-sidecar close-month`) does two things in order. First, in one SQL transaction, it copies
the rows of one fiscal month from the warehouse fact into the side-car fact and writes the ledger row; the transaction is
rolled back unless the rows moved equal the rows of that month in the source, the side-car holds that many rows for the
month afterwards, and their amounts sum to the same figure. Second, with `--as-database`, `tools/as_partitions.ps1
-Action AddMonth` adds the partition `P<yyyypp>` with the same query the script writes, processes it, and counts its rows.
A month is closed once: a month already in the ledger, or already holding rows in the side-car fact, is refused, and so is a
partition that already exists.

**When a step fails.** The two steps are not one transaction, and I did not pretend they are.

- If `AddMonth` fails after it added the partition (processing fails, or the partition does not hold the rows that were moved),
  it removes the partition again, says so, and exits 1: the month is then not in the model. **Tested** with the service: a
  month added with a wrong expected row count was removed and the partition list was as before (`deploy_checks.txt`).
- If the SQL step has committed and the engine step fails, the rows and the ledger row stay (they are real rows, and the month
  is closed in SQL), `close-month` exits 1 and prints the exact command that runs the engine step alone. `close-month` will not
  run again for that month, because the ledger refuses it, so the recovery is that printed command, run from the repository
  root, for example `powershell.exe -NoProfile -File tools\as_partitions.ps1 -Action AddMonth -Server localhost -Database
  UKGroupFinance_prod -Period 202603 -ExpectedRows 5886`. **Tested** without the service
  (`test_when_the_engine_step_fails_after_the_commit_the_command_exits_1_and_prints_the_exact_recovery_command`, with the
  engine step replaced by a failing command). I did not run the case where the engine itself is unreachable.

## Evidence (all files in `evidence/as/`)

Run on 2 December 2026, Analysis Services 16.0.42.209 (Developer, Tabular), Tabular Editor 2.29.0. These are **tested**
results of the commands above; nothing is estimated.

| Claim | File | Result |
|---|---|---|
| the model deploys to three databases | `deploy_dev.txt`, `deploy_test.txt`, `deploy_prod.txt` | exit code 0, `Deployment succeeded.`, then a full process of 99 partitions in 2.4 to 2.5 seconds each. The logs are of a redeploy over databases the first deployment had created (`-O` overwrites), so the first deployment's "unprocessed object" warnings are not in them |
| the side-car starts with 99 partitions, 652,668 rows, in all three databases | `partitions_dev_before.csv`, `partitions_test_before.csv`, `partitions_prod_before.csv` | every partition `Ready`; the same partition names and rows in all three |
| the engine's figures tie to SQL per financial year before the close | `prod_outturn_by_year_before.csv`, `tie_sidecar_before.csv` | 9 of 9 financial years tie, amount and row count, to the 4th decimal |
| before the close the engine was behind the warehouse by exactly the closed month | `tie_source_before.csv` | 8 of 9 years tie; 2026-27 is 5,886 rows and 92,810,936.5086 (GBP thousands) short |
| the close moved the month once | `close_month_202603.txt` | `closed period 202603: 5886 rows moved of 5886`; `Added and processed P202603 ... 5886 rows (state Ready)` |
| a second close is refused, in SQL and in the engine | `close_month_202603_rerun.txt`, `addmonth_rerun_refused.txt` | `period 202603 is already loaded ... a month is closed once`; `Partition P202603 already exists ... a month is added once` |
| after the close the prod database has 100 partitions and 658,554 rows | `partitions_prod_after.csv` | `P202603` is new with 5,886 rows; no earlier partition changed; dev and test are unchanged at 99 (the month was closed in prod only) |
| after the close the engine ties to the side-car and to the warehouse | `prod_outturn_by_year_after.csv`, `tie_sidecar_after.csv`, `tie_source_after.csv` | 9 of 9 years tie to each, exactly. The source tie reads the warehouse fact and `dw.dim_period` directly: it uses neither the views nor the model |
| a month that fails its row check is removed again | `deploy_checks.txt` (check 1) | `AddMonth ... -ExpectedRows 1` exits 1, prints `Removed partition P202603 again after the failure.`, and the list is back to 99 partitions, 652,668 rows |
| a redeploy with `-P` removes a month closed after the TMDL was generated; without `-P` it keeps it | `deploy_checks.txt` (check 2) | every command with its exit code, as run on the test database: month added (100 partitions, 658,554 rows), redeploy with `-KeepPartitions` (exit 0, `Deployment succeeded.`, still 100), redeploy with `-P` (exit 0, `Deployment succeeded.`, back to 99, 652,668) |
| the generator reproduces the committed partitions | `generate_202602.txt` | `Generate -MaxPeriod 202602`: exit 0, 99 partitions P201800 to P202602, `No file changed.` against the committed TMDL |

The `Outturn at Latest Release` column of the two `prod_outturn_by_year_*.csv` files equals the `Outturn` column in every
year. That is what the measure should give here: with no release selected, the sum of every release's deltas is the latest
release's figure. I would not read it as a test that the measure can fail; it cannot, with these data and no slicer.

## Tests

`pipeline/tests/test_as_sidecar.py`. CI has no Analysis Services, so the engine's side is the recorded evidence above and
not a CI check; the tests cover the rest.

- **SQL, run against a scratch side-car database** that the tests build from the database under test and drop at the end
  (the warehouse and `UKGroupFinance_as` are never written): each view returns every row of its table; the fact view has
  the six columns the model reads with `amount_delta` as `decimal(19,4)`; the side-car fact equals the source fact up to the
  cut-off row for row (`EXCEPT` both ways is empty) and nothing but `dw` and `audit` exists; the ledger adds up to the fact;
  closing a month moves exactly that month's rows and amounts, leaves the side-car equal to the whole source fact when the
  last month was the one missing, and a second close is refused and changes nothing; a month already in the initial load,
  a month the source does not have, and a database that exists are refused.
- **Without a database**: the five view files are full scope and each makes its own view; the fact view has no join or filter;
  database names and period keys are checked before they reach a statement; the tie compares exactly (a difference of one
  ten-thousandth fails it, a year in only one side fails it).
- **The model files and the evidence files**: the model is compatibility 1600, `analysisServices` mode, one provider data
  source, no refresh policy; the 99 partitions are unique, in time order, Import, and each predicate names its own month;
  the partitions in the model are the partitions the engine listed in all three databases before the close; the close added
  one partition with exactly its rows and changed no other; the tie files agree with the partition files; the deploy logs
  show the stated options and exit code 0; the checks log has the command, exit code and output of each step; no new file
  carries a personal path, a machine or account name (taken from the environment when the test runs, so no name is written
  in the test) or a task label; "incremental refresh" is only ever written in a sentence that itself says this is not it (a
  sentence that asserts it, or one whose neighbour denies it, is rejected, and the test of the check shows both).
- **The failure paths without the service**: the recovery command is the add-month step with the rows that were moved; a
  failing engine step makes `close-month` exit 1 and print it; a working one exits 0 and prints nothing; without
  `--as-database` the engine step is not called; the script keeps its removal of a half-added partition (the engine side of
  that is `deploy_checks.txt`); the account name given to `--grant-read-to` is checked before any statement is built.

These last tests prove that the recorded files are consistent with each other and with the model. They do not prove that
the engine produced them: that is the evidence above, which I ran and which can be run again with the commands.

## What I found

- **Redeploying with `-P` is the wrong deployment for a database in which months have been closed.** The partitions in the
  TMDL are the starting set; a month closed later exists only in the database. `-P` replaced the database's partitions with
  the TMDL's and the closed month disappeared (**tested**, `deploy_checks.txt`). `tools/deploy_as.ps1
  -KeepPartitions` leaves `-P` out and kept the month (**tested**, same file). The TMDL is committed in its starting state
  (99 months); running `-Action Generate` after a close would write 100, and `-Action Generate -MaxPeriod 202602` writes the
  99 again (**tested**: `generate_202602.txt`, `No file changed.`). For the three databases that I rebuilt after renaming the
  side-car, I redeployed with `-P` and not `-KeepPartitions`: the production database held the closed month, whose partition
  would have read a side-car that no longer had it, and the point was to start again from the 99.
- **The data source needs a SQL login for the service account.** The service runs as `NT SERVICE\MSSQLServerOLAPService`,
  which has no access to a database I create. The side-car grants it read access to the one side-car database.
- **The provider connection string is `Provider=MSOLEDBSQL;...;Use Encryption for Data=False`.** OLE DB Driver 18.2.4 is
  installed on this machine; the deploy and the processing worked with that string (**tested**, the deploy logs). I did not
  try encryption.
- **A Tabular Editor script cannot delete the last partition of a table** (**observed**: my first version left the old
  partition in place, 100 partitions instead of 99, and kept no file). The generator renames the old partitions, adds the new
  ones and deletes the old ones last.
- **The close copies a month across every release.** The warehouse fact is a revision-delta fact, so a fiscal month's rows
  are spread over the releases that reported it, and a later release can restate an earlier month. The loader copies all of a
  month's rows at once, which for 2026-27 period 3 is a single release. In a feed that delivered release by release, a
  restatement would add rows to a month that is already closed and its partition would have to be processed again.

## Limits

- The three databases hold the same data (one SQL database). A real dev, test and prod would read different databases, with
  the connection string changed per target by the `-C` substitution of the Tabular Editor command line. **Designed, not run.**
- Reprocessing one earlier month after a restatement (`RequestRefresh` on that one partition, then a recalculation) is what I
  would do. **Designed, not run.** Only adding and processing a new partition was run.
- No roles, no row-level security, no query timing and no memory measurement were done on this model: it is not a performance
  model and makes no performance claim.
- **The SQL login is a server-level object.** `ukfr as-sidecar create --grant-read-to` runs `CREATE LOGIN
  [NT SERVICE\MSSQLServerOLAPService] FROM WINDOWS` if the login is not there, then creates a user for it in the side-car
  database and adds the user to `db_datareader`. The login belongs to the SQL Server instance (it has `CONNECT SQL` and the
  `public` role), so it survives `--recreate` and the drop of the side-car database; only the database user goes with the
  database. To remove it: `DROP LOGIN [NT SERVICE\MSSQLServerOLAPService];`. The grant is **observed**, not tested: I ran it
  (the `granted read on UKGroupFinance_as to ...` line of `create`, and the processing that then worked), but a test of it
  would create a server-level login on whatever server runs the tests, so only the check of the account name is a test.
- The model has three measures and no calculation groups or time intelligence. It is a side-car, not a second report model.
- What stays on this machine, outside the committed build, and how it goes (**designed**, not run): the Analysis Services
  databases `UKGroupFinance_dev`, `_test` and `_prod` (delete them with a TMSL `delete` of each database); the SQL database
  `UKGroupFinance_as` (`DROP DATABASE UKGroupFinance_as;`); and the login above (`DROP LOGIN`, after the database is gone).
