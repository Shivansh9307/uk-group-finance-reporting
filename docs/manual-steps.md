# Manual steps in Desktop

`pbir` 0.9.33 cannot write two settings that the executive summary needs, so they are clicks in Power BI Desktop. Both
limits are **tested**: tab order in `docs/spikes/pbir_coverage.md` (row 12b), and measure-driven alt text on 2026-12-11
(the calls below were run against the summary page and wrote nothing to the container). Each is done once, in one Desktop
session, followed by Save and a review of the diff.

| Setting | Why it is manual | Rule |
|---|---|---|
| Alt text bound to a measure (fx) | `visuals cf --measure "general.altText ..."` and `set <visual>.general.altText` resolve `general` to the visual's own object, not the container, so the binding is not written | ACC-01 |
| Tab order | `set` rejects `tabOrder` | ACC-03 |

**A rebuild of the page with `tools/build_report.sh exec` removes every visual and adds it again, so it drops both
settings.** After a rebuild, do this session again. Until then, each visual keeps the static alt text the build script
gives it, which holds no figure.

## Session: executive summary, 2026-12-11

### Before

1. Close Desktop if it is open, then open `model/UKGroupFinance.pbip` and wait for the window title `UKGroupFinance`.
2. Run `powershell.exe -NoProfile -File tools\run_dax.ps1 -Refresh` so that the measures have data (Desktop keeps none
   between sessions).
3. Open the **Executive summary** page.

### 1. Bind alt text to measures (seven visuals)

For each visual below: select it on the canvas, then **Format** pane > **General** > **Alt text** > the **fx** button >
**Format style: Field value** > **What field should we base this on?**: the measure in the table > **OK**. Every measure is
in the display folder **Report Labels** of **Fact Outturn**.

| Visual (name in the Selection pane) | What it is | Measure |
|---|---|---|
| `chart_year` | outturn by year, real terms | `Trend Chart Alt Text` |
| `chart_dept` | ten largest departments | `Department Chart Alt Text` |
| `p2_variance` | panel 2 callout, variance to phased plan | `Year to Date Variance Alt Text` |
| `p2_status` | panel 2 status word | `Year to Date Status Alt Text` |
| `p2_pct` | panel 2 tile, variance % | `Year to Date Variance % Alt Text` |
| `p2_phased` | panel 2 tile, phased plan | `Year to Date Phased Plan Alt Text` |
| `p2_basis` | panel 2 tile, outturn (DEL) | `Year to Date Outturn Alt Text` |

The five panel 2 measures say "not yet available" after a year-end release, when the cards show a dash, so a screen
reader does not read the dash (test 779 checks both texts).

### 2. Set the tab order

**View** > **Selection** > the **Tab order** tab. Drag the visuals into this order (reading order: the message, the cards,
the charts, the detail, then the page buttons), and take the four items at the end out of the tab order with the control
beside each item.

| Order | Visual | What it is |
|---|---|---|
| 1 | `page_title` | page title |
| 2 | `page_subtitle` | basis line (units, prices, structure, plan) |
| 3 | `latest_release` | latest release card |
| 4 | `headline` | the headline sentence |
| 5 | `p1_variance` | panel 1 callout |
| 6 | `p1_status` | panel 1 status word |
| 7 | `p1_pct` | panel 1 tile, variance % |
| 8 | `p1_plan` | panel 1 tile, plan |
| 9 | `p1_basis` | panel 1 tile, outturn |
| 10 | `p2_variance` | panel 2 callout |
| 11 | `p2_status` | panel 2 status word |
| 12 | `p2_pct` | panel 2 tile, variance % |
| 13 | `p2_phased` | panel 2 tile, phased plan |
| 14 | `p2_basis` | panel 2 tile, outturn |
| 15 | `p3_outturn` | panel 3 callout |
| 16 | `p3_del` | panel 3 tile, DEL |
| 17 | `p3_ame` | panel 3 tile, AME |
| 18 | `p3_nonbudget` | panel 3 tile, non-budget |
| 19 | `chart_year` | trend chart |
| 20 | `chart_dept` | department chart |
| 21 | `footnote` | footnote on DEL, AME and the plan |
| 22 to 32 | `nav_01` to `nav_11` | page buttons, in their order on the page |
| out | `p1_head`, `p2_head`, `p3_head` | panel headings: each callout's alt text carries its heading, so a screen reader would hear it twice |
| out | `nav_bar` | the bar under the current page button, decorative |

### 3. Save and close

**File** > **Save**, then close Desktop.

### After the session (my checks)

1. `git status` and `git diff --stat`: Desktop's Save rewrites many files. Keep only the changes to the visuals above;
   restore `$schema` in `model/UKGroupFinance.pbip` and `model/UKGroupFinance.Report/definition.pbir`, and restore every
   other rewritten file with `git checkout`.
2. Check each binding with `pbir get`: the alt text of the seven visuals is a measure expression naming the measure in the
   table above, and no other visual changed.
3. Check the tab order in each visual's `visual.json` (`position.tabOrder`, read only): the numbers follow the table
   above, and the four items left out are marked as out of the tab order.
4. Run `pbir validate --qa` and `pbir bpa`, regenerate `evidence/report/pbir_bpa.csv`, and record the result in
   `docs/audits/` against ACC-01 and ACC-03.
