# Aggregation evidence for the scale model

What is here and how to read it. The method and the numbers are in [docs/performance.md](../../docs/performance.md#scale-the-aggregation-the-refresh-policy-and-the-as-at-measure-on-100-million-rows).

| File | What it is |
|---|---|
| `aggregation_cases.json` | one entry per traced query: the rewrite events of the engine, the DirectQuery events and SQL, the storage-engine query count, and the statements SQL Server saw, written by `tools/summarise_aggregations.py` |
| `traces/` | the compact form of each trace (`tools/compact_traces.py`): timings, counts and the first lines of the plans |
| `xe_<case>.csv` | the Extended Events capture of one run, written by `tools/xe_capture.ps1` and compacted by `tools/compact_xe.py`: one row per statement SQL Server completed for the database, with its client, duration and row count. Schema probes and connection housekeeping of the Mashup Engine are collapsed into `summary` rows with a count |
| `xe_refresh_agg.csv` | the same for the data refresh of the whole scale model: the folding proof |

## An empty capture is a file with a header and no row

A `hit` capture (`xe_hit_*.csv`) holds only the header line. That is the result, not a failed capture: no statement reached SQL Server while the query ran.
What shows that the same recipe does capture statements:

- **The misses.** `xe_miss_*.csv` come from the same session recipe, the same trace command and the same database, and each holds the one DirectQuery statement of the run (client `Framework Microsoft SqlClient Data Provider`), with the row count of the query's result.
- **A positive control.** `xe_control_hit_year_department.csv` is a run of the hit query `103` with one statement known to reach SQL Server issued from `sqlcmd` while the session is open (`SELECT COUNT_BIG(*) AS control_rows FROM scale.v_model_fact_outturn_month_agg`). The capture holds that statement and nothing else, and the trace of the query is `matchFound` with no DirectQuery event. So the session sees a statement sent while the hit query runs, and the hit query sent none.
  The control session was started with `-ExcludeClientApp` for the client name of a test run that was using the same database at the time (the capture is database-wide); the other captures were taken without the exclusion and hold no statement from any client.

What this does and does not prove: one capture per query, cold cache, on one machine; the claim "0 statements" is for the window of that run. **Tested**: `pipeline/tests/test_scale_model.py` reads `aggregation_cases.json` and requires a hit to have `matchFound`, no DirectQuery event and 0 statements, the control to have exactly its one statement, and a miss to have `attemptFailed` and exactly one.
