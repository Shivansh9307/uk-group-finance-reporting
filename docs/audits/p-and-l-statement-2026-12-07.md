# Design-rule audit: P&L statement

Out of date: predates the 12-08 to 12-10 redesign and rule changes; superseded by the page-tier audit.

- **Page**: P&L statement (`473dee9efa1a6ccd`, report page, 1280x720)
- **Report**: `model/UKGroupFinance.Report`
- **Date**: 2026-12-07
- **Commit audited**: `59e789d` (the report and model files had no uncommitted changes)
- **Rules**: `standards/design-rules.md`, 57 rules
- **Stakeholder file review date**: none, because `standards/stakeholders.md` does not exist yet

How I checked: each rule's check line, against the page's PBIR files (read only), the theme `ukfr-finance.json`, the TMDL under `model/UKGroupFinance.SemanticModel/definition/`, and the output of `pbir validate model/UKGroupFinance.Report --qa` and `pbir bpa run model/UKGroupFinance.Report` run on 2026-12-07. I did not open Desktop, take screenshots or run DAX in this audit, so anything that needs the rendered page or the data is marked **not verified**. Every result here is **tested** in the sense that it comes from those files and commands; no fix has been built yet.

| Rule | Result | Evidence | Fix type |
|---|---|---|---|
| MSG-01 Know the reader and the decision before designing | fail | `standards/stakeholders.md` does not exist. No reader, decision or tolerance is written down for any page. | visual-only |
| MSG-02 Lead with one key message sentence, built from the data | fail | No measure in the model writes a key message (no message, headline or status text measure in `definition/tables/*.tmdl`). The only sentence is the static text box at the foot ("No plan columns here..."), a note on method, not a finding. | model/DAX |
| MSG-03 Title describes; the message judges | pass | Title block "UK Group Finance: P&L statement" / "GBP millions, nominal; 2025-26 against 2024-25; the plan comparison is on the Variance page": unit, nominal, outturn against prior year (2025-26 against 2024-25); no evaluative word. | visual-only; model/DAX in part |
| MSG-04 General to specific, on one screen | pass | Lowest visual edge 696 of page height 720 (no scrolling); zone order: header, statement matrices (y 136), note (y 588). | visual-only |
| MSG-05 Highlight the item the message names | fail | No flag measure in the model, and no conditional-format rule on the page points at one named item. No measure in the model writes a key message (no message, headline or status text measure in `definition/tables/*.tmdl`). | model/DAX |
| LAY-01 Lay the page on a module grid | fail | 17 of 17 visuals have x, y, width or height off the 8 px grid (heights 38, 52, 76, 108, 444; the page buttons sit at y 93). Rows do share top edge and height, and `pbir validate --qa` reports no overlap. | visual-only |
| LAY-02 Group by space, not by decoration | fail | Theme `ukfr-finance.json`: `visualStyles.*.*.border.show = true` (#D1D5DB, 1 px) and `background.show = true` apply to every chart, card and table (only text boxes, buttons, shapes and the page navigator turn them off); `visualStyles.page.*.background` is #F3F4F6, so the canvas is not white. No image visual or animation on the page. | visual-only |
| LAY-03 The same header on every page | pass | Title text box at (24,0) 780x52, basis text box at (24,52) 1020x38 and card `latest_release` at (1064,8) 192x76, bound to the measure `Latest Release in View`, on every full page; no slicers. | visual-only |
| LAY-04 Navigation in a fixed place, usable by everyone | pass | 11 action buttons, 108x32 px, x 24 to 1144 in steps of 112, y 93, same labels in the same order on every main page; the current page's button is bold (`text.bold = true`) as well as filled #E5E7EB, the others not bold on #FFFFFF. | visual-only |
| LAY-05 Hide the filter pane and state the fixed basis | fail | `definition/report.json` has no `objects.outspacePane` setting, so the filter pane shows to readers. The report filter on `Fact Plan[Plan Measure]` (RDEL_EX_DEPN, CDEL) is stated as "DEL" only on pages that show a plan. | visual-only |
| KPI-01 At most six cards, in the top row only | n/a | No cards on the page apart from the header's release card. | visual-only |
| KPI-02 Every card carries its comparison | n/a | No headline cards. | model/DAX |
| KPI-03 Card text names what and when | n/a | No cards apart from the header's release card. | visual-only; model/DAX in part |
| KPI-04 A bullet graph, not a gauge | pass | No gauge, KPI visual or icon set: visual types on the page are among cardVisual, tableEx, pivotTable, bar, column, line, waterfall, textbox and actionButton. | visual-only |
| CHT-01 Choose the chart by the question | n/a | No chart on the page. | visual-only |
| CHT-02 No pies, gauges or decorative chart types | pass | No visual of a listed type (checked from every `visualType`). | visual-only |
| CHT-03 Bridge plan to actual with a zero-based waterfall | n/a | No bridge on the page. | model/DAX |
| CHT-04 Label the data, drop the axis, integrate the legend | n/a | No chart on the page. | visual-only; model/DAX in part |
| CHT-05 Zero-based linear axes, one axis per chart | n/a | No chart on the page. | visual-only |
| CHT-06 Same unit, same scale | n/a | No chart on the page. | visual-only; model/DAX in part |
| CHT-07 Categories that add up: sorted, Top N then Other | n/a | No category breakdown that should add to a total (time axes, controls or tables of lines). | model/DAX |
| CHT-08 At most four lines on one chart | n/a | No line chart on the page. | visual-only |
| CHT-09 Cap and mark outliers | n/a | No chart on the page. | model/DAX |
| CHT-10 Real terms beside nominal on long series | n/a | No money series of five or more years (percentages, releases, months or no chart). | model/DAX |
| CHT-11 Tables that read like statements | not verified | Statement order by `Statement Line[Sort Order]` and total lines below their parts (`rowSubtotals = false`, totals are statement lines); alignment and grid lines are left at defaults, and I did not check the rendered alignment. No vertical grid lines set on any table. | visual-only; model/DAX in part |
| CHT-12 Conditional formatting sparingly | pass | No table or matrix on the page carries a conditional-format rule. | visual-only |
| VAR-01 Scenario notation, within contrast limits | n/a | No chart on the page encodes scenarios (cards and tables carry no scenario fill). | visual-only; model/DAX in part |
| VAR-02 Scenario codes, in a fixed order | fail | The matrices show "Outturn" before "Prior year"; labels use full words, consistently. | model/DAX |
| VAR-03 Variance names and signs | n/a | No variance shown on the page. | model/DAX |
| VAR-04 Favourable or adverse by business impact | n/a | The page's differences are revisions, control gaps or residuals, which have no favourable direction. | model/DAX |
| VAR-05 Relative variances as pins, with a guard | n/a | No relative variance against a plan on the page. | model/DAX |
| VAR-06 A tolerance band: favourable, on plan, adverse | n/a | No plan variance on the page. | model/DAX |
| VAR-07 Period notation in words | fail | No text states that the financial year starts in April; the year is in the subtitle only; matrix titles name no period. No period-label measure in the model. | model/DAX |
| COL-01 Grey for data; colour only for meaning | pass | Only greys and near-black text: button fills #E5E7EB/#FFFFFF, borders #D1D5DB, text #1F2937. | visual-only |
| COL-02 A sentiment palette that works without hue | n/a | No sentiment colour on the page. | visual-only |
| COL-03 Contrast for text and graphics | pass | Computed with the WCAG formula from the theme: text #1F2937 14.68:1 on white and 13.34:1 on the #F3F4F6 canvas, labels #374151 10.31:1, button text on #E5E7EB 11.86:1, lowest data colour #CC79A7 3.06:1, `bad` #D55E00 3.87:1. I did not check rendered colours in a screenshot. | visual-only |
| COL-04 One theme, one colour per meaning | fail | `pbir bpa run`: 11 PBIR_HARDCODED_COLOR findings on this page (the 11 page buttons, each with typed fill, outline and text colours). | visual-only |
| TXT-01 Short numbers that survive filtering | fail | The £m format has one decimal (`£#,##0.0"m"`), so statement lines in the tens of thousands of millions show six significant digits. The unit is stated once in the subtitle or titles. | visual-only; model/DAX in part |
| TXT-02 One glossary, one format each | fail | Abbreviations on the page (DEL, AME) are not defined on the page, and the repository has no glossary (no file in `docs/` or the README mentions one). Amount formats are one family through `Format.ForUnit`. | model/DAX |
| TXT-03 No redundant words | pass | No projection or display name contains "Sum of", "Count of" or "Average of" (all fields are measures or renamed). I did not check category labels in the data for a repeated word. | visual-only |
| TXT-04 One font, a clear size hierarchy | fail | One family (Segoe UI and its Semibold weight), but matrix values at 8 pt is below the 10 pt text minimum. | visual-only |
| TXT-05 Sources, release and footnotes on the page | fail | The release comes from `Latest Release in View`, but no visible text names the source (OSCAR II, the TAC files, HM Treasury deflators or the forecast returns). | visual-only |
| ACC-01 Alt text on every data visual | pass | `pbir bpa run`: no PBIR_NO_ALT_TEXT finding across the report's 283 visuals; no decorative shapes. | visual-only; model/DAX in part |
| ACC-02 Never colour alone | n/a | No status shown by colour on the page. | model/DAX |
| ACC-03 Tab order follows the reading order | not verified | Every visual's `position.tabOrder` is 0 (text boxes have none), so no order has been set; I did not run the keyboard test in Desktop. | visual-only |
| ACC-04 No figure only on hover | pass | No report-page tooltip; default tooltips repeat the visual's own values. | visual-only |
| ACC-05 Focus stays visible | pass | `pbir validate --qa` and `pbir bpa run` report no overlap (no PBIR_VISUAL_OVERLAP finding). | visual-only |
| ACC-06 Every chart's figures are also available as a table | n/a | No chart on the page. | visual-only |
| INT-01 The default state answers the question | fail | The figures are fixed by visual and page filters (no slicers), so the page opens on its period; but there is no key message to read (MSG-02). | visual-only |
| INT-02 Interactions set on purpose | fail | `page.json` holds no `visualInteractions`: every source-target pair is left at the default cross-filter. | visual-only |
| INT-03 Few slicers, in the header, reflected in the title | n/a | No slicer anywhere in the report; periods are fixed by filters (stated under LAY-05). | model/DAX |
| INT-04 Tooltips and drill-through add, never replace | n/a | No drill-through or report-page tooltip from this page. | visual-only |
| GOV-01 Status colour and wording come from measures | pass | No conditional-format rule on the page; no text box contains a status word (scan for favourable, adverse, on plan, over/underspend, good, strong, poor, concerning). | model/DAX |
| GOV-02 Headline figures match the tested baseline | not verified | I changed nothing in this run and did not run the DAX tests. | visual-only |
| GOV-03 Pass the stress test and the filter check | n/a | No plan variance on the page, so the states S1 to S3 do not arise. | visual-only |
| GOV-04 Validators pass and the audit is recorded | pass | `pbir validate --qa`: valid, 0 errors (204 advisory warnings); `pbir bpa run`: passed, 0 errors (193 warnings, 125 information); the theme is versioned in the report; this file is the audit, dated after the commit audited. | visual-only |
| GOV-05 An owner and a review date | fail | `standards/stakeholders.md` does not exist. No owner or review date is recorded. | visual-only |

## Summary

| Section | Pass | Fail | n/a | Not verified |
|---|---|---|---|---|
| Message and hierarchy | 2 | 3 | 0 | 0 |
| Layout and navigation | 2 | 3 | 0 | 0 |
| KPI cards | 1 | 0 | 3 | 0 |
| Charts | 2 | 0 | 9 | 1 |
| Variance and notation | 0 | 2 | 5 | 0 |
| Colour | 2 | 1 | 1 | 0 |
| Text and numbers | 1 | 4 | 0 | 0 |
| Accessibility | 3 | 0 | 2 | 1 |
| Interactivity | 0 | 2 | 2 | 0 |
| Governance and maintenance | 2 | 1 | 1 | 1 |
| **Total** | **15** | **16** | **23** | **3** |

**Not verified, and why**

- CHT-11: Statement order by `Statement Line[Sort Order]` and total lines below their parts (`rowSubtotals = false`, totals are statement lines); alignment and grid lines are left at defaults, and I did not check the rendered alignment. No vertical grid lines set on any table.
- ACC-03: Every visual's `position.tabOrder` is 0 (text boxes have none), so no order has been set; I did not run the keyboard test in Desktop.
- GOV-02: I changed nothing in this run and did not run the DAX tests.
