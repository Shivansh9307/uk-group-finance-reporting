# 0011. The partition side-car runs on Analysis Services, not as Power BI incremental refresh

## Status

Accepted

## Context

I wanted to show what closing a month looks like when the data has partitions: add one, process it, and check that the
engine's figures still tie to SQL. Power BI's own route to partitions is incremental refresh, but Desktop stores a refresh
policy and never applies it (the partitions by year are created by the service), and I use no service
([0002](0002-power-bi-desktop-only.md)). SQL Server 2022 Developer includes an Analysis Services Tabular instance that
runs on my machine and does create, add and process partitions.

## Decision

A small second model, `model_as/`, runs on that local instance. It is a compatibility-1600 Tabular model in TMDL with
`Fact Outturn` and four dimensions, 99 Import partitions of one fiscal month each, three measures and no refresh policy,
no `RangeStart` or `RangeEnd`. The Tabular Editor 2 command line deploys it to three databases on the instance
(`UKGroupFinance_dev`, `_test`, `_prod`). `ukfr as-sidecar close-month` copies one month of real rows from the warehouse
into the side-car SQL database `UKGroupFinance_as` in one transaction and then adds and processes one partition. It is
described everywhere as Analysis Services partitions, and never as incremental refresh. CI does not touch it: the hosted
runner has no Analysis Services, so the reasoning of [0008](0008-evidence-ledger-not-dax-in-ci.md) is unchanged and the
engine's side of the side-car is recorded evidence, not a CI check.

## Consequences

- The service account of Analysis Services needs read access to the side-car database, so `ukfr as-sidecar create
  --grant-read-to` creates a server-level SQL login for it. The login survives a rebuild of the database; the way to remove
  it is written in [analysis-services.md](../analysis-services.md#limits). The grant was **observed**, not tested.
- A redeploy with `-P` replaces the database's partitions with the TMDL's and removes any month closed since the TMDL was
  generated. `-KeepPartitions` leaves `-P` out. Both were run on the test database.
- The two steps of a close are not one transaction: if the engine step fails after the SQL commit, the rows stay and the
  command prints the exact command that finishes the job.
- The three databases read one SQL database, so they hold the same data; this shows deployment to three targets, not three
  environments. Reprocessing an earlier month after a restatement, and a different connection string per target, are
  **designed, not run**.
- What this proves is partition handling and a tie to SQL. It makes no claim about refresh policies, the service, query
  speed or memory.

## Evidence

- All in `evidence/as/`, run on the local instance. **Tested**: before the close 9 of 9 financial years tie, with 99
  partitions and 652,668 rows in all three databases; the close added `P202603` with 5,886 rows, giving 100 partitions
  and 658,554 rows, and 9 of 9 years tie to the side-car and to the warehouse after it ([partitions_prod_after.csv](../../evidence/as/partitions_prod_after.csv),
  [tie_source_after.csv](../../evidence/as/tie_source_after.csv)).
- A second close is refused in SQL and in the engine; a month that fails its row check is removed again; a `-P` redeploy
  removes a closed month and `-KeepPartitions` keeps it: [deploy_checks.txt](../../evidence/as/deploy_checks.txt).
- Tests that need no service: `pipeline/tests/test_as_sidecar.py`. Full account: [analysis-services.md](../analysis-services.md).
