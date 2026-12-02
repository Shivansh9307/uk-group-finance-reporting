# Performance: the two slow measures, before and after

This page holds the performance evidence for the semantic model: two measures written in the plain form a report author
would write, timed and traced, then rewritten and timed and traced again in the same Desktop session, with the results
side by side. Every claim is labelled **tested** (with the command and the result file) or **designed**. The timings rank
queries against each other on one machine; they are not absolute figures and say nothing about the Power BI service, which
I do not use.

The short version: the rank by year-to-date variance % is about 40% faster on a cold cache (259 to 154 ms for one year,
203 to 111 ms for three years) because the rewrite asks the storage engine for roughly half as many scans. The as-at
measure did not get faster. I tried three forms; none differed from the plain one by more than the run-to-run and
order effect, and the trace shows why (below). I did not find a model change that makes the model smaller. Slow measure 3, the weighted allocation, is not measurably faster after the rewrite: on a 108-row bridge both forms take a few milliseconds (section below).

## What is measured

| Measure | Where | Plain form (kept hidden, `(naive)`) | Rewrite (takes the original name) |
|---|---|---|---|
| `Outturn as at Release` (slow measure 1) | `Fact Outturn`, folder Restatement | `CALCULATE ( [Outturn], FILTER ( ALL ( 'Release' ), 'Release'[Release Sequence] <= AsAt ) )` | `CALCULATE ( [Outturn], REMOVEFILTERS ( 'Release' ), 'Release'[Release Sequence] <= AsAt )`, a column filter instead of a table filter |
| `Department Group Rank (YTD Variance %)` (slow measure 2) | `Fact Outturn`, folder Plan\Ranking | `RANKX` over the Spending Review groups of a `CALCULATE` that applies the Variance % item of Scenario Comparison and the YTD item of Time Intelligence, written three times (the guard, the table filter and the value) | the value of each group worked out once in `ADDCOLUMNS` over `ALLSELECTED ( 'Spending Review Group' )`, filtered to the groups that have one, and `RANKX ( Groups, [@ytd], YtdVariancePercent, DESC, SKIP )` over that column |
| `Allocated Amount` (slow measure 3) | `Allocation Bridge (derived)`, folder Allocation | `SUMX` over each department and pool of the bridge with a nested `CALCULATE` for the pool and one for the weight (hidden `Allocated Amount (naive)`) | `SUM` of the stored allocated amount, one pass over the bridge |

The plain forms are still in the model as hidden measures `Outturn as at Release (naive)` and
`Department Group Rank (YTD Variance %) (naive)`, display folder `Performance\Naive`, with a description that says they are
kept as evidence. They are in no perspective and no other measure reads them (**tested**:
`pipeline/tests/test_model_measures.py`). The rewrites kept the original names, so the report visuals and the older DAX
tests did not change.

The rank ranks Spending Review groups and not departments of the current structure, because the plan is published by group
and `Plan` is BLANK for a selection of a department (the grain guard): a rank of the year-to-date variance % over
departments would be BLANK everywhere. The year-to-date variance % exists only at period 12 or for a whole year, because a
year-to-date window before the year end is never a published plan period (`docs/model.md`, Time Intelligence), so the rank
queries hold period 12 or whole years.

## Same results

**Tested**: tests 810 to 813 return the plain form and the rewrite side by side with their difference, over the grids of the
perf queries, and compare both with T-SQL (`docs/model-testing.md`). Result files: `tests/results/810_*.csv` to
`813_*.csv`. `ukfr dax-compare` passes all of them, with the largest absolute difference 0 for the as-at measure (151, 1,931
and, summarised by release, 9,065 cells) and 0.000001 parts per million for the ranks (92 cells, the 23 of 2024-25 at period
12 and 69 for three years). The difference column of every row is 0.

Not tested: ties. No two groups share a variance % in the data, so `RANKX` with `SKIP` on equal values is the same function
in both forms but is not exercised here.

## Setup, and how the files were made

- Power BI Desktop, Microsoft Store build 2.159.1231.0, the model `model/UKGroupFinance.pbip` open in it, Import mode,
  compatibility level 1702, full-scope warehouse (`Fact Outturn` 658,554 rows). Nothing else was queried during a run, and
  Desktop was refreshed first with `tools/run_dax.ps1 -Refresh`.
- Queries: `tests/perf/*.dax` call the original measure names (the rewrites), `tests/perf/naive/*.dax` are the same
  queries on the `(naive)` measures, so before and after run the same query text. The two rank queries now carry the filter the report page
  puts on the plan: `'Fact Plan'[Plan Measure]` in `RDEL_EX_DEPN` and `CDEL`, the DEL headline. Because the rank queries
  changed, the plain forms were timed again with the changed queries (the first baseline, 293 and 241 ms cold for the two
  rank queries, was on the queries without the filter and is replaced; the as-at queries did not change).
