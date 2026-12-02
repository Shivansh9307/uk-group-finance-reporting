# Limitations, designs and what is next

The first section lists the gaps I know about, each with its evidence. The second lists what I designed and did not run. The third says what I would do next.

## Limitations and known source errors

These are the gaps I know about. Each is in the docs with its evidence; none is hidden in a total.

- **A unit error in the source.** One NHS Pension Scheme line (`NHP903 X903A002`) is 1,000 times too large in three
  line-months, each corrected by a later release, and its offsetting line (`X903A003`) moves with it. `dw.dq_issue` holds nine
  findings and flags thirteen fact rows. Without the flag the gross restatement of December 2023 would be 8,645bn; with the
  flagged rows left out it is 13.9bn. The restatement measures have an `(excl. flagged)` variant and the page shows both.
  **Tested**: `sql/tests/309`, `310`; [docs/pages.md](pages.md#6-restatements).
- **Seven plan cells I could not explain.** Of the 364 cells of the plan variance reconciliation, seven stay `unexplained`,
  each under 1bn (0.1bn to 0.66bn against the annual file), none a headline item. They are named, and a test pins exactly
  those seven. [reconciliation.md](reconciliation.md#9-plan-variance-reconciliation-full-scope).
- **Home Office fee income is missing from the in-year files.** It is 1.11bn in the in-year files and 6.18bn in the annual file
  in 2024-25 for one fee category, and it explains a gap of 3.5 to 5.3bn a year in the Home Office's DEL. I do not know why the
  in-year files lack it. The 2025-26 figure is carried forward from 2024-25 because no annual file for 2025-26 exists, so it is
  explained, not measured.
- **Two capital DEL checks fail.** The Public Spending Statistics differ from the annual outturn for capital DEL (excluding
  Scotland) by -0.46% in 2023-24 and -0.36% in 2024-25, against a tolerance of 0.1%. The cause is unknown. A test pins these two
  as the only failures, so a third one fails the build ([reconciliation.md](reconciliation.md#known-residuals-published-not-hidden)).
- **A department-structure gap I have not traced.** On the current structure, the in-year outturn of DSIT is about 45% below the annual file in 2021-22 and
  2023-24 for all budgets, though within 2.1% for DEL. The gap is in layers that the annual file carries and the in-year file
  does not; I did not trace it.
- **The as-at rewrite gained nothing, and nor did the allocation's.** I rewrote `Outturn as at Release` in three forms. None was faster than the plain one
  beyond the spread of the runs, and the trace shows both forms are the same plan; the rewritten `Allocated Amount` is not measurably faster on
  its 108-row bridge ([docs/performance.md](performance.md)).
  I kept the plain form of both measures as hidden measures, as evidence.
- **No plan below the Spending Review group.** There is no department plan variance, because the plan is not published below
  the group ([ADR 0006](adr/0006-plan-grain-and-the-grain-guard.md)). The phased plan is my allocation, labelled derived
  everywhere it appears.
- **The full-scope database is local.** The restated annual files, the Public Spending Statistics, the OSCAR Plans, the NHS trust accounts, the workforce files
  and the forecast returns are about 977 MB (the sum of `bytes` in `data/manifest/files.csv`) and are not in git. CI rebuilds and tests the committed scope; the full-scope results are committed files and are
  hash-checked, not recomputed ([docs/evidence.md](evidence.md#what-ci-checks)). The data controls page needs the
  full-scope database.
- **One machine, one session.** The timings and screenshots come from one Desktop on one machine. They rank queries against
  each other and are not absolute figures.
- **The scale numbers are for exact repeats.** The replica repeats the same 658,554 rows 152 times, which flatters
  compression, so I claim no size or DirectQuery time for 100 million different rows. The scale model breaks six rules of the
  model checker that I did not relax (the rules expect another label for a replica); CI checks the real model only
  ([docs/performance.md](performance.md#where-this-stops)).
- **The side-car measure that cannot fail.** In the Analysis Services side-car `Outturn at Latest Release` equals `Outturn` in
  every year, which is right with no release chosen and proves nothing about the measure; I did not run it under a release
  slicer ([docs/analysis-services.md](analysis-services.md#evidence-all-files-in-evidenceas)).
- **Clicked once, by hand, on one machine.** Thirty steps (page buttons, both drill-throughs, the Back buttons and the
  tooltips) were followed in Desktop on 2 December 2026: 29 pass and one is observed, not verified. Opening Group detail
  from its tab with no group selected showed the Business and Trade figures, not the all-groups ones, probably because
  Desktop keeps the last drill-through filter for the session. Group detail always shows 2025-26 in millions, whatever year the
  Variance page shows (Keep all filters is off, a manual step recorded in the click test). **Tested**:
  [evidence/report/click_test.csv](../evidence/report/click_test.csv), [docs/click-test.md](click-test.md). The mobile layout and
  the tab order are not tested.
- **Colours on the forecast accuracy page.** Its series colours are not in the theme (Desktop assigns them), and one bar
  (pink) is below 3:1 contrast against the white background. The theme's own colours pass: 23 pairs, 0 fail
  ([evidence/report/contrast.csv](../evidence/report/contrast.csv), [docs/pages.md](pages.md)).
- **Security is tested in Desktop with an invented user map.** A security role was not run in the service, and I did not run the
  report under a role ([docs/security.md](security.md#designed-not-run)).

## Designed, not run

I use Power BI Desktop only ([ADR 0002](adr/0002-power-bi-desktop-only.md)). These need the service or a tag, and I have
not run them:

- **Everything that needs the Power BI service or Fabric**: scheduled refresh, a gateway, deployment pipelines, a workspace
  and an app, sensitivity labels, XMLA endpoints, Entra ID groups as role members, the app audiences, the form of
  `USERPRINCIPALNAME()` in the service, workspace roles that bypass row-level security, and the report under a role. ADR 0002
  puts them out of scope; [docs/productionisation.md](productionisation.md) and
  [ADR 0012](adr/0012-productionise-on-fabric-designed-not-run.md) design the route, and the security part is in
  [docs/security.md](security.md#designed-not-run).
- **The mobile layout and the tab order** ([docs/pages.md](pages.md#design-alternatives-chosen-and-what-i-dropped)).
- **The refresh policy as the service applies it** (partitions by year, the last year refreshed), a different connection string
  per Analysis Services target, and reprocessing an earlier month of the side-car after a restatement
  ([docs/performance.md](performance.md#the-refresh-policy), [docs/analysis-services.md](analysis-services.md#limits)).
- **Excel connected to a published model, and Excel connected as a security role.** The pivot ran on the local engine, as me.
  ([docs/excel.md](excel.md#what-it-does-not-prove)).
- **DirectQuery or Import over 100 million different rows.** I tested exact repeats only ([docs/scale.md](scale.md)).

## Roadmap

Built and tested: everything above, including the NHS trust accounts, the workforce pay bridge, the forecast accuracy and
the allocation with its what-if, the scale model with its traced hit and misses, the Analysis Services side-car and the
Excel PivotTable. What I would do next, in this order:

1. **Move the forecast accuracy colours into the theme** so the pink bar passes 3:1, and find out why Group detail keeps
   the last drill-through filter when it is opened from its tab (step 30 of the click test).
2. **Make the side-car measure testable.** Run `Outturn at Latest Release` under a release slicer on the side-car, so that
   the test can fail, and reprocess one earlier month after a restatement instead of only adding a new one.
3. **Trace the two reconciliation gaps I could not explain**: the DSIT hold-out and capital DEL in the Public Spending
   Statistics. Both are in [docs/open-questions.md](open-questions.md), with the evidence I have.
4. **Time a bigger allocation bridge**, so that the claim about the weighted allocation does not rest on 108 rows.
5. **Parse the six consolidated NHS provider accounts** instead of hand-keying 48 values, and keep the hand-keyed file as the
   independent check.

What needs the Power BI service (a refresh policy that makes partitions, scheduled refresh, row-level security for real
users, Analyze in Excel on a published model) stays **designed, not run** under [ADR 0002](adr/0002-power-bi-desktop-only.md).
The questions about the data that I could not settle are in [docs/open-questions.md](open-questions.md).
