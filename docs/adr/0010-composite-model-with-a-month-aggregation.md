# 0010. A composite scale model with a month aggregation, kept out of the real model

## Status

Accepted

## Context

[0003](0003-import-not-directquery.md) keeps the real model in Import mode, and said the decision would have to be
reopened for a much larger fact. With the replica of [0009](0009-scale-replica-as-exact-copies.md) I could test what the
alternative looks like on 100 million rows: a DirectQuery detail table, an Import aggregation table that serves the common
queries, and dimensions that serve both.

The questions were which grain the aggregation should have, whether a query that should hit it does, and whether a query
that cannot hit it fails visibly or silently.

## Decision

The scale model (`model_scale/UKGroupFinanceScale.pbip`, a separate project) has:

- `Fact Outturn (scale)`, DirectQuery on `scale.v_model_fact_outturn` (100,100,208 rows);
- `Fact Outturn Month Agg (scale)`, Import, hidden, on `scale.v_model_fact_outturn_month_agg` (128,005 rows: month x
  department x account x release), mapped to the detail table with user-defined aggregations (`GroupBy` on the four keys,
  `Sum` of the amount, `Count` of rows);
- the nine dimensions as the real `dw.v_model_*` views, in Dual mode.

The four keys are the cuts a page of the real report makes of outturn (the year through the month, the department, the
statement line through the account, the release). Organisation, sub-segment, control budget and scenario are left out so
that a query by one of them is a deliberate miss. I kept the aggregation out of the real model: its 658,554 rows do not need
it, and the real model's tests, expected values and ledger stay as they are.

## Consequences

- A query at the aggregation's grain is answered by the Import table and sends nothing to SQL Server. A query by a column
  the aggregation lacks falls through to DirectQuery and sends one statement. **Tested** with traces and Extended Events.
- A miss is not an error: it is a slower answer, and only a trace shows it. A column of the aggregation table whose data type
  differs from the detail column never hits and raises no warning (**tested** in the Desktop spike, not re-traced in this
  model). That is why every hit and every miss in this model has a trace behind it.
- The two answers agree: the aggregation and a forced DirectQuery measure differ by 0 in all 537 department-by-year cells.
- The aggregation and a copied dimension leave findings in the Best Practice Analyzer that conflict with the label I chose
  for a replica (6 at severity 3). CI runs that job on the real model only, so none fails; I did not change the rule file.
- The plan, the allocation and the Spending Review group are not in the scale model, so two of the three slow measures of
  the real model cannot be run on it.
- Whether this design would beat Import on 100 million different rows, and what loading them into Import would cost, I
  did not test.

## Evidence

- One hit and two deliberate misses, each with its rewrite event, storage-engine queries and the statements that reached SQL
  Server: [evidence/aggregations/aggregation_cases.json](../../evidence/aggregations/aggregation_cases.json) and the
  captures beside it. **Tested**: `tools/trace_query.ps1`, `tools/xe_capture.ps1`; the table is in
  [performance.md](../performance.md#one-hit-and-two-deliberate-misses-traces-and-extended-events).
- The tie to the real totals: [evidence/scale/dax_tests.csv](../../evidence/scale/dax_tests.csv), 8 of 8 pass, and
  every cell of two tests equal to 152 times the real cell (`pipeline/tests/test_scale_model.py`).
- Timings, aggregation against forced DirectQuery in both run orders: [performance.md](../performance.md#timings-on-the-scale-copy)
  (a few milliseconds against about a second; one machine, exact-repeat table).
- The refresh policy on the aggregation table is stored and never applied by Desktop; its date predicate reaching SQL Server
  is **tested** ([evidence/aggregations/xe_refresh_agg.csv](../../evidence/aggregations/xe_refresh_agg.csv)); what the
  service would do with it (partitions by year) is **designed, not run**.