- Timings: `powershell.exe -NoProfile -File tools/run_dax.ps1 -QueryDir tests/perf/naive -OutDir evidence/perf/naive -Benchmark -Cold 5 -Warm 5`
  and the same with `-QueryDir tests/perf -OutDir evidence/perf/rewrite` (`dscmd benchmark`: five runs with the cache
  cleared, then five warm), then `python tools/summarise_benchmarks.py --dir <folder>` for each. One CSV per query holds every run
  and `summary.csv` the median, minimum and maximum of the total duration
  ([naive](../evidence/perf/naive/summary.csv), [rewrite](../evidence/perf/rewrite/summary.csv)). `-Benchmark` writes into `-OutDir` only; the
  files in `tests/results` are untouched.
- **Order check.** In the first pass the plain forms ran first and the rewrites second. Because that can favour the first set
  (the engine and Desktop warm up and drift over a session), I ran both again in the opposite order, rewrites first
  ([second_pass/rewrite](../evidence/perf/second_pass/rewrite/summary.csv), [second_pass/naive](../evidence/perf/second_pass/naive/summary.csv)).
- Traces: `powershell.exe -NoProfile -File tools/trace_query.ps1 -QueryFile <query> -OutDir <scratch folder> -Cold`
  once per query and per form, then `python tools/compact_traces.py <scratch folder> evidence/perf/<naive|rewrite>/traces`.
  The full traces run to megabytes, so what is committed is the compact form: counts and times, the ten longest
  storage-engine queries with their text, the most repeated one, and the first 40 lines of the logical and physical plans with
  the length of the whole plan ([naive](../evidence/perf/naive/traces/), [rewrite](../evidence/perf/rewrite/traces/)). The
  script removes drive paths and this machine's name and account and stops if one is left. The storage-engine queries that
  carry a callback to the formula engine (text `CallbackDataID`) were counted in the full traces and are quoted below.
- Two things about the tool. Some `dscmd` runs lose their trace events (see `runs_with_events` in each summary): the
  summary takes the total duration from every run and the split and the query count only from the runs that have events. The cold-cache trace of
  `tools/trace_query.ps1` clears the cache through the engine and is the better witness of a cold run; it is one run, not
  a median, and a traced run is slower than a benchmarked one (the trace adds work).

## The timings, before and after

Milliseconds, medians over five runs with the minimum and maximum in brackets, from the summary files above, first pass
(plain forms first). Storage-engine queries are the median over the runs that have events. **Tested**.

| Query | Cells | Cold, plain | Cold, rewrite | Warm, plain | Warm, rewrite | Storage-engine queries, plain to rewrite |
|---|---:|---|---|---|---|---:|
| `as_at_release_by_year` (release x year) | 151 | 13 (11-17) | 14 (13-17) | 5 (4-7) | 8 (7-8) | 4 to 4 |
| `as_at_release_by_department` (release x department) | 1,931 | 31 (28-32) | 33 (32-37) | 27 (23-30) | 27 (24-35) | 4 to 4 |
| `as_at_release_year_department` (stress shape, not a page) | 9,065 | 133 (131-140) | 157 (147-160) | 130 (123-135) | 137 (130-148) | 4 to 4 |
| `rank_ytd_variance_one_year_month` (2024-25, period 12) | 23 | 259 (237-267) | **154 (150-162)** | 237 (230-244) | **153 (147-157)** | 85 to 49 |
| `rank_ytd_variance_three_years` | 69 | 203 (196-213) | **111 (107-113)** | 147 (140-150) | **80 (74-85)** | 43 to 23 |

Second pass, rewrites first, same commands with `-OutDir evidence/perf/second_pass/<rewrite|naive>`:

| Query | Cold, plain | Cold, rewrite | Warm, plain | Warm, rewrite |
|---|---|---|---|---|
| `as_at_release_by_year` | 13 (11-17) | 13 (13-14) | 5 (5-7) | 7 (5-8) |
| `as_at_release_by_department` | 30 (30-37) | 33 (31-34) | 24 (22-32) | 27 (23-34) |
| `as_at_release_year_department` | 143 (140-147) | 138 (134-150) | 131 (130-140) | 127 (123-134) |
| `rank_ytd_variance_one_year_month` | 270 (260-281) | 160 (147-167) | 267 (253-274) | 157 (152-162) |
| `rank_ytd_variance_three_years` | 240 (230-390) | 111 (110-113) | 171 (163-257) | 77 (74-83) |

Reading it, honestly:

- **The rank is faster in both passes and in both cache states, with no overlap between the plain and rewritten ranges.**
  Cold medians fall by 41% (259 to 154) and 45% (203 to 111) in the first pass, 41% and 54% in the second. The warm
  medians fall by a similar share, which is expected: the work is formula-engine work and storage-engine scans that
  differ per group, not a cold cache. (In the second pass a plain-form run of the three-year query had a 390 ms outlier;
  the median is what I quote.)
