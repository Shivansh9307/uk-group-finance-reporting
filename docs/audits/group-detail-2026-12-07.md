# Design-rule audit: Group detail

Out of date: predates the 12-08 to 12-10 redesign and rule changes; superseded by the page-tier audit.

- **Page**: Group detail (`953e52b5d0b1b08c`, Drillthrough, 1280x720)
- **Report**: `model/UKGroupFinance.Report`
- **Date**: 2026-12-07
- **Commit audited**: `59e789d` (the report and model files had no uncommitted changes)
- **Rules**: `standards/design-rules.md`, 57 rules
- **Stakeholder file review date**: none, because `standards/stakeholders.md` does not exist yet

How I checked: each rule's check line, against the page's PBIR files (read only), the theme `ukfr-finance.json`, the TMDL under `model/UKGroupFinance.SemanticModel/definition/`, and the output of `pbir validate model/UKGroupFinance.Report --qa` and `pbir bpa run model/UKGroupFinance.Report` run on 2026-12-07. I did not open Desktop, take screenshots or run DAX in this audit, so anything that needs the rendered page or the data is marked **not verified**. Every result here is **tested** in the sense that it comes from those files and commands; no fix has been built yet.

| Rule | Result | Evidence | Fix type |
|---|---|---|---|
| MSG-01 Know the reader and the decision before designing | fail | `standards/stakeholders.md` does not exist. No reader, decision or tolerance is written down for any page. | visual-only |
| MSG-02 Lead with one key message sentence, built from the data | fail | No measure in the model writes a key message (no message, headline or status text measure in `definition/tables/*.tmdl`). No sentence on the page under the header. | model/DAX |
| MSG-03 Title describes; the message judges | pass | Title block "Group detail: outturn and phased plan" / "GBP millions, always 2025-26, not the Variance year; DEL; the monthly plan is derived, not published": unit, year 2025-26, DEL, and that the monthly plan is derived; no evaluative word. | visual-only; model/DAX in part |
| MSG-04 General to specific, on one screen | fail | Lowest visual edge 696 of page height 720 (no scrolling); zone order: the cards sit to the right of the month chart (both at y 140), not in a row above it. | visual-only |
| MSG-05 Highlight the item the message names | fail | No flag measure in the model, and no conditional-format rule on the page points at one named item. No measure in the model writes a key message (no message, headline or status text measure in `definition/tables/*.tmdl`). | model/DAX |
| LAY-01 Lay the page on a module grid | fail | 11 of 11 visuals have x, y, width or height off the 8 px grid (heights 36, 38, 52, 76, 84, 116, 244, 300; the page buttons sit at y 93). Rows do share top edge and height, and `pbir validate --qa` reports no overlap. | visual-only |
| LAY-02 Group by space, not by decoration | fail | Theme `ukfr-finance.json`: `visualStyles.*.*.border.show = true` (#D1D5DB, 1 px) and `background.show = true` apply to every chart, card and table (only text boxes, buttons, shapes and the page navigator turn them off); `visualStyles.page.*.background` is #F3F4F6, so the canvas is not white. No image visual or animation on the page. | visual-only |
| LAY-03 The same header on every page | pass | Title text box at (24,0) 780x52, basis text box at (24,52) 1020x38 and card `latest_release` at (1064,8) 192x76, bound to the measure `Latest Release in View`, on every full page; no slicers. | visual-only |
| LAY-04 Navigation in a fixed place, usable by everyone | n/a | Hidden drill-through page: it has no page buttons, only a Back button (120x36 at 24,92), checked under INT-04. | visual-only |
| LAY-05 Hide the filter pane and state the fixed basis | fail | `definition/report.json` has no `objects.outspacePane` setting, so the filter pane shows to readers. The report filter on `Fact Plan[Plan Measure]` (RDEL_EX_DEPN, CDEL) is stated as "DEL" only on pages that show a plan. | visual-only |
| KPI-01 At most six cards, in the top row only | fail | Four cards in a 2x2 block beside the month chart, not a top row. | visual-only |
| KPI-02 Every card carries its comparison | pass | Plan basis to date, phased plan, variance and variance % are all visible. | model/DAX |
| KPI-03 Card text names what and when | fail | "Plan basis, to date" and the others name no year. Titles sit above the value (new card default). | visual-only; model/DAX in part |
| KPI-04 A bullet graph, not a gauge | pass | No gauge, KPI visual or icon set: visual types on the page are among cardVisual, tableEx, pivotTable, bar, column, line, waterfall, textbox and actionButton. | visual-only |
| CHT-01 Choose the chart by the question | pass | Line on Period, ascending; no line crosses non-time categories. | visual-only |
| CHT-02 No pies, gauges or decorative chart types | pass | No visual of a listed type (checked from every `visualType`). | visual-only |
| CHT-03 Bridge plan to actual with a zero-based waterfall | n/a | No bridge on the page. | model/DAX |
| CHT-04 Label the data, drop the axis, integrate the legend | fail | `group_months` has two series and a separate legend. | visual-only; model/DAX in part |
| CHT-05 Zero-based linear axes, one axis per chart | fail | Line chart(s) `group_months` have no `valueAxis.start` set, so the axis starts where the data does; no secondary axis or log scale. | visual-only |
| CHT-06 Same unit, same scale | pass | No two charts on the page share a unit. | visual-only; model/DAX in part |
| CHT-07 Categories that add up: sorted, Top N then Other | n/a | No category breakdown that should add to a total (time axes, controls or tables of lines). | model/DAX |
| CHT-08 At most four lines on one chart | pass | No line chart draws more than two series. | visual-only |
| CHT-09 Cap and mark outliers | not verified | Needs the plotted values; I did not query them in this run. | model/DAX |
| CHT-10 Real terms beside nominal on long series | n/a | No money series of five or more years (percentages, releases, months or no chart). | model/DAX |
| CHT-11 Tables that read like statements | not verified | `grp_table` by period; alignment at defaults, not checked rendered. No vertical grid lines set on any table. | visual-only; model/DAX in part |
| CHT-12 Conditional formatting sparingly | pass | No table or matrix on the page carries a conditional-format rule. | visual-only |
| VAR-01 Scenario notation, within contrast limits | fail | `group_months` draws outturn and phased plan in theme data colours 1 and 2 (#0072B2, #B37400), not dark grey and outlined. | visual-only; model/DAX in part |
| VAR-02 Scenario codes, in a fixed order | fail | The cards and `grp_table` show outturn before the phased plan; labels use full words, consistently. | model/DAX |
| VAR-03 Variance names and signs | fail | No variance format carries a "+": `Format.ForUnit` in `functions.tmdl` gives `£#,##0.00"bn";-£#,##0.00"bn";...` (and the £m, £k forms), and the `Variance %` item and `Variance to Phased Plan %` use `0.0%;-0.0%;0.0%`. | model/DAX |
| VAR-04 Favourable or adverse by business impact | fail | Variances shown with no favourable/adverse colour or word; no visual uses the `Favourable/Adverse` item. | model/DAX |
| VAR-05 Relative variances as pins, with a guard | fail | `Variance %` (Scenario Comparison) and `Variance to Phased Plan %` divide by `ABS(plan)` and return BLANK only when the plan is zero or blank; a reference of the opposite sign gives a number, not N/A. | model/DAX |
| VAR-06 A tolerance band: favourable, on plan, adverse | fail | No tolerance object in the model; the `Favourable/Adverse` item returns 0 ("On plan") only when actual equals plan exactly. `standards/stakeholders.md` does not exist. | model/DAX |
| VAR-07 Period notation in words | fail | No text states that the financial year starts in April; "Plan basis, to date" says to date without the year. No period-label measure in the model. | model/DAX |
| COL-01 Grey for data; colour only for meaning | fail | Theme `dataColors` are eight hues (#0072B2, #B37400, #8E5EA2, #009E73, ...), so every chart draws its series in colour, not grey. | visual-only |
| COL-02 A sentiment palette that works without hue | n/a | No sentiment colour on the page. | visual-only |
| COL-03 Contrast for text and graphics | pass | Computed with the WCAG formula from the theme: text #1F2937 14.68:1 on white and 13.34:1 on the #F3F4F6 canvas, labels #374151 10.31:1, button text on #E5E7EB 11.86:1, lowest data colour #CC79A7 3.06:1, `bad` #D55E00 3.87:1. I did not check rendered colours in a screenshot. | visual-only |
| COL-04 One theme, one colour per meaning | pass | `pbir bpa run`: no PBIR_HARDCODED_COLOR finding on this page; colours come from the theme. | visual-only |
| TXT-01 Short numbers that survive filtering | fail | £m with one decimal: cards read 3,890.0m and 4,498.2m (`docs/pages.md`). The unit is stated once in the subtitle or titles. | visual-only; model/DAX in part |
| TXT-02 One glossary, one format each | fail | Abbreviations on the page (DEL) are not defined on the page, and the repository has no glossary (no file in `docs/` or the README mentions one). Amount formats are one family through `Format.ForUnit`. | model/DAX |
| TXT-03 No redundant words | pass | No projection or display name contains "Sum of", "Count of" or "Average of" (all fields are measures or renamed). I did not check category labels in the data for a repeated word. | visual-only |
| TXT-04 One font, a clear size hierarchy | pass | One family (Segoe UI and Segoe UI Semibold); no local size below 10 pt for text (theme label class 10 pt). | visual-only |
| TXT-05 Sources, release and footnotes on the page | fail | The release comes from `Latest Release in View`, but no visible text names the source (OSCAR II, the TAC files, HM Treasury deflators or the forecast returns). | visual-only |
| ACC-01 Alt text on every data visual | pass | `pbir bpa run`: no PBIR_NO_ALT_TEXT finding across the report's 283 visuals; no decorative shapes. | visual-only; model/DAX in part |
| ACC-02 Never colour alone | n/a | No status shown by colour on the page. | model/DAX |
| ACC-03 Tab order follows the reading order | not verified | Every visual's `position.tabOrder` is 0 (text boxes have none), so no order has been set; I did not run the keyboard test in Desktop. | visual-only |
| ACC-04 No figure only on hover | pass | No report-page tooltip; default tooltips repeat the visual's own values. | visual-only |
| ACC-05 Focus stays visible | pass | `pbir validate --qa` and `pbir bpa run` report no overlap (no PBIR_VISUAL_OVERLAP finding). | visual-only |
| ACC-06 Every chart's figures are also available as a table | not verified | Native charts offer show-as-table; I did not test it in Desktop in this run. | visual-only |
| INT-01 The default state answers the question | fail | The figures are fixed by visual and page filters (no slicers), so the page opens on its period; but there is no key message to read (MSG-02). | visual-only |
| INT-02 Interactions set on purpose | fail | `page.json` holds no `visualInteractions`: every source-target pair is left at the default cross-filter. | visual-only |
| INT-03 Few slicers, in the header, reflected in the title | n/a | No slicer anywhere in the report; periods are fixed by filters (stated under LAY-05). | model/DAX |
| INT-04 Tooltips and drill-through add, never replace | fail | Back button present (`btn_back`, 120x36), but the subtitle is static ("GBP millions, always 2025-26, not the Variance year; DEL; ...") and does not name the group received. | visual-only |
| GOV-01 Status colour and wording come from measures | pass | No conditional-format rule on the page; no text box contains a status word (scan for favourable, adverse, on plan, over/underspend, good, strong, poor, concerning). | model/DAX |
| GOV-02 Headline figures match the tested baseline | not verified | I changed nothing in this run and did not run the DAX tests (test 794 (all-groups figures)). | visual-only |
| GOV-03 Pass the stress test and the filter check | not verified | I did not run the stress test in this audit, and state S3 cannot be produced until the tolerance band of VAR-06 exists. | visual-only |
| GOV-04 Validators pass and the audit is recorded | pass | `pbir validate --qa`: valid, 0 errors (204 advisory warnings); `pbir bpa run`: passed, 0 errors (193 warnings, 125 information); the theme is versioned in the report; this file is the audit, dated after the commit audited. | visual-only |
| GOV-05 An owner and a review date | fail | `standards/stakeholders.md` does not exist. No owner or review date is recorded. | visual-only |

## Summary

| Section | Pass | Fail | n/a | Not verified |
|---|---|---|---|---|
| Message and hierarchy | 1 | 4 | 0 | 0 |
| Layout and navigation | 1 | 3 | 1 | 0 |
| KPI cards | 2 | 2 | 0 | 0 |
| Charts | 5 | 2 | 3 | 2 |
| Variance and notation | 0 | 7 | 0 | 0 |
| Colour | 2 | 1 | 1 | 0 |
| Text and numbers | 2 | 3 | 0 | 0 |
| Accessibility | 3 | 0 | 1 | 2 |
| Interactivity | 0 | 3 | 1 | 0 |
| Governance and maintenance | 2 | 1 | 0 | 2 |
| **Total** | **18** | **26** | **7** | **6** |

**Not verified, and why**

- CHT-09: Needs the plotted values; I did not query them in this run.
- CHT-11: `grp_table` by period; alignment at defaults, not checked rendered. No vertical grid lines set on any table.
- ACC-03: Every visual's `position.tabOrder` is 0 (text boxes have none), so no order has been set; I did not run the keyboard test in Desktop.
- ACC-06: Native charts offer show-as-table; I did not test it in Desktop in this run.
- GOV-02: I changed nothing in this run and did not run the DAX tests (test 794 (all-groups figures)).
- GOV-03: I did not run the stress test in this audit, and state S3 cannot be produced until the tolerance band of VAR-06 exists.
