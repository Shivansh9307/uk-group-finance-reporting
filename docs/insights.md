# What the numbers say

Twelve findings from the model, each with the figure as a file holds it, the file, and the label **tested** (a test or a recompute
reads the figure) or **untested** (my reading). None is a government statement. A figure shown here in billions or millions is
the file's figure divided and rounded half up to the places shown; `pipeline/tests/test_readme_numbers.py` checks the first five
against their files. Amounts are in pounds, nominal, from the in-year releases unless the item says otherwise.

## 1. The headline underspend is -1.3% on DEL, not -8.5%

My first version led with a variance of -110.24bn (-8.5%) in 2025-26. That set a voted limit (DEL) beside a forecast (AME). On
DEL only, the variance is -8.50bn on a plan of 645.98bn, which is -1.3%. AME is -101.74bn and stays out of the headline.

| Year | All four measures | DEL only | AME |
|---|---|---|---|
| 2022-23 | -148.76bn | -23.54bn (-4.2%) | -125.22bn |
| 2023-24 | -114.76bn | -7.34bn (-1.3%) | -107.42bn |
| 2024-25 | -123.75bn | -7.65bn (-1.3%) | -116.09bn |
| 2025-26 | -110.24bn (-8.5%) | -8.50bn (-1.3%) | -101.74bn |