- **The as-at measure did not get faster, and I will not claim it did.** The cold median of the rewrite is higher than the
  plain form's on the two small shapes in the first pass (by 1 and 2 ms) and in the second on one of them (3 ms; the other is
  equal), all inside the range of the runs, and it is 24 ms higher on the stress grid in the first pass and 5 ms lower in the
  second. The rewrite is therefore not lower in the first, same-session pass, and in the reversed pass the two are the same
  within the spread. The acceptance condition "the rewrite's
  cold median is lower" holds for slow measure 2 and does **not** hold for slow measure 1.
- Before this run I tried two more forms of the as-at measure as `DEFINE MEASURE` overrides in a scratch session: a
  `REMOVEFILTERS` limited to the two label columns of `Release` (timed only; stress grid cold 148 ms against 147 for the plain
  form in that session) and a `WINDOW` from the first release to the current one over `ALL ( 'Release'[Release Sequence] )`
  (the same cells as the plain form by file comparison; stress grid cold 140 ms against 147). Neither was faster beyond the
  spread. The scratch files are not kept, so these two numbers have no result file behind them and I am not relying on them.

## What the traces show

One cold-cache run each, [naive](../evidence/perf/naive/traces/) and [rewrite](../evidence/perf/rewrite/traces/). **Tested**.
The formula-engine figure is the total less the storage-engine time, so it is approximate (storage-engine scans can run in
parallel).

| Query | Total ms, plain / rewrite | Storage engine ms | Formula engine ms (derived) | Storage-engine queries (cache hits) | Storage-engine queries with a callback | Logical plan lines |
|---|---|---|---|---|---|---|
| `as_at_release_by_year` | 65 / 67 | 7 / 9 | 58 / 58 | 4 (0) / 4 (0) | 0 / 0 | 19 / 19 |
| `as_at_release_by_department` | 126 / 117 | 4 / 8 | 122 / 109 | 4 (0) / 4 (0) | 0 / 0 | 19 / 19 |
| `as_at_release_year_department` | 269 / 266 | 14 / 13 | 255 / 253 | 4 (0) / 4 (0) | 0 / 0 | 21 / 21 |
| `rank_ytd_variance_one_year_month` | 395 / 301 | 134 / 81 | 261 / 220 | 85 (19) / 49 (9) | 64 / 36 | 1,918 / 1,166 |
| `rank_ytd_variance_three_years` | 371 / 221 | 76 / 40 | 295 / 181 | 43 (18) / 23 (5) | 0 / 0 | 1,541 / 787 |

(The physical plan of both rank queries is cut at 10,001 lines by the trace in both forms, so its length is not compared.)

**Why the as-at measure did not change.** In both forms the plan is the same shape: four storage-engine queries whatever the
number of cells, one scan of `Fact Outturn` grouped by release, financial year and department with the 31 release sequences in
the filter, then a formula-engine step that builds the list of (release, release up to it) pairs once (496 rows, in an
`AggregationSpool`) and looks every cell's earlier releases up in it (`Spool_MultiValuedHashLookup`, `CrossApply`). The
`FILTER ( ALL ( 'Release' ) )` of the plain form is not evaluated per cell; the engine builds it once. The rewrite's
first 40 lines of the logical and of the physical plan of the two forms are the same operator for operator and record count for
record count (compare the two compact trace files of any of the three queries); only the internal column numbers differ
(`Release Sequence` is column 7 in one and 3 in the other), so the engine reads the two forms as the same computation. The time is the lookups: the stress grid has 9,065 cells that each add up to 31 releases of an
already-fetched result (about 130 ms, almost all formula engine) and the storage engine is 14 ms of it. A column filter versus
a table filter cannot change that. The plain `Outturn` over the same columns has only 1,842 non-blank cells (a delta exists only
in the release that made it) and takes 28 ms cold
([evidence/perf/baseline/summary.csv](../evidence/perf/baseline/summary.csv), queries in `tests/perf/baseline/`; not a
like-for-like comparison). The as-at grid has about five times as many cells because every figure is carried forward to each
later release, which is the content of the measure and not a form of writing it. What would remove the cost is a
precomputed as-at layer in the model, which would change the model and its size, and I have not built it. This agrees with
the earlier prediction in this page ("has little to gain on a page"). **Designed, not run**: the cost matters if the
measure is placed under a calculation item that evaluates it several times; I have not timed that.

