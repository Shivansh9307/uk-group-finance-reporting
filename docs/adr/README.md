# Decision records

Why the project is built the way it is, one page each, with the evidence behind it.

| Record | Decision |
|---|---|
| [0001](0001-record-architecture-decisions.md) | Keep short architecture decision records |
| [0002](0002-power-bi-desktop-only.md) | Build and prove everything in Power BI Desktop |
| [0003](0003-import-not-directquery.md) | Import mode, not DirectQuery |
| [0004](0004-revision-deltas-not-stacked-snapshots.md) | Store revision deltas, not stacked snapshots |
| [0005](0005-type-2-organisation-and-durable-key.md) | A Type 2 organisation dimension on a letter-prefix durable key, with authored overrides |
| [0006](0006-plan-grain-and-the-grain-guard.md) | Compare a plan only at the grain it is published at, and enforce it in the model |
| [0007](0007-del-headline-ame-reconciled-separately.md) | The headline plan variance is DEL only, and AME is reconciled separately |
| [0008](0008-evidence-ledger-not-dax-in-ci.md) | An evidence ledger that CI checks, instead of running the DAX tests in CI |
| [0009](0009-scale-replica-as-exact-copies.md) | The scale replica is exact copies of the real fact, with no noise |
| [0010](0010-composite-model-with-a-month-aggregation.md) | A composite scale model with a month aggregation, kept out of the real model |
| [0011](0011-analysis-services-side-car-not-incremental-refresh.md) | The partition side-car runs on Analysis Services, not as Power BI incremental refresh |
| [0012](0012-productionise-on-fabric-designed-not-run.md) | Productionise with deployment pipelines and XMLA tests, on the existing warehouse first (**designed, not run**; the [blueprint](../productionisation.md)) |

[0000](0000-template.md) is the template for a new record.
