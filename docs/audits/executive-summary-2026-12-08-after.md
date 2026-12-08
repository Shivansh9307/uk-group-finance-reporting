# Design-rule audit after the redesign: Executive summary

- **Page**: Executive summary (`5393f0f5d397e4d8`, report page, 1280x720)
- **Report**: `model/UKGroupFinance.Report`
- **Date**: 2026-12-08
- **Commit audited**: `6e64328` on `feature/exec-summary-redesign` (the report and model files had no uncommitted changes)
- **Rules**: `standards/design-rules.md`, 57 rules
- **Before**: [executive-summary-2026-12-07.md](executive-summary-2026-12-07.md), commit `59e789d`
- **Stakeholder file review date**: 2027-06-01 (`standards/stakeholders.md`, assumed personas; the file is local and not committed)
- **Previews**: [before](../../screenshots/executive-summary-2026-12-08-before.png), [after](../../screenshots/executive-summary-2026-12-08-after.png)

How I checked: the same way as the first audit (each rule's check line against the page's PBIR files read only, the theme, the
TMDL, `pbir validate --qa` and `pbir bpa run`), and in addition the rendered page in Power BI Desktop (captures through
`pbir desktop screenshot`) and the headline DAX tests 788 to 791 before and after every report commit. The redesign changed the
report only: no measure, format string, calculation item or table was added or changed.