A finance reader cares because a headline that mixes a limit with a forecast looks like a 8.5% underspend and is not one.
**Tested**: DAX test 801 and `sql/tests/802`; the cards of the executive summary read 637.49bn against a plan of 645.98bn
([screenshot_figures.csv](../evidence/report/screenshot_figures.csv)). Source:
[reconciliation.md](reconciliation.md#9-plan-variance-reconciliation-full-scope),
[plan_variance_reconciliation.csv](../evidence/full/plan_variance_reconciliation.csv),
[ADR 0007](adr/0007-del-headline-ame-reconciled-separately.md).

## 2. AME is where the first look and the final figure part

Departmental AME is a forecast in the plan and a first look in the in-year files. In 2024-25 resource AME is 471.2bn in-year,
495.8bn in the annual file and 494.6bn in PESA December 2025. The AME variance is 101.7bn to 125.2bn a year, of which the move
from first look to final is -22.8bn in 2024-25 and +38.3bn in 2022-23. The largest category gaps are take-up of provisions
(-17.6bn) and impairment and revaluation (-14.0bn). PESA 2026 also moves ringfenced depreciation from resource DEL to resource
AME: RDEL changes by -19.9bn, -40.1bn and -46.9bn in 2022-23, 2023-24 and 2024-25, and RAME by +20.0bn, +40.3bn and +44.6bn.

A finance reader cares because a year-end AME entry (provisions, impairments) can move a total by tens of billions after the
in-year files stop. **Tested**: the three resource AME figures are sums of
[plan_variance_reconciliation.csv](../evidence/full/plan_variance_reconciliation.csv); the basis change is
[pesa_2026_basis_change.csv](../evidence/full/pesa_2026_basis_change.csv); the other figures are in
[reconciliation.md](reconciliation.md#9-plan-variance-reconciliation-full-scope).

## 3. Defence capital DEL is 8.4% under plan in 2025-26, and an independent source agrees

The plan for Defence capital DEL is 23,130,816 (GBP thousand) and the outturn 21,190,058: a variance of -1,940,758, a variance
share of -0.083904 in the file. The Public Spending Statistics give 21,133,290, within 0.3%. The reconciliation gives the cell the
verdict ok, which for a DEL cell this size means an independent outturn confirms it. A finance reader cares because it is a
real underspend that two sources see, not a basis effect. **Tested**:
[plan_variance_reconciliation.csv](../evidence/full/plan_variance_reconciliation.csv),
[reconciliation.md](reconciliation.md#9-plan-variance-reconciliation-full-scope).

## 4. Paybill rose by 1.91bn in 2025-26, and the pay rate is most of it

The departmental paybill was 21.23bn in 2024-25 and 23.14bn in 2025-26, a change of 1.91bn. My bridge splits it into volume
385,134,028, rate 1,546,381,167, organisation mix -7,224,771 and entry and exit -15,181,613 (pounds). The workforce files cover
93.8% of full-time equivalents and map 76.8% of the paybill, and the Ministry of Defence's coverage is 45.5% because three of its
files hold rows I quarantined, so the bridge is of the mapped paybill, not of the whole. A finance reader cares because it
separates more staff from higher pay. **Tested**: DAX tests 902 and 910, [screenshot_figures.csv](../evidence/report/screenshot_figures.csv),
[open-questions.md](open-questions.md) question 8. The split is my method. The tie difference the page shows is an identity, not a test of
the volume ([pages.md](pages.md#11-pay-bridge)).

## 5. The departments' own forecasts beat my simple methods once the flagged returns are out

Over every year and return, the department's own full-year forecast has a weighted absolute percentage error of 31.4%. With the
268 flagged return cells left out it is 14.5%. On the cells that all three methods scored, without the flagged returns, the
department's error against my run-rate and seasonal methods is 6.4% against 9.2% and 14.2% in FY2018-19, 6.2% against 7.1% and
6.5% in FY2019-20, 9.3% against 13.4% and 14.2% in FY2020-21, 7.2% against 14.4% and 10.6% in FY2021-22, and 7.3% against 13.6%
and 14.2% in FY2022-23: the department is lowest in all five. One return, the Foreign, Commonwealth and Development Office's
R0 of FY2020-21 (keyed in pounds, not thousands), moves that year's error from 10.8% to 91.6%. A finance reader cares because a
forecast accuracy table that keeps unit errors says the opposite of the truth. **Tested**: DAX tests 921 and 928,
[screenshot_figures.csv](../evidence/report/screenshot_figures.csv),
[forecast-returns.md](data-dictionary/forecast-returns.md), [pages.md](pages.md#12-forecast-accuracy).

## 6. One unit error in the source would have swamped a restatement

The NHS Pension Scheme line `NHP903 X903A002` is 1,000 times too large in three line-months, and its offsetting line moves with
it. The gross restatement of December 2023 would be 8,645,154,822 (GBP thousand, 8,645bn); with the flagged rows left out it is
13,885,737. The restatement measures have an excluding variant and the page shows both. **Tested**: `sql/tests/309` and `sql/tests/310`,
[model.md](model.md), [pages.md](pages.md#6-restatements).

## 7. The 2025-26 outturn has been revised down since it was first reported

As at the March 2026 release, the 2025-26 outturn is 946.82bn against 958.29bn when first reported, a revision of -11.47bn. At
the latest release the revision since first reported is -19,420.3m, or -1.5%, over all departments. A finance reader cares
because a year that is still being restated is not a fixed baseline. **Tested**: DAX tests 799 and 797,
[screenshot_figures.csv](../evidence/report/screenshot_figures.csv).

## 8. The sum of the NHS provider accounts does not equal the consolidated accounts

For 2024-25 the provider sum is above the consolidated operating income by 267.0m, differs from operating expenses by -270.1m
(expenses carry a minus sign), is 569.8m below the consolidated total assets and 343.2m below cash. In 2019-20 the operating income gap
is 1,355.1m (provider sum 93,356.1m against 92,001.0m). The consolidated figures are hand-keyed from the
published report, with their pages, and the gap is a difference, never a sum. **Tested**: DAX test 162,
[tac_elimination_gap.csv](../evidence/full/tac_elimination_gap.csv), [pages.md](pages.md#10-nhs-elimination-control).

## 9. The NHS cash flow I derive does not match the published one line by line

For 2024-25 the net change in cash is -729.9m derived against -728.6m published, so the total nearly ties. The lines do not: the
operating residual is -6,997m and the investing residual +6,115m (property, plant and equipment +5,847.4m). The published
non-cash adjustments of 6,847.7m have no counterpart in the two primary statements. I read the operating residual as
depreciation, impairments and similar items; that reading is mine and is **untested**
([open-questions.md](open-questions.md) question 7). The residual is shown, not forced to zero. Figures: **tested**,
[screenshot_figures.csv](../evidence/report/screenshot_figures.csv),
[tac_cash_flow_section_residual.csv](../evidence/full/tac_cash_flow_section_residual.csv), [pages.md](pages.md#9-nhs-cash-flow).

## 10. The Cabinet Office administration pool allocates to the pound

My allocation rule spreads the 2025-26 Cabinet Office administration pool of GBP 602,847 thousand over the 20 departments that
publish enough workforce data, by payroll full-time equivalent; 35 live departments have none. The weights give Work and
Pensions 23.9%, HM Revenue and Customs 18.3% and Defence 14.7%. The allocated amounts add back to the pool with a difference of 0.
It is a method, with an authored rule and a synthetic what-if on top, and not a government finding. **Tested**:
[allocation_year_summary.csv](../evidence/full/allocation_year_summary.csv), [pages.md](pages.md#13-allocation-and-what-if),
[allocation.md](data-dictionary/allocation.md).

## 11. Every plan cell has a verdict

The plan variance reconciliation covers 364 cells (year, Spending Review group and plan measure): 233 ok, 4 fixed, 120 explained
and 7 unexplained. The seven are each under 1bn, 0.1bn to 0.66bn against the annual file, and a test pins exactly those seven.
**Tested**: `sql/tests/802`, [plan_variance_reconciliation.csv](../evidence/full/plan_variance_reconciliation.csv),
[reconciliation.md](reconciliation.md#9-plan-variance-reconciliation-full-scope).

## 12. What I could not explain

- Public Spending Statistics capital DEL differs from the annual outturn by -0.46% in 2023-24 and -0.36% in 2024-25, against a
  tolerance of 0.1%. The cause is unknown.
- On the current structure the in-year outturn of DSIT is below the annual file by -8.66bn (-45.2%) in 2021-22 and -10.53bn
  (-44.5%) in 2023-24 for all budgets, though within 2.1% at DEL level. I did not trace it.
- Home Office fee income is 1.11bn in the in-year files and 6.18bn in the annual file in 2024-25. I do not know why the in-year
  files lack it.

**Tested** as gaps: the figures are in [reconciliation.md](reconciliation.md#known-residuals-published-not-hidden) and
[current_structure_holdout.csv](../evidence/full/current_structure_holdout.csv); the causes are open
([limitations.md](limitations.md)).

## Figures I do not quote

I have not computed a real-terms growth rate from 2018-19 to 2025-26, a year-on-year net expenditure growth, a DEL variance by
group for 2024-25, or a share such as the part of the paybill change that is rate. No committed test returns them.
