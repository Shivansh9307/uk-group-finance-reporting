# 0012. Productionise with deployment pipelines and XMLA tests, on the existing warehouse first

## Status

Proposed

## Context

[0002](0002-power-bi-desktop-only.md) keeps the project in Power BI Desktop, so the service side is described and not run.
A reader asking how this PBIP and CI setup would go to the service has had only a list of features. The blueprint
([productionisation.md](../productionisation.md)) turns that list into a design. [0008](0008-evidence-ledger-not-dax-in-ci.md)
exists because CI has no engine to run DAX; a workspace over the XMLA endpoint would be that engine.

## Decision

This is a proposal. Nothing in it has run.

- Release through deployment pipelines (Dev, Test, Prod) with parameter rules for `Server` and `Database`, and a GitHub
  Actions deploy to Test on merge and to Prod after a manual approval.
- CI runs the DAX tests and the role cases against the Test workspace over the XMLA read-write endpoint as a service
  principal. The evidence ledger stays as a second check.
- Data: first Option A, the SQL Server warehouse behind an on-premises data gateway with a scheduled refresh. Option B
  (Lakehouse, Warehouse, one Data Pipeline) second.
- The model stays Import ([0003](0003-import-not-directquery.md)). The real fact gets a policy with yearly partitions, because
  its rows are revision deltas and a release only touches its own year.

## Alternatives

- Fabric first (Option B): rewrites table definitions and moves every control, so I would be changing the platform and the
  proof at once.
- Deploy only through Git integration, with no pipeline: no per-stage source rules.
- `fabric-cicd` instead of Tabular Editor 2 or the REST APIs: not checked on Learn, so not chosen.
- Direct Lake for the whole model: it needs a Fabric capacity and has no model partitions or user-defined aggregations.

## Consequences

- The role cases need real test accounts, because a service principal cannot be a role member; the local user map is invented.
- The real fact view needs a date column for the policy.
- The side-car of [0011](0011-analysis-services-side-car-not-incremental-refresh.md) would be retired.
- Feature names and limits come from Microsoft Learn on 2026-12-02 and may change.

## Evidence

**Designed**, not run. The pages used, and the repository files each row of the design starts from, are in
[productionisation.md](../productionisation.md).
