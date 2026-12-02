# 0009. The scale replica is exact copies of the real fact, with no noise

## Status

Accepted

## Context

The real outturn fact has 658,554 rows and nothing about it needs a bigger table. I still wanted to test the design
choices that only matter on a large fact (DirectQuery, user-defined aggregations, a composite model, a refresh policy)
without inventing data and without putting anything synthetic near a real total. That needed a table of about 100 million
rows whose contents I could check.

The options were to generate random rows, to copy the real rows and perturb the amounts so the copies look like different
data, or to copy the real rows exactly.

## Decision

`scale.fact_outturn` is `dw.fact_outturn` repeated 152 times (the smallest factor that gives at least 100 million rows),
every key and every amount unchanged, plus `replica_id` and `is_replica`. It lives in its own schema, is labelled
`SCALE REPLICA` in its description and in the README register, is built by `ukfr scale build` and not by `ukfr build`,
and nothing in the warehouse, the real model or the report reads it. I did not add noise and I did not generate rows.

## Consequences

- A total over the replica is exactly 152 times the real total, to the last decimal, so a tie is a test that can fail.
  Perturbed amounts would give a table whose totals could not be checked, and a performance test of query plans does not
  need varied values.
- Exact copies flatter the storage engine: a columnstore index stores each distinct value once per row group, so the table
  is 608.1 MB (reserved) for 100,100,208 rows. A test of size on this table says almost nothing, and I do not claim a
  size or a DirectQuery time for 100 million different rows. The timings rank the aggregation against the DirectQuery path;
  they are not a forecast of any other table.
- The replica collapses into one aggregated row per real key combination, which is correct for an aggregation and is what
  the tie checks. A test that needs a grain that does not collapse can use `replica_id` with the existing keys.
- Keeping real keys unchanged means no replica-specific release or organisation key exists. A test that wanted one would
  have to build it, and would lose the exact tie.
- The replica is not part of CI's normal build. CI builds it at factor 2 in the committed-scope database and runs the scale
  tests there; the 152-fold build is local.

## Evidence

- Build result, as the build wrote it: [evidence/scale/scale_build.csv](../../evidence/scale/scale_build.csv) (100,100,208
  rows, total equal to 152 times the real total, 152 of 152 row groups compressed). **Tested**:
  `uv run --project pipeline ukfr scale build --factor 152`.
- The tie, the row-for-row copy of replica 0 and the isolation from the warehouse: `sql/tests/961` to `965`,
  `pipeline/tests/test_scale_files.py`, `pipeline/tests/test_scale.py`. All **tested**; [scale.md](../scale.md) lists what each proves.
- A planted error in one amount made 961 and 962 fail on a factor-2 database: **observed** once by hand, no result file.