**Why the rank got faster.** The plain form evaluates the Variance % and YTD calculation three times per cell: once for the
guard, once for each group in the table filter of `RANKX`, once for each group as its value. Each evaluation resolves the
year-to-date window again (`Window.Ytd`, with `LatestPeriod` and `Years` passed as callbacks to the storage engine). The
rewrite evaluates it once for the guard and once per group, in `ADDCOLUMNS`, and `RANKX` ranks a stored column. The
trace shows the effect: storage-engine queries 85 to 49 and 43 to 23 (-42% and -47%), storage-engine queries that carry a
callback 64 to 36, the most repeated storage-engine query 14 times to 8 (the scan that resolves the window) and 8 to 4 (a scan of
`Fiscal Year`), distinct query texts 64 to 44 and 50 to 36, and a logical plan 39% and 49% shorter. Storage-engine time falls by
40% and 47% (134 to 81 ms, 76 to 40 ms) and formula-engine time by 16% and 39% (261 to 220, 295 to 181). The remaining cost is one
resolution of the window for each of the groups in each cell, which the form does not remove: a rank of N groups
evaluates N windows per cell, and the matrix of three years evaluates it for 69 cells. I did not find a form that avoids that
without precomputing the window, and I tried a `RANK` with `ORDERBY` over the same `ADDCOLUMNS` table in a scratch session: the two
queries returned identical files and ran in about the same time (cold 143 against 139 ms for one year, 107 against 104 ms for
three), so I kept `RANKX`. Those scratch files are not kept either.

## VertiPaq: one change tried, none kept