| Rule | Result | Evidence | Fix type |
|---|---|---|---|
| MSG-01 Know the reader and the decision before designing | fail | `standards/stakeholders.md` now names the readers, the three decisions and the tolerance, but the page has no key message that answers the decision (MSG-02). | visual-only |
| MSG-02 Lead with one key message sentence, built from the data | fail | The message slot (`msg`, 24,136 1232x40) holds a fixed note, "Plan and variance are DEL only; AME is reconciled on the Variance page". The headline measure (B7) is approved and not built yet. | model/DAX |
| MSG-03 Title describes; the message judges | fail | Page title and subtitle name the unit, the price basis, the structure and the plan basis (DEL) but no period; the panel titles carry the periods. Needs the period label measure (B4) in the subtitle. No evaluative word anywhere. | visual-only; model/DAX in part |
| MSG-04 General to specific, on one screen | pass | Lowest edge 712 of 720 (no scrolling). Order: header, message, three panels (y 184), two charts (y 392), footnote (y 688). | visual-only |
| MSG-05 Highlight the item the message names | fail | No message and no flag measure, so nothing is highlighted; the theme keeps #1F5FBF free for it. | model/DAX |
| LAY-01 Lay the page on a module grid | pass | 0 of 30 visuals off the 8 px grid. Rows share top edge and height: callouts 400x128 at y 184, comparison cards 128x64 at y 312, charts 288 high at y 392. Titles on one line in the capture. `pbir validate --qa`: no overlap. | visual-only |
| LAY-02 Group by space, not by decoration | fail | Theme: canvas #FFFFFF, `*.*.border.show` and `background.show` false, `cardVisual.*.border.show` and `outline.show` false; no data visual has a border, shadow or fill. The 11 page buttons keep a 1 px #D1D5DB outline, which the check counts as a border. Removing it is visual-only; I left it as the buttons' affordance and list it for a decision. | visual-only |
| LAY-03 The same header on every page | pass | Title 24,0 776x48, basis line 24,48 1016x40, `latest_release` 1064,8 192x80 (measure `Latest Release in View`) on all 13 pages with a header (`tools/finish_report.sh header_grid`). | visual-only |
| LAY-04 Navigation in a fixed place, usable by everyone | pass | 11 buttons 96x32 at y 96 in three groups (x 24 to 440, 592 to 800, 952 to 1160), identical on all 11 main pages; the current page is bold (`text.bold = true`) as well as filled #E5E7EB. | visual-only |
| LAY-05 Hide the filter pane and state the fixed basis | pass | Page filter `Display Unit` = £bn: "GBP billions" in the subtitle. Report filter `Fact Plan[Plan Measure]` (RDEL_EX_DEPN, CDEL): "plan is DEL" in the subtitle. Visual-level filters are stated in each panel title. | visual-only |
| KPI-01 At most six cards, in the top row only | fail | The row under the message holds three panels, which show 12 values: three callouts and nine comparisons. Nothing else sits in the row. The design (three panels, each a callout with three reference values) is the one I was given; reference labels would hold the same 12 values in three cards. See the note on reference labels below. | visual-only |
| KPI-02 Every card carries its comparison | fail | Panels 1 and 2: actual, reference, variance and variance % all visible. Panel 3 (`Outturn`, all budgets) has no reference: the prior-year outturn (B8) is approved and not built yet. | model/DAX |
| KPI-03 Card text names what and when | fail | The three callout titles name measure, scenario and period, above the value ("Variance to plan, 2025-26 full year (DEL)", "Variance to phased plan, YTD to Jun 2026 (DEL)", "Outturn, all budgets, 2025-26"). The nine comparison cards carry a label above the value but no period: it is in the panel title above them. A label holds about 17 characters at 10 points. | visual-only; model/DAX in part |
| KPI-04 A bullet graph, not a gauge | pass | No gauge, KPI visual or icon set. | visual-only |
| CHT-01 Choose the chart by the question | pass | `chart_year` line over eight financial years; `chart_dept` bars sorted by the measure. | visual-only |
| CHT-02 No pies, gauges or decorative chart types | pass | No listed type on the page. | visual-only |
| CHT-03 Bridge plan to actual with a zero-based waterfall | n/a | No bridge on the page. | model/DAX |
| CHT-04 Label the data, drop the axis, integrate the legend | fail | `chart_dept`: labels on (whole billions), value axis off, no gridlines. `chart_year` keeps a legend box for its two series; labelling the line ends instead cannot be set with `pbir`, and labels on all 16 points would crowd it. | visual-only; model/DAX in part |
| CHT-05 Zero-based linear axes, one axis per chart | pass | `chart_year.valueAxis.start = 0`; `chart_dept` axis hidden on a zero-based bar chart; no secondary axis or log scale. | visual-only |
| CHT-06 Same unit, same scale | fail | Both charts are £bn with different ranges (line values from 750bn to 1,496bn on an axis from zero, bars to 324bn; tests 789 and 790). Parked: not in the approved list. | visual-only; model/DAX in part |
| CHT-07 Categories that add up: sorted, Top N then Other | fail | Top 10 departments with no "Other" row. Parked: needs a new table, not approved. | model/DAX |
| CHT-08 At most four lines on one chart | pass | Two series. | visual-only |
| CHT-09 Cap and mark outliers | pass | Test 790: the largest bar (Work and Pensions, 324.07bn) is 1.4 times the next (229.22bn); on the line chart the largest value (1,495.5bn, real terms 2021-22, test 789) is 1.08 times the next largest (1,384.5bn). | model/DAX |
| CHT-10 Real terms beside nominal on long series | pass | `chart_year` plots `Outturn` and `Outturn (real terms)`; the title names the price base. | model/DAX |
| CHT-11 Tables that read like statements | n/a | No table on the page now (the plan badges were replaced by subtitles). | visual-only; model/DAX in part |
| CHT-12 Conditional formatting sparingly | pass | No conditional-format rule on the page. | visual-only |
| VAR-01 Scenario notation, within contrast limits | n/a | No chart encodes scenarios. | visual-only; model/DAX in part |
| VAR-02 Scenario codes, in a fixed order | fail | Labels use full words consistently ("Plan-basis DEL", "Plan (DEL)", "Phased plan"), but the comparison cards show the actual before the plan, against the rule's order. Reordering is visual-only; I kept the order I was given (variance %, actual, plan) and list it for a decision. | model/DAX |
| VAR-03 Variance names and signs | fail | No "+" on positive variances (panel 2 reads 3.2bn and 2.0%). Parked: a change to `Format.ForUnit`, not approved. | model/DAX |
| VAR-04 Favourable or adverse by business impact | fail | No status word on the variance callouts; the status measures (B2) are approved and not built yet. | model/DAX |
| VAR-05 Relative variances as pins, with a guard | fail | Unchanged: no opposite-sign guard. Parked. | model/DAX |
| VAR-06 A tolerance band: favourable, on plan, adverse | fail | The band is now written down (±0.5%, `standards/stakeholders.md`), but the tolerance and status measures (B1, B2) are not built yet. | model/DAX |
| VAR-07 Period notation in words | fail | The callout titles say "2025-26 full year" and "YTD to Jun 2026"; the footnote says financial years run April to March; the chart titles name their years. The nine comparison cards carry no period of their own (see KPI-03). | model/DAX |
| COL-01 Grey for data; colour only for meaning | pass | Theme data colours lead with #404040 and #8C8C8C; both charts draw in grey; no other colour on the page. | visual-only |
| COL-02 A sentiment palette that works without hue | n/a | No sentiment colour on the page yet. | visual-only |
| COL-03 Contrast for text and graphics | pass | `tools/check_contrast.py`: 27 pairs, 0 fail; #404040 10.37:1 and #8C8C8C 3.36:1 on white (`evidence/report/contrast.csv`). | visual-only |
| COL-04 One theme, one colour per meaning | fail | `pbir bpa run`: 11 PBIR_HARDCODED_COLOR findings on this page, all from the page buttons (fill and outline typed per button). | visual-only |
| TXT-01 Short numbers that survive filtering | fail | Chart labels in whole billions (at most three digits); comparison cards at one decimal (at most four digits). One figure exceeds four digits: the panel 3 callout, £1,293.6bn. The unit is stated in the subtitle and in every value. See the note on precision below. | visual-only; model/DAX in part |
| TXT-02 One glossary, one format each | pass | DEL and AME are defined in the footnote; amounts use one format family (`Format.ForUnit` through `Display Unit`). | model/DAX |
| TXT-03 No redundant words | pass | No "Sum of" or similar; labels are renamed per card. | visual-only |
| TXT-04 One font, a clear size hierarchy | pass | Segoe UI only. Smallest text on the page is 10 points (buttons, card labels, subtitles, footnote); the 8 point badge is gone. | visual-only |
| TXT-05 Sources, release and footnotes on the page | pass | Footnote at 10 points names the sources (HM Treasury OSCAR II, GDP deflators); the release comes from `Latest Release in View`. | visual-only |
| ACC-01 Alt text on every data visual | pass | `pbir bpa run`: no PBIR_NO_ALT_TEXT finding; every panel, comparison card, chart and the footnote carries alt text that names what it shows. | visual-only; model/DAX in part |
| ACC-02 Never colour alone | n/a | No status shown by colour yet. | model/DAX |
| ACC-03 Tab order follows the reading order | not verified | 27 visuals have `tabOrder` 0 and 3 have none: no order is set. Setting it is a manual step in Desktop (Selection pane), batched with the next model session. | visual-only |
| ACC-04 No figure only on hover | pass | The year-to-date real-terms figure that was a card is removed from the page (open item: no free place on the Forecast page). The line chart's tooltip page shows the same two values the line plots. | visual-only |
| ACC-05 Focus stays visible | pass | No overlap reported by `pbir validate --qa` or `pbir bpa run`. | visual-only |
| ACC-06 Every chart's figures are also available as a table | not verified | Not tested in Desktop in this run. | visual-only |
| INT-01 The default state answers the question | fail | The page opens on fixed periods, but there is no key message yet (MSG-02). | visual-only |
| INT-02 Interactions set on purpose | pass | `page.json` holds 28 explicit pairs: each chart to the 12 panel cards, the release card and the other chart, all NoFilter. A click on either chart leaves every number in the header and the panels unchanged. The text boxes, buttons and footnote take no data filter. | visual-only |
| INT-03 Few slicers, in the header, reflected in the title | n/a | No slicer in the report. | model/DAX |
| INT-04 Tooltips and drill-through add, never replace | fail | Unchanged: right-click drill-through to Department detail, whose subtitle does not name the received filter (a change to that page, not this one). | visual-only |
| GOV-01 Status colour and wording come from measures | pass | No status word, threshold or status colour on the page (the scan of titles, subtitles and text found none). | model/DAX |
| GOV-02 Headline figures match the tested baseline | pass | Tests 788 to 791 run with `tools/run_dax.ps1 -Filter "*_exec_*"` before the first edit and after each of the five report commits: all four CSVs byte-identical every time. Each figure on the canvas ties to them (for example -8.5bn to -8,496,888.2 thousand, 671.2bn to 671,195,851.3 thousand). | visual-only |
| GOV-03 Pass the stress test and the filter check | not verified | The stress test needs the status measures (B1, B2); not run. | visual-only |
| GOV-04 Validators pass and the audit is recorded | pass | `pbir validate --qa`: valid, 0 errors (201 warnings); `pbir bpa run`: passed, 0 errors (190 warnings, 125 information); this file is the audit. | visual-only |
| GOV-05 An owner and a review date | pass | `standards/stakeholders.md` names the owner and the review date 2027-06-01. The file is local; whether to commit it is open. | visual-only |

