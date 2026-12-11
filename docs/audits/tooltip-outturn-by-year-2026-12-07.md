# Design-rule audit: Tooltip outturn by year

Out of date: predates the 12-08 to 12-10 redesign and rule changes; superseded by the page-tier audit.

- **Page**: Tooltip outturn by year (`50fff64221e3d9c4`, Tooltip, 400x300)
- **Report**: `model/UKGroupFinance.Report`
- **Date**: 2026-12-07
- **Commit audited**: `59e789d` (the report and model files had no uncommitted changes)
- **Rules**: `standards/design-rules.md`, 57 rules
- **Stakeholder file review date**: none, because `standards/stakeholders.md` does not exist yet

How I checked: each rule's check line, against the page's PBIR files (read only), the theme `ukfr-finance.json`, the TMDL under `model/UKGroupFinance.SemanticModel/definition/`, and the output of `pbir validate model/UKGroupFinance.Report --qa` and `pbir bpa run model/UKGroupFinance.Report` run on 2026-12-07. I did not open Desktop, take screenshots or run DAX in this audit, so anything that needs the rendered page or the data is marked **not verified**. Every result here is **tested** in the sense that it comes from those files and commands; no fix has been built yet.

| Rule | Result | Evidence | Fix type |
|---|---|---|---|
| MSG-01 Know the reader and the decision before designing | fail | `standards/stakeholders.md` does not exist. No reader, decision or tolerance is written down for any page. | visual-only |
| MSG-02 Lead with one key message sentence, built from the data | n/a | Report-page tooltip: it repeats the hovered point and carries no page message. | model/DAX |
| MSG-03 Title describes; the message judges | n/a | Tooltip page: no page title by design; it opens over a visual whose title applies. | visual-only; model/DAX in part |
| MSG-04 General to specific, on one screen | pass | Lowest visual edge 248 of page height 300 (no scrolling); zone order: 400x300 tooltip, all visuals inside it. | visual-only |
| MSG-05 Highlight the item the message names | n/a | Tooltip page: no message, so no item to highlight. | model/DAX |
| LAY-01 Lay the page on a module grid | fail | 4 of 4 visuals have x, y, width or height off the 8 px grid (heights 60, 100; the page buttons sit at y 93). Rows do share top edge and height, and `pbir validate --qa` reports no overlap. | visual-only |
| LAY-02 Group by space, not by decoration | fail | Theme `ukfr-finance.json`: `visualStyles.*.*.border.show = true` (#D1D5DB, 1 px) and `background.show = true` apply to every chart, card and table (only text boxes, buttons, shapes and the page navigator turn them off); `visualStyles.page.*.background` is #F3F4F6, so the canvas is not white. No image visual or animation on the page. | visual-only |
| LAY-03 The same header on every page | n/a | Tooltip page: no header by design. | visual-only |
| LAY-04 Navigation in a fixed place, usable by everyone | n/a | Tooltip page: no navigation. | visual-only |
| LAY-05 Hide the filter pane and state the fixed basis | n/a | Tooltip page: no filter pane in a tooltip. | visual-only |
| KPI-01 At most six cards, in the top row only | n/a | Tooltip page: its cards are the tooltip's content, not a headline row. | visual-only |
| KPI-02 Every card carries its comparison | n/a | Tooltip extends the line chart; it repeats the point's two values. | model/DAX |
| KPI-03 Card text names what and when | pass | The `year` card at the top shows the hovered financial year. Titles sit above the value (new card default). | visual-only; model/DAX in part |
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
| CHT-11 Tables that read like statements | n/a | No table on the page. | visual-only; model/DAX in part |
| CHT-12 Conditional formatting sparingly | n/a | No table on the page. | visual-only |
| VAR-01 Scenario notation, within contrast limits | n/a | No chart on the page encodes scenarios (cards and tables carry no scenario fill). | visual-only; model/DAX in part |
| VAR-02 Scenario codes, in a fixed order | n/a | No scenario comparison on the page. | model/DAX |
| VAR-03 Variance names and signs | n/a | No variance shown on the page. | model/DAX |
| VAR-04 Favourable or adverse by business impact | n/a | The page's differences are revisions, control gaps or residuals, which have no favourable direction. | model/DAX |
| VAR-05 Relative variances as pins, with a guard | n/a | No relative variance against a plan on the page. | model/DAX |
| VAR-06 A tolerance band: favourable, on plan, adverse | n/a | No plan variance on the page. | model/DAX |
| VAR-07 Period notation in words | n/a | Tooltip page: it takes the hovered point's period from the visual it opens over. | model/DAX |
| COL-01 Grey for data; colour only for meaning | pass | Only greys and near-black text: button fills #E5E7EB/#FFFFFF, borders #D1D5DB, text #1F2937. | visual-only |
| COL-02 A sentiment palette that works without hue | n/a | No sentiment colour on the page. | visual-only |
| COL-03 Contrast for text and graphics | pass | Computed with the WCAG formula from the theme: text #1F2937 14.68:1 on white and 13.34:1 on the #F3F4F6 canvas, labels #374151 10.31:1, button text on #E5E7EB 11.86:1, lowest data colour #CC79A7 3.06:1, `bad` #D55E00 3.87:1. I did not check rendered colours in a screenshot. | visual-only |
| COL-04 One theme, one colour per meaning | pass | `pbir bpa run`: no PBIR_HARDCODED_COLOR finding on this page; colours come from the theme. | visual-only |
| TXT-01 Short numbers that survive filtering | fail | £bn with two decimals: the 2021-22 point reads 1236.29bn (`docs/pages.md`). The unit is stated once in the subtitle or titles. | visual-only; model/DAX in part |
| TXT-02 One glossary, one format each | pass | No undefined abbreviation on the page; amounts share one format family through `Format.ForUnit`. | model/DAX |
| TXT-03 No redundant words | pass | No projection or display name contains "Sum of", "Count of" or "Average of" (all fields are measures or renamed). I did not check category labels in the data for a repeated word. | visual-only |
| TXT-04 One font, a clear size hierarchy | pass | One family (Segoe UI and Segoe UI Semibold); no local size below 10 pt for text (theme label class 10 pt). | visual-only |
| TXT-05 Sources, release and footnotes on the page | n/a | Tooltip page: source and release are on the page it opens over. | visual-only |
| ACC-01 Alt text on every data visual | pass | `pbir bpa run`: no PBIR_NO_ALT_TEXT finding across the report's 283 visuals; no decorative shapes. | visual-only; model/DAX in part |
| ACC-02 Never colour alone | n/a | No status shown by colour on the page. | model/DAX |
| ACC-03 Tab order follows the reading order | not verified | Every visual's `position.tabOrder` is 0 (text boxes have none), so no order has been set; I did not run the keyboard test in Desktop. | visual-only |
| ACC-04 No figure only on hover | n/a | This is a tooltip page; it is checked on the page it opens over. | visual-only |
| ACC-05 Focus stays visible | pass | `pbir validate --qa` and `pbir bpa run` report no overlap (no PBIR_VISUAL_OVERLAP finding). | visual-only |
| ACC-06 Every chart's figures are also available as a table | n/a | No chart on the page. | visual-only |
| INT-01 The default state answers the question | n/a | Tooltip page: opens only on hover. | visual-only |
| INT-02 Interactions set on purpose | n/a | Tooltip page: not interactive. | visual-only |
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
| Message and hierarchy | 1 | 1 | 3 | 0 |
| Layout and navigation | 0 | 2 | 3 | 0 |
| KPI cards | 2 | 0 | 2 | 0 |
| Charts | 1 | 0 | 11 | 0 |
| Variance and notation | 0 | 0 | 7 | 0 |
| Colour | 3 | 0 | 1 | 0 |
| Text and numbers | 3 | 1 | 1 | 0 |
| Accessibility | 2 | 0 | 3 | 1 |
| Interactivity | 0 | 0 | 4 | 0 |
| Governance and maintenance | 2 | 1 | 1 | 1 |
| **Total** | **14** | **5** | **36** | **2** |

**Not verified, and why**

- ACC-03: Every visual's `position.tabOrder` is 0 (text boxes have none), so no order has been set; I did not run the keyboard test in Desktop.
- GOV-02: I changed nothing in this run and did not run the DAX tests.