`tools/run_dax.ps1 -Vpax` and `tools/vpax_summary.py` (the raw `.vpax` is not kept):
[evidence/perf/rewrite/model_size/](../evidence/perf/rewrite/model_size/) (tables.csv, columns.csv), taken after the
timings of this session. The reported total is 141.7 MB across 31 tables, which is not the size of the content: every text
column, even of a four-row table, reports a dictionary of about 1 MB, an allocation the engine makes when a text column is
loaded (the earlier project's notes saw the same). `Fact Outturn` reports 6.4 MB, of which the amount column
(`Amount Delta`, `Decimal`, hash encoded, 84,291 distinct values) is 4.5 MB: a 2.8 MB dictionary and 1.7 MB of data. Nothing else
in the model is both large and real content: the next largest columns are text columns of 1.0 to 1.2 MB each, which are the
allocation above.

The one change I tried was `encodingHint: value` on `Amount Delta`, to see whether value encoding would store the amount
without a dictionary. Desktop took the property (read back through TOM as `Value`), the model was reloaded and refreshed, the
queries were run and the export taken again: the column is still `HASH` with the same dictionary and data sizes, and the
whole table list is byte for byte the same
([evidence/perf/rewrite/model_size_value_hint/](../evidence/perf/rewrite/model_size_value_hint/)). The engine ignored the
hint for this column (I did not find out why; the range of the stored amounts is a candidate I did not test: the NHS Pension Scheme
unit error is 4,100,000,000 in GBP thousands, which is about 4.1e13 once stored with four decimals). I reverted it, so the model carries no change for VertiPaq and the size before and after is the
same 4,533,620 bytes for the column and 141,747,522 for the model. **Tested**.

I did not drop a column. The visible text columns of the large tables (the three sub-segment labels, organisation and
economic-category codes) are attributes a report uses, and dropping one would save a 1 MB allocation and not content. A
smaller amount column would need a smaller data type or less precision, and the amounts have to tie to the source to four
decimals.

One difference to note. The first baseline of this page (`evidence/perf/naive/model_size/`, taken in an earlier session)
reports the amount column at 5.2 MB, with a 674,336-byte hierarchies figure that this session's export does not have. I did not find the cause: a
hierarchy that is built on demand by the queries run before the export would explain it, but I did not test that. Compare model
sizes only between exports taken after the same queries.

## Slow measure 3: the allocated amount through the weighted bridge

`Allocated Amount` spreads the Cabinet Office administration pool over the departments through `Allocation Bridge (derived)` ([model.md](model.md#the-allocation-of-a-shared-cost-pool-and-the-what-if)).
The plain form is kept hidden as `Allocated Amount (naive)`, display folder `Performance\Naive`: a `SUMX` over each department, year and rule of the bridge, with a
`CALCULATE` for the year's pool (stored on the bridge rows) and another for the weight. The rewrite adds the stored allocated amount, one pass over the bridge.
Queries: `tests/perf/allocation_*.dax` (rewrite) and `tests/perf/naive/allocation_*.dax` (plain), the same text on the two measures.

**The rewrite is not measurably faster here.** The bridge is small (108 rows) and, once the year's pool is stored on its rows, the plain form's nested `CALCULATE`
calls no longer cross a relationship: both forms ask the storage engine for one scan. Every figure below is a few milliseconds, the min-to-max ranges of the two
forms overlap in every row, and in two warm cells the rewrite's median is higher. I wrote the measure the plain way first and timed both; I report the numbers and do not call
a difference of a millisecond or two a win. (An earlier version with the pool in a separate table needed one storage-engine query for the pool and one for the weight of each pair, and the rewrite had the
lower median in all twelve cells; that model was replaced because a pool table cannot be secured, [security.md](security.md#the-allocation-and-the-what-if-under-the-two-roles), and its timings are not kept.)

**Each form equals its own SQL recomputation; the forms differ by rounding.** **Tested**: tests 952 and 953 return both forms side by side with their difference. Each test checks that each form equals its own SQL
recomputation (`ukfr dax-compare`: 129 of 129 pass; largest absolute difference 0 for both); they do not check that the two forms are equal. The plain form is the pool times the stored weight with each product held to four decimals
(the engine rounds a product with a fixed-decimal amount), the rewrite is the stored amount that carries the rounding remainder. They differ, in GBP thousands, by at most 0.0002 in a department-year cell (GBP 0.20)
and by at most 0.0004 in a year (GBP 0.40), read from the two result files (108 cells, 8 years).

Milliseconds, medians of five runs with the minimum and maximum in brackets, from `evidence/perf/{naive,rewrite}/summary.csv` (first pass, plain forms first)
and `evidence/perf/second_pass/{rewrite,naive}/summary.csv` (rewrites first). **Tested**.

| Query | Cells | Cold, plain | Cold, rewrite | Warm, plain | Warm, rewrite |
|---|---:|---|---|---|---|
| `allocation_by_year`, first pass | 8 | 4 (4-7) | 3 (3-7) | 4 (3-4) | 3 (2-5) |
| `allocation_by_department`, first pass | 21 | 5 (4-7) | 5 (3-5) | 3 (3-5) | 3 (3-3) |
| `allocation_by_department_year`, first pass | 108 | 7 (5-7) | 5 (4-7) | 4 (3-7) | 5 (3-6) |
| `allocation_by_year`, second pass | 8 | 7 (5-7) | 4 (3-7) | 3 (3-4) | 3 (3-4) |
| `allocation_by_department`, second pass | 21 | 7 (5-7) | 3 (3-4) | 3 (3-7) | 3 (3-4) |
| `allocation_by_department_year`, second pass | 108 | 7 (5-7) | 5 (5-7) | 6 (4-7) | 7 (3-7) |

Traces (one cold run each, [naive](../evidence/perf/naive/traces/), [rewrite](../evidence/perf/rewrite/traces/); a traced run is slower than a benchmarked one). **Tested**.

| Query | Total ms, plain / rewrite | Storage-engine queries | Distinct storage-engine texts | Logical plan lines |
|---|---|---|---|---|
| `allocation_by_year` | 73 / 78 | 1 / 1 | 2 / 2 | 14 / 7 |
| `allocation_by_department` | 75 / 73 | 1 / 1 | 2 / 2 | 14 / 7 |
| `allocation_by_department_year` | 76 / 78 | 1 / 1 | 2 / 2 | 16 / 9 |

The only difference the traces show is the length of the logical plan (the plain form's is about twice as long); the traced totals are the same within the noise of a cold start. **Designed, not run**:
how the plain form's iterator over the bridge grows with the number of bridge rows; I did not time a bridge larger than 108 rows.

## Scale: the aggregation, the refresh policy and the as-at measure on 100 million rows

The scale model (`model_scale/UKGroupFinanceScale.pbip`, labelled `SCALE REPLICA, test rig, not data` in every table description and measure
folder) reads the replica of [scale.md](scale.md): `Fact Outturn (scale)` is DirectQuery on `scale.v_model_fact_outturn` (100,100,208 rows),
`Fact Outturn Month Agg (scale)` is an Import table of `scale.v_model_fact_outturn_month_agg` (128,005 rows, month x department x account x release)
mapped to it with user-defined aggregations, and the nine dimensions are the real `dw.v_model_*` views in Dual mode. The Spending Review group,
the plan and the allocation are not in it. Everything below is **tested** on the machine of the other timings (Desktop 2.159, the same database server), with the result
file named; the timings rank queries against each other and are not absolute.

**Why this grain.** The four group-by keys are the dimensions a page of the real report cuts outturn by: the month (so the financial year), the department of the current
structure, the economic category (so the statement line) and the release (a view as at a point in time). Organisation, sub-segment, control budget and scenario are left out,
which makes a query by one of them a deliberate miss. The 658,554 real rows become 128,005 aggregated rows at this grain, and the 152 copies collapse into them.
The column types of the aggregation equal those of the detail columns (`decimal`, `int64`), the rule of [desktop_capabilities.md](spikes/desktop_capabilities.md#rules-for-model-authors).

### One hit and two deliberate misses (traces and Extended Events)

`tools/trace_query.ps1 -Cold` per query, and an Extended Events session of its own around each (`tools/xe_capture.ps1`, created, started and dropped by the run) that records
the statements SQL Server completed for `UKGroupFinance`. Result: [`evidence/aggregations/aggregation_cases.json`](../evidence/aggregations/aggregation_cases.json) (the rewrite events and the DirectQuery SQL),
the captures `evidence/aggregations/xe_*.csv`, the compact traces in `evidence/aggregations/traces/`.

| Case (query file) | Rewrite event | Storage-engine queries | DirectQuery events | Statements that reached SQL Server | Rows | Total ms (cold, traced) |
|---|---|---:|---:|---:|---:|---:|
| Hit: outturn by year x department (`103`) | `matchFound`, mapped to the aggregation table | 1 | 0 | **0** | 537 | 40 |
| Hit: outturn by year x release (`102`) | `matchFound` | 1 | 0 | **0** | 31 | 10 |
| Hit: as at release by release x year, rewrite (`tests/perf_scale/rewrite`) | `matchFound` | 4 | 0 | 0 | 151 | 19 |
| Hit: the same, plain form | `matchFound` | 4 | 0 | 0 | 151 | 15 |
| Miss: outturn by year x control budget (`105`) | `attemptFailed`, "no column mapping" for `Control Budget[Control Budget]` | 0 | 1 | **1** (1,416 ms in SQL Server, 27 rows) | 27 | 1,427 |
| Miss: outturn by year x revision number (`106`) | `attemptFailed`, "no column mapping" for `Fact Outturn (scale)[Revision Number]` | 0 | 1 | **1** (1,036 ms, 31 rows) | 31 | 1,049 |
| Miss: the hidden forced-DirectQuery measure by year x department | `attemptFailed` | 0 | 1 | **1** | 537 | 1,671 |

A capture of a hit is a file with a header and no row. That is an absence and not a broken session, and [`evidence/aggregations/README.md`](../evidence/aggregations/README.md) says how I know: the misses come from the same recipe and each holds its one statement, and
a positive control, `xe_control_hit_year_department.csv`, ran the hit query `103` while one statement known to reach SQL Server was sent from `sqlcmd`: the capture holds that statement and nothing else, and the trace is `matchFound` with no DirectQuery event
(**tested**: `pipeline/tests/test_scale_model.py`). The control session left out the client name of an unrelated test run that was using the database at the time, the capture being database-wide; the other captures had no exclusion and hold no statement from any client. One capture per query, cold cache, one machine.

The Extended Events client of the one statement of a miss is `Framework Microsoft SqlClient Data Provider`; the schema probes in the refresh capture come from `Mashup Engine`. The three
`attemptFailed` rewrites are what a missing mapping looks like; I did not trace a type mismatch in this model (the spike did, [desktop_capabilities.md](spikes/desktop_capabilities.md)). The hit and the miss return the same
numbers: test 106 summed over its revision numbers equals test 101 per year, test 105 summed over control budgets equals it too, and test 107 returns the aggregation and the forced-DirectQuery measure side by side with
a difference of 0 in all 537 cells (**tested**: `pipeline/tests/test_scale_model.py`, `evidence/scale/dax_results/`).

### The totals tie

`evidence/scale/dax_tests.csv`: 8 of 8 scale DAX tests pass against SQL written over the replica and `dw` (`ukfr dax-compare --dax-dir tests/dax_scale ...`), largest absolute difference 0. The scale measure by financial year against the
real model's `Outturn`, taken from the expected values of tests 720 and 721 that the real model passes (**tested**: `pipeline/tests/test_scale_model.py`, which also compares every cell of tests 102 and 103 with 152 times the real cell):

| Financial year | Real model Outturn | Scale model Outturn (scale) | 152 x real | Difference |
|---|---:|---:|---:|---:|
| 2018-19 | 749,955,441.0000 | 113,993,227,032.0000 | 113,993,227,032.0000 | 0.0000 |
| 2019-20 | 968,856,707.0000 | 147,266,219,464.0000 | 147,266,219,464.0000 | 0.0000 |
| 2020-21 | 1,139,607,242.0000 | 173,220,300,784.0000 | 173,220,300,784.0000 | 0.0000 |
| 2021-22 | 1,236,285,677.0000 | 187,915,422,904.0000 | 187,915,422,904.0000 | 0.0000 |
| 2022-23 | 1,006,364,326.5456 | 152,967,377,634.9312 | 152,967,377,634.9312 | 0.0000 |
| 2023-24 | 1,160,485,035.6297 | 176,393,725,415.7144 | 176,393,725,415.7144 | 0.0000 |
| 2024-25 | 1,227,863,150.0000 | 186,635,198,800.0000 | 186,635,198,800.0000 | 0.0000 |
| 2025-26 | 1,293,643,283.2744 | 196,633,779,057.7088 | 196,633,779,057.7088 | 0.0000 |
| 2026-27 | 315,592,703.9863 | 47,970,091,005.9176 | 47,970,091,005.9176 | 0.0000 |
| Total | 9,098,653,566.4360 | 1,382,995,342,098.2720 | 1,382,995,342,098.2720 | 0.0000 |

The row counts of test 101 add up to 100,100,208, the row count in `audit.scale_build`.

### Timings on the scale copy

Same commands and harness as above: `powershell.exe -NoProfile -File tools/run_dax.ps1 -QueryDir tests/perf_scale/<set> -OutDir evidence/perf/scale/<pass>/<set> -WindowTitle "UKGroupFinanceScale*" -Benchmark -Cold 5 -Warm 5`,
then `python tools/summarise_benchmarks.py --dir <folder>`. First pass: plain, rewrite, aggregation, DirectQuery. Second pass, the reverse order (DirectQuery, aggregation, rewrite, plain), after the first. Milliseconds, medians over five runs with
the minimum and maximum in brackets ([first pass](../evidence/perf/scale/first_pass/), [second pass](../evidence/perf/scale/second_pass/), a `summary.csv` per set).

A plain query served by the aggregation against the same query forced to DirectQuery (the hidden measure `Outturn (scale, forced DirectQuery)` adds a filter every row passes on `Revision Number`, a column the aggregation does not hold):

| Query | Pass | Cold, aggregation | Cold, DirectQuery | Warm, aggregation | Warm, DirectQuery |
|---|---|---|---|---|---|
| `outturn_by_year` (9 cells) | first | 7 (3-7) | 952 (929-981) | 4 (3-7) | 931 (927-944) |
| `outturn_by_year` | second | 7 (6-7) | 963 (943-1,034) | 3 (0-5) | 934 (927-1,011) |
| `outturn_by_year_department` (537 cells) | first | 10 (10-12) | 1,480 (1,447-1,635) | 7 (7-12) | 1,461 (1,430-1,559) |
| `outturn_by_year_department` | second | 10 (8-10) | 1,453 (1,443-1,478) | 7 (0-10) | 1,460 (1,450-1,473) |

The aggregation answers in a few milliseconds and the forced DirectQuery query in about a second, in both orders and both cache states, with no overlap of the ranges. The warm DirectQuery runs are not faster than
the cold ones, so I saw no benefit of a warm cache for DirectQuery; the time is in SQL Server (the Extended Events durations of 1,036 and 1,416 ms for the two misses agree). That is one table with
exact repeats of 658,554 rows: compression flatters the scan, so a table of 100 million different rows would be slower, and I do not claim a figure for one.

Slow measure 1, `Outturn as at Release`, plain form against the rewrite, on the scale measures (`Outturn as at Release (scale, naive)` and `(scale)`):

| Query | Pass | Cold, plain | Cold, rewrite | Warm, plain | Warm, rewrite |
|---|---|---|---|---|---|
| `as_at_release_by_year` (151 cells) | first | 10 (10-13) | 9 (7-10) | 7 (4-11) | 8 (7-9) |
| `as_at_release_by_year` | second | 10 (8-17) | 8 (8-11) | 7 (6-7) | 7 (7-10) |
| `as_at_release_by_department` (1,931 cells) | first | 30 (27-38) | 30 (23-39) | 30 (27-35) | 24 (18-34) |
| `as_at_release_by_department` | second | 28 (23-30) | 25 (23-25) | 23 (19-32) | 29 (23-30) |
| `as_at_release_year_department` (9,065 cells) | first | 143 (132-143) | 137 (126-141) | 141 (127-143) | 130 (127-142) |
| `as_at_release_year_department` | second | 127 (122-133) | 130 (129-130) | 127 (120-133) | 124 (120-134) |

**The rewrite is not faster here, as on the real model.** The ranges overlap in every row, and the sign of the difference changes between the passes (cold 143 against 137 in the first pass of the stress shape, 127 against 130 in the second). The traces show why this says nothing about DirectQuery:
both forms are rewritten to the aggregation table (`matchFound`, four storage-engine queries, no DirectQuery event, nothing at SQL Server), so the 100 million rows are never scanned and what is timed is formula-engine work over 128,005
aggregated rows. The timings are of the same size as the 5 to 157 ms of the real model's Import table for the same measure. Whether the plain form would be slower than the rewrite if its filter on `Release` were applied to the DirectQuery table is **designed, not run**.

Slow measures 2 and 3 cannot run on the scale fact and I did not force them. The rank of the year-to-date variance % reads `Fact Plan`, `Spending Review Group`, the plan-basis rules and the calculation groups, none of which is in the scale model (the replica holds the outturn
fact only, and the plan is published by Spending Review group, not by the department keys of the outturn). The weighted allocation reads `Allocation Bridge (derived)`, a 108-row table of the workforce files. Neither reads `Fact Outturn`'s rows in a way a bigger fact would change.

### Size (VertiPaq)

`powershell.exe -NoProfile -File tools/run_dax.ps1 -WindowTitle "UKGroupFinanceScale*" -Vpax <scratch file>.vpax`, then `uv run tools/vpax_summary.py <file>.vpax --out-dir evidence/perf/scale/vpax` (the raw file is not committed): [tables.csv](../evidence/perf/scale/vpax/tables.csv), [columns.csv](../evidence/perf/scale/vpax/columns.csv).
The aggregation table is 128,005 rows and 3,179,600 bytes; the DirectQuery table holds no data in the model (6,200 bytes of metadata). The largest tables are the copies of the real dimensions (`Account`, `Organisation (as reported)`, about 10.7 MB each), as in the real model.

### The refresh policy

`Fact Outturn Month Agg (scale)` has `refreshPolicy` (basic, a rolling window of 10 years, the last year refreshed) and its partition and `sourceExpression` filter `[period_start_date] >= RangeStart and [period_start_date] < RangeEnd`. A release restates only its own financial year
(sql test 303), so the year is the unit that changes; the window keeps all nine years of the data and one more. **Desktop stores the policy and never applies it**: refreshes here are TMSL with `applyRefreshPolicy: false` and I never called `RequestRefresh`, so no partition per year exists, the
polling expression never ran, and what the refresh did is run the one partition query with the parameters' default values (`RangeStart` 1 April 2018, `RangeEnd` 1 April 2027, which cover every period). What it does in the service (partitions by year, incremental refresh of the last one) is **designed, not run**.

**Folding is tested.** The one query of the aggregation table took 2,696.7 ms and returned 128,005 rows (`tools/run_dax.ps1 -Refresh`). The Extended Events capture [`evidence/aggregations/xe_refresh_agg.csv`](../evidence/aggregations/xe_refresh_agg.csv) holds it:
`select [_].[release_key], ... from [scale].[v_model_fact_outturn_month_agg] as [_] where [_].[period_start_date] >= convert(datetime2, '2018-04-01 00:00:00') and [_].[period_start_date] < convert(datetime2, '2027-04-01 00:00:00')`.
The date predicate reached SQL Server, as the spike found for a small table. No statement of that refresh read the DirectQuery view.

### Where this stops

- No report page and no visual on the scale model (the one blank page exists so that Desktop opens the project). Nothing was timed through Performance Analyzer.
- One machine, one run order each way, five runs per cell; the DirectQuery figure is for this exact-repeat table.
- BPA on the scale model (Tabular Editor 2, `te/bpa/rules.json`, [`evidence/scale/bpa_scale_model.txt`](../evidence/scale/bpa_scale_model.txt)): 13 findings, **6 of them at severity 3**, so the rule file would fail a `model-bpa` run on this model.
  CI runs that job on the real model only (`BPA_MODEL_DIR`), so no job fails, and this model is not covered by the committed counts in `evidence/bpa`. The six are all label rules:
  `Fact Outturn (scale)` and `Fact Outturn Month Agg (scale)` ("Derived table says so in its name and description", 2), their visible columns `Revision Number`, `Replica Id` and `Is Replica`
  ("Derived table has its visible columns in the Derived folder", 3) and the `Scenario` copy ("Authored table says so in its description", 1). They conflict with the label I chose: for a table whose name ends in `(scale)` the rules
  expect a description that begins `SYNTHETIC` and the display folder `Synthetic` (they were written for the synthetic tables), while every table and measure here says `SCALE REPLICA, test rig, not data`, which is what says plainly
  that the replica is not data; and the `Scenario` copy has the description of a dimension copy and not of the authored list. I did not change the rule file, because the committed counts for the real model are compared against it.
  The other seven are below severity 3: two are the string `Financial Year` relationship keys (severity 1; the real model has them too) and five are "unnecessary column" findings (severity 2) on columns that the aggregation mapping
  or a copied dimension holds (an aggregation column is used by the engine, not by a DAX expression).

## Not run

- Slow measure 3 at scale: the bridge has 108 rows; I did not time a larger bridge, so how the plain form grows is not tested.
- Slow measures 2 and 3 on the scale fact: they read tables that the scale model does not have (above), so they were not run there.
- No query was timed under the calculation groups' items on the restatement measures other than in the correctness tests
  (`tests/dax/769_restatement_under_time_and_unit.dax`, which is not a benchmark).
- No report page timing: no Performance Analyzer capture of a visual; the queries stand in for visuals. The rank queries carry the plan
  measure filter of the page, but the page itself was not timed.
- Cold runs through `dscmd` are not trustworthy to the last run (above); the traces cover the cold case once each.
- Ties in the rank (above), and the as-at measure under Time Intelligence items.
- Nothing in the Power BI service.