## Summary

| Section | Before: pass / fail / n/a / not verified | After: pass / fail / n/a / not verified |
|---|---|---|
| Message and hierarchy | 1 / 4 / 0 / 0 | 1 / 4 / 0 / 0 |
| Layout and navigation | 2 / 3 / 0 / 0 | 4 / 1 / 0 / 0 |
| KPI cards | 1 / 3 / 0 / 0 | 1 / 3 / 0 / 0 |
| Charts | 5 / 4 / 2 / 1 | 7 / 3 / 2 / 0 |
| Variance and notation | 0 / 6 / 1 / 0 | 0 / 6 / 1 / 0 |
| Colour | 1 / 2 / 1 / 0 | 2 / 1 / 1 / 0 |
| Text and numbers | 1 / 4 / 0 / 0 | 4 / 1 / 0 / 0 |
| Accessibility | 3 / 0 / 1 / 2 | 3 / 0 / 1 / 2 |
| Interactivity | 0 / 3 / 1 / 0 | 1 / 2 / 1 / 0 |
| Governance and maintenance | 2 / 1 / 0 / 2 | 4 / 0 / 0 / 1 |
| **Total** | **16 / 30 / 6 / 5** | **27 / 21 / 6 / 3** |

**Still failing, and what each waits for**

- Approved model items, not built yet: MSG-02 and INT-01 (headline, B7), MSG-03 (period label, B4), MSG-05 (flag), KPI-02 (prior
  year, B8), VAR-04 and VAR-06 (tolerance and status, B1 to B3), and MSG-01, which passes once the headline answers the decision.
- Parked, not approved: CHT-06, CHT-07, VAR-03, VAR-05.
- My choices, listed for a decision: LAY-02 (button outline), VAR-02 (order of the comparison cards), TXT-01 (£1,293.6bn at one
  decimal), KPI-01 (12 values in three panels, the design I was given).
- `pbir` limits: CHT-04 (no line-end labels), COL-04 (button colours cannot be theme references), KPI-03 and VAR-07 (short labels
  on the comparison cards, which carry no period).
- Another page: INT-04 (Department detail).

**Not verified, and why**

- ACC-03: tab order is a manual Desktop step, not taken yet.
- ACC-06: show-as-table not tested in Desktop.
- GOV-03: the stress test needs the status measures.

## Notes for next time

- **Precision override (TXT-01): worked.** `value.labelPrecision = 1` on a new card is applied by Desktop over the dynamic format
  string of the `Display Unit` item (-£8.5bn, not -£8.50bn), and `labels.labelPrecision = 0` on a bar chart gives whole billions.
  So the proposed `£bn (headline)` calculation item (B-N2) is not needed; `Format.ForUnit` is unchanged and the detail pages keep two
  decimals. Tested on the canvas, 2026-12-08.
- **Reference labels.** `pbir visuals card-reference` writes one reference label per new card; a second written with
  `pbir set ...referenceLabel.id(...)` is stored but not drawn. A card with several fields shares one set of filters, and a filter
  Comparison = Variance % turns the `Display Unit` scaling off for every measure in the visual (the cards showed 637487282 instead of
  637.5bn). The new card's Rows role on Control Budget drew one empty header. One card per value gives each its own filter from
  existing measures, so the Variance % (full year) measure (B11) and the three control-budget measures (B-N1) are not needed for this
  page.
- **Plan source under a month filter.** `Plan Source and Grain` describes the plan of the selection; under the year-to-date filters
  of panel 2 it says the plan is blank at that grain. Panel 2's subtitle is therefore a fixed text.
- **`pbir` pitfalls met here.** `rm "<page>/*.Visual"` matches nothing on a page name with spaces (remove by name);
  `pages interactions --disable-from` fails when a text box's internal name differs from its folder (name the pairs); jq on Windows
  ends lines with CR (strip it before using a name in a path); a text box keeps the 14 points `pbir` writes into its text runs, and a
  shape's own text was not drawn, so the footnote is a shape's title.
