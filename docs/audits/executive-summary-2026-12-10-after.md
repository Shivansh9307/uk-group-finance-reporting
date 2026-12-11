# Design-rule audit after the review fixes: Executive summary

- **Page**: Executive summary (`5393f0f5d397e4d8`, report page, 1280x720)
- **Report**: `model/UKGroupFinance.Report`
- **Date**: 2026-12-10
- **Commit audited**: the chart commit of [PR #45](https://github.com/Shivansh9307/uk-group-finance-reporting/pull/45), before its audit commit (the report and model files had no uncommitted changes)
- **Rules**: `standards/design-rules.md`, 57 rules, as amended on 2026-12-10 (LAY-02, KPI-01, KPI-03 and TXT-01; conflict log
  C15 to C17)
- **Earlier audits**: [executive-summary-2026-12-07.md](executive-summary-2026-12-07.md) (before the redesign, commit `59e789d`) and
  the after-redesign audit of 2026-12-08 (in [PR #45](https://github.com/Shivansh9307/uk-group-finance-reporting/pull/45)), which this file replaces
- **Stakeholder file review date**: 2027-06-01 (`standards/stakeholders.md`, assumed personas)
- **Previews**: [before](../../screenshots/executive-summary-2026-12-08-before.png), [after](../../screenshots/executive-summary-2026-12-10-after.png)

How I checked: each rule's check line against the page's PBIR files (read only), the theme, the TMDL, `pbir validate --qa` and
`pbir bpa run`; the rendered page in Power BI Desktop (captures through `pbir desktop screenshot`, edges measured on the capture);
and the headline DAX tests 788 to 791 before the first edit and after each report commit. The review fixes changed the report only:
no measure, format string, calculation item or table was added or changed.

Results are kept in four separate classes: pass, fail, not verified (the check needs a step I did not take) and n/a (nothing on
the page the rule applies to). Every fail names what it waits for; the model items are listed after the summary.

| Rule | Result | Evidence | Fix type |
|---|---|---|---|
| MSG-01 Know the reader and the decision before designing | fail | `standards/stakeholders.md` names the readers, their decisions and the tolerance, but the page has no key message to answer them. Waits for B7. | model/DAX |
| MSG-02 Lead with one key message sentence, built from the data | fail | The band at y 136 to 176 is kept empty for the sentence; the fixed note that stood there is gone. Blocked by B7. | model/DAX |
| MSG-03 Title describes; the message judges | fail | Title and subtitle name the unit, price basis, structure and plan basis (DEL) but no period; the panel headings carry the periods. No evaluative word. Blocked by B4 (period label in the subtitle). | visual-only; model/DAX in part |
| MSG-04 General to specific, on one screen | pass | Lowest edge 712 of 720, no scrolling. Order: header, the band kept for the message, three panels (y 184), two charts (y 392), footnote. | visual-only |
| MSG-05 Highlight the item the message names | fail | No message and no flag measure, so nothing is highlighted; #1F5FBF stays free in the theme. Blocked by B15 and B7. | model/DAX |
| LAY-01 Lay the page on a module grid | pass | 0 of 32 visuals off the 8 px grid. Rows share top edge and height: headings 400x72 at y 184, callouts 400x56 at y 256, small cards 128x56 at y 320, charts at y 392. `pbir validate --qa`: no overlap. On the capture the heading, callout and small-card text of each panel start within 4 px of each other, and the three callout values start within 2 px in height. | visual-only |
| LAY-02 Group by space, not by decoration | pass | Canvas #FFFFFF; borders, backgrounds and card outlines off in the theme; the panel headings are shapes with fill and outline off. The page buttons are controls and keep a 1 px outline #767676 from the theme's button style: 4.54:1 against the page and 3.22:1 against the current-page fill #D9D9D9 (`tools/check_contrast.py`, `evidence/report/contrast.csv`). No image visual. Later on 2026-12-10: the outline was withdrawn with C15; the buttons are text-only and LAY-02 has no exemption (still pass: no border, fill or outline on any button). | visual-only |
| LAY-03 The same header on every page | pass | Title, basis line and `latest_release` (measure `Latest Release in View`) at the same positions on all 13 pages with a header (`tools/finish_report.sh header_grid`). | visual-only |
| LAY-04 Navigation in a fixed place, usable by everyone | pass | 11 buttons 96x32 at y 96 in three groups, identical on the 11 main pages; the current page is bold as well as filled. Later on 2026-12-10: the current page is marked by a 3 px bar in #404040 under its button (10.37:1 against the page), not by bold or fill; still pass. | visual-only |
| LAY-05 Hide the filter pane and state the fixed basis | pass | Page filter `Display Unit` = GBP billions and the report filter on plan measures (DEL) are both stated in the subtitle; the visual-level periods are in the panel headings. | visual-only |
| KPI-01 No more than six callouts, in the top row only | fail | Three callouts, three supporting values each, nothing else in the row: those clauses pass. The breakdown clause fails: in panel 3 DEL (all budgets), AME and non-budget add up to the callout (671bn + 560bn + 63bn = 1,294bn, test 791). Blocked by B16. | model/DAX |
| KPI-02 Every card carries its comparison | fail | Panels 1 and 2 show actual, plan, variance and variance %. Panel 3 (`Outturn`, all budgets) has no reference. Blocked by B16 (prior year). | model/DAX |
| KPI-03 Card text names what and when | pass | Each panel heading sits above its values and names measure, scenario and period ("Variance to plan, 2025-26 full year (DEL)", "Variance to phased plan, YTD to Jun 2026 (DEL)", "Outturn, all budgets, 2025-26"). Each callout's alt text names the same, with the plan source (for example "Variance to plan, DEL, 2025-26 full year, against the Supplementary Estimate 2025-26 ..."). The small cards take theirs from the heading. | visual-only |
| KPI-04 A bullet graph, not a gauge | pass | No gauge, KPI visual or icon set. | visual-only |
| CHT-01 Choose the chart by the question | pass | `chart_year`: columns over eight financial years in time order; `chart_dept`: bars sorted by the measure. | visual-only |
| CHT-02 No pies, gauges or decorative chart types | pass | None on the page. | visual-only |
| CHT-03 Bridge plan to actual with a zero-based waterfall | n/a | No bridge on the page. | model/DAX |
| CHT-04 Label the data, drop the axis, integrate the legend | pass | Both charts: a data label on every column and bar, value axis, gridlines and axis titles off, no legend box (the column chart has one series, named in the title). | visual-only |
| CHT-05 Zero-based linear axes, one axis per chart | pass | `chart_year.valueAxis.start` = 0 (axis hidden); bars from zero; no secondary or log axis. | visual-only |
| CHT-06 Same unit, same scale | fail | Both charts are in GBP billions with different ranges (columns to 1,496bn, bars to 324bn; tests 789 and 790). Not in the approved list: on one scale the department bars would shrink to under a quarter of their width. Explained, not fixed here. | visual-only |
| CHT-07 Categories that add up: sorted, Top N then Other | fail | Top 10 departments with no "Other". Blocked by B15. | model/DAX |
| CHT-08 At most four lines on one chart | n/a | No line chart on the page. | visual-only |
| CHT-09 Cap and mark outliers | pass | Largest column 1,496bn (2021-22) is 1.08 times the next (1,384bn); largest bar 324.07bn is 1.4 times the next (229.22bn) (tests 789 and 790). | model/DAX |
| CHT-10 Real terms beside nominal on long series | pass | The one series of eight years says real terms and its price base in the title ("in 2025-26 prices"). | model/DAX |
| CHT-11 Tables that read like statements | n/a | No table on the page. | visual-only; model/DAX in part |
| CHT-12 Conditional formatting sparingly | pass | No conditional-format rule on the page. | visual-only |
| VAR-01 Scenario notation, within contrast limits | pass | One scenario is drawn, the actual, as solid #404040 (10.37:1 on white) in both charts. | visual-only; model/DAX in part |
| VAR-02 Scenario codes, in a fixed order | pass | Full words throughout ("Plan (DEL)", "Phased plan", "Outturn (DEL)"; `standards/stakeholders.md` records why), and for one year the plan comes before the outturn: variance %, plan, outturn. | visual-only |
| VAR-03 Variance names and signs | fail | No "+" on a positive variance (panel 2 reads 3.2bn and 2.0%). Blocked by B13. | model/DAX |
| VAR-04 Favourable or adverse by business impact | fail | No status word on the variance callouts. Blocked by B2. | model/DAX |
| VAR-05 Relative variances as pins, with a guard | fail | No opposite-sign guard on the percentage measures. Not in the approved list; explained, not fixed here. | model/DAX |
| VAR-06 A tolerance band: favourable, on plan, adverse | fail | The band is written down (±0.5%, `standards/stakeholders.md`) but not built. Blocked by B1 and B2. | model/DAX |
| VAR-07 Period notation in words | fail | Panel headings and chart titles name their periods; the small cards have no title of their own. Blocked by B4. | model/DAX |
| COL-01 Grey for data; colour only for meaning | pass | Both charts in #404040 from the theme; the only other fill is the current-page button, a theme grey (#404040 mixed 80% to white). Later on 2026-12-10: no button fill; the current-page bar is #404040 from the theme. | visual-only |
| COL-02 A sentiment palette that works without hue | n/a | No sentiment colour on the page yet. | visual-only |
| COL-03 Contrast for text and graphics | pass | `tools/check_contrast.py`: 30 pairs, 0 fail, including the three button pairs. | visual-only |
| COL-04 One theme, one colour per meaning | pass | `pbir bpa run`: no PBIR_HARDCODED_COLOR finding on this page (the four in the report are on the Forecast page, from before this work). The button outline is in the theme; the current-page fill is a theme colour reference. Later on 2026-12-10: no outline or fill on the buttons; the bar's colour is a theme colour reference; BPA still shows no hard-coded colour on this page. | visual-only |
| TXT-01 Short numbers that survive filtering | pass | Card values at most four significant digits (646.0bn, 1,294bn); chart labels three, except 1,138bn to 1,496bn, which keep the page's one unit (billions) with a fourth digit, as the amended rule allows. Every value carries its unit; no figure reads 0.0. | visual-only |
| TXT-02 One glossary, one format each | pass | DEL and AME defined in the footnote; one format family (`Format.ForUnit` through `Display Unit`). | model/DAX |
| TXT-03 No redundant words | pass | No "Sum of" or similar; every label is renamed. | visual-only |
| TXT-04 One font, a clear size hierarchy | pass | Segoe UI only. A check of every font size set on the page or inherited from the theme: 45 sizes, 0 below 10 points for text and 9 points for data labels (smallest: 10 points on buttons, small-card labels, subtitles, the column axis and the footnote). | visual-only |
| TXT-05 Sources, release and footnotes on the page | pass | Footnote at 10 points names HM Treasury OSCAR II and the GDP deflators; the release comes from `Latest Release in View`. | visual-only |
| ACC-01 Alt text on every data visual | fail | `pbir bpa run`: no PBIR_NO_ALT_TEXT finding; every callout, small card and chart has alt text that says what it shows. The rule also asks for the main finding, and static alt text carries no figure, because a figure goes out of date at the next release. Blocked by B7 (measure-driven alt text). | model/DAX |
| ACC-02 Never colour alone | n/a | No status shown by colour. | model/DAX |
| ACC-03 Tab order follows the reading order | fail | No order is set (30 visuals `tabOrder` 0, 2 none). Setting it is a manual step in Desktop (Selection pane), batched with the next model session. The keyboard tab test itself was not run. | visual-only |
| ACC-04 No figure only on hover | not verified | The figures check passes: the column and bar charts keep Desktop's default tooltip (category and value, both labelled on the page), and the report-page tooltip with nominal outturn is no longer linked from the column chart. Tooltip behaviour under WCAG 1.4.13 (dismissable, hoverable, persistent) is not something I have tested in Desktop. | visual-only |
| ACC-05 Focus stays visible | pass | `pbir validate --qa` and `pbir bpa run`: no overlap. The panels are not grouped, because a grouped visual's offset is read as a page position and reported as an overlap that is not on the canvas ([docs/spikes/pbir_group_offsets.md](../spikes/pbir_group_offsets.md)). | visual-only |
| ACC-06 Every chart's figures are also available as a table | not verified | Show-as-table not tested in Desktop. | visual-only |
| INT-01 The default state answers the question | fail | The page opens on fixed periods but has no key message. Waits for B7. | model/DAX |
| INT-02 Interactions set on purpose | pass | `page.json` holds 28 pairs: each chart to the 12 panel cards, the release card and the other chart, all NoFilter. | visual-only |
| INT-03 Few slicers, in the header, reflected in the title | n/a | No slicer in the report. | model/DAX |
| INT-04 Tooltips and drill-through add, never replace | fail | Right-click drill-through to Department detail, whose subtitle does not name the received filter. A change to that page, outside this PR. | visual-only |
| GOV-01 Status colour and wording come from measures | fail | No status word, threshold or status colour on the page, so the check is met only because no status is shown; the page needs its status from measures. Blocked by B1 to B3. | model/DAX |
| GOV-02 Headline figures match the tested baseline | pass | Tests 788 to 791 (`tools/run_dax.ps1 -Filter "*_exec_*"`) before the first edit and after the theme, panel and chart commits: all four CSVs byte-identical each time. `ukfr dax-compare`: 129 of 129 pass. | visual-only |
| GOV-03 Pass the stress test and the filter check | fail | The stress test needs the status measures; not run. Blocked by B2. | visual-only |
| GOV-04 Validators pass and the audit is recorded | pass | `pbir validate --qa`: valid, 0 errors (201 warnings, 1 information); `pbir bpa run`: passed, 0 errors (190 warnings, 4 information); this file is the audit. | visual-only |
| GOV-05 An owner and a review date | pass | `standards/stakeholders.md` names the owner and the review date 2027-06-01. | visual-only |

## Summary

| Section | 2026-12-07 | 2026-12-08 | 2026-12-10 |
|---|---|---|---|
| Message and hierarchy | 1 / 4 / 0 / 0 | 1 / 4 / 0 / 0 | 1 / 4 / 0 / 0 |
| Layout and navigation | 2 / 3 / 0 / 0 | 4 / 1 / 0 / 0 | 5 / 0 / 0 / 0 |
| KPI cards | 1 / 3 / 0 / 0 | 1 / 3 / 0 / 0 | 2 / 2 / 0 / 0 |
| Charts | 5 / 4 / 1 / 2 | 7 / 3 / 0 / 2 | 7 / 2 / 0 / 3 |
| Variance and notation | 0 / 6 / 0 / 1 | 0 / 6 / 0 / 1 | 2 / 5 / 0 / 0 |
| Colour | 1 / 2 / 0 / 1 | 2 / 1 / 0 / 1 | 3 / 0 / 0 / 1 |
| Text and numbers | 1 / 4 / 0 / 0 | 4 / 1 / 0 / 0 | 5 / 0 / 0 / 0 |
| Accessibility | 3 / 0 / 2 / 1 | 3 / 0 / 2 / 1 | 1 / 2 / 2 / 1 |
| Interactivity | 0 / 3 / 0 / 1 | 1 / 2 / 0 / 1 | 1 / 2 / 0 / 1 |
| Governance and maintenance | 2 / 1 / 2 / 0 | 4 / 0 / 1 / 0 | 3 / 2 / 0 / 0 |
| **Total** | **16 / 30 / 5 / 6** | **27 / 21 / 3 / 6** | **30 / 19 / 2 / 6** |

Each cell is pass / fail / not verified / n/a. The 2026-12-10 column is checked against the amended standard (LAY-02, KPI-01,
KPI-03, TXT-01), so it is not a like-for-like comparison with the earlier columns on those four rules. Three results moved the
other way on review: ACC-01 (the rule asks for the main finding, which static alt text cannot carry) and GOV-01 (met only because
no status is shown) from pass to fail, and ACC-04 from pass to not verified (tooltip behaviour untested).

**Expected fails and what blocks each**

| Rule | Blocked by |
|---|---|
| MSG-02 | B7 |
| MSG-03 | B4 |
| MSG-05 | B15, B7 |
| KPI-01 (breakdown clause) | B16 |
| KPI-02 | B16 |
| CHT-07 | B15 |
| VAR-03 | B13 |
| VAR-04 | B2 |
| VAR-06 | B1, B2 |
| VAR-07 | B4 |
| GOV-01 | B1 to B3 |
| GOV-03 | B2 |
| ACC-03 | the manual tab-order step in Desktop |
| ACC-01 | B7 (measure-driven alt text) |

**Other fails, explained**

- MSG-01 and INT-01 pass once the headline sentence (B7) answers the decision.
- CHT-06 and VAR-05 are not in the approved list (see the rows above).
- INT-04 is a change to the Department detail page, outside this PR.

**Not verified, and why**

- ACC-04: tooltip behaviour under WCAG 1.4.13 not tested in Desktop.
- ACC-06: show-as-table not tested in Desktop.
- The keyboard tab test (ACC-03) was not run; the rule fails on the missing order before the test.

## 2026-12-11: rows re-checked after model items B1, B2, B4 and B7

Re-checked on branch `feature/exec-summary-model` (base `610286c`), on the capture `screenshots/01_executive_summary.png` of
2026-12-11 and the files named. Only the rows these items block are re-checked; the rest stand as above until the page-tier audit.

| Rule | Result | Evidence | Fix type |
|---|---|---|---|
| MSG-01 Know the reader and the decision before designing | pass | `standards/stakeholders.md` names three decisions; the sentence answers the third (whether the full-year position is on track against the Estimate) for the closed year and the year to date, and flags an underspend past the risk threshold for the second (challenge a forecast). The first, by department, is the departments chart's and the Variance page's. | model/DAX |
| MSG-02 Lead with one key message sentence, built from the data | pass | `headline`, a card on `Headline Message`, 12 point, one line at y 136: "2025-26 closed £8.5bn (1.3%) under plan, but 2026-27 is £3.2bn (2.0%) over its phased plan to June." Test 779 against an expected file built in Python from SQL; longest form 153 characters, 1,101 px of 1,216 (test 802). | model/DAX |
| MSG-03 Title describes; the message judges | fail | Unchanged: the page title names unit, basis, structure and plan basis, no period. The panel titles now take their periods from the reporting position, but a page-level period label (the first part of B4) is not built. | model/DAX |
| VAR-03 Variance names and signs (amended, C19) | fail | The sentence passes the amended rule: "under plan" and "over plan" come from the status measure and match the cards' words. The cards still show no "+" on a positive variance (panel 2 reads £3.2bn and 2.0%). Blocked by B13. | model/DAX |
| VAR-04 Favourable or adverse by business impact | pass | `p1_status` on `Plan Status Word` ("Favourable"), `p2_status` on `Phased Plan Status Word` ("Adverse"), beside each variance callout; under plan is favourable because the page shows spending only (measure description). | model/DAX |
| VAR-06 A tolerance band: favourable, on plan, adverse | pass | `Plan Tolerance` 0.5% is read only by `PlanStatus.FromVariance` (pytest `test_the_plan_status_rule_is_written_once_and_every_status_reads_it`); state S3 of the stress test gives "On plan" on both cards. | model/DAX |
| VAR-07 Period notation in words | fail | Unchanged: the headings and chart titles name their periods ("2025-26 full year", "YTD to Jun 2026"), the small cards have no title of their own. | model/DAX |
| ACC-01 Alt text on every data visual | fail | The finding is now a measure for each chart (`Trend Chart Alt Text`, `Department Chart Alt Text`, test 803), but `pbir` 0.9.33 cannot bind a measure to alt text: `visuals cf --measure "general.altText ..."` and `set ...general.altText` resolve `general` to the visual's own object (valid properties `formatString` and one other). Binding it is one manual step in Desktop. | visual-only (manual step) |
| INT-01 The default state answers the question | pass | Opened fresh, the page shows the latest release's last full year and year to date, and the sentence, with no interaction. | model/DAX |
| GOV-01 Status colour and wording come from measures | pass | No conditional-format rule on the page; the two status words and both direction words of the sentence come from `Plan Status` and `Phased Plan Status`; the tolerance and the risk threshold are each one measure, each read by one function (pytest above). No status colour yet (B3). | model/DAX |
| GOV-03 Pass the stress test and the filter check | not verified | The measure items pass in five states made with query-scoped overrides (`tools/stress_exec_summary.py`, `evidence/report/stress_exec_summary.csv`): direction words, card words, figures and no left-over sentence. The rendered items (colour, highlight, greyscale) were not run: the overrides reach a query, not the canvas. The year-end state was rendered (`screenshots/executive-summary-2026-12-11-year-end.png`). | visual-only |
| LAY-01 Lay the page on a module grid | pass | `pbir validate --qa`: no overlap, positions on the 8 px grid. Ink check (`evidence/report/exec_alignment.csv`): title, value and first label within 1.9 px (panel 2) and 1.3 px (panel 3); panel 1 2.5 px because its value starts with a hyphen; callout baselines level. | visual-only |

Counts for these twelve rows: 7 pass, 4 fail, 1 not verified, against 1 pass and 11 fail on 2026-12-10 (the table above).

### 2026-12-11, after the review of the model items

The review of PR #47 changed four of the rows above. The results stand; the evidence changes.

| Rule | Result | Evidence | Fix type |
|---|---|---|---|
| VAR-04 Favourable or adverse by business impact | pass | The status words are now direction words: `p1_status` reads "Under plan", `p2_status` "Over plan" (capture of 2026-12-11). An underspend beyond −2% reads "Under plan: forecasting risk" (stress states S2 and S4). Under plan is favourable because the page shows spending only. | model/DAX |
| VAR-06 A tolerance band: favourable, on plan, adverse | pass | `PlanStatus.FromVariance` is the only reader of `Plan Tolerance` and `Underspend Risk Threshold` (pytest). It decides on the variance rounded to 0.1%, so the word always matches the figure shown: DAX test 804 checks 0.49%, 0.5% and 0.51% (on plan), 0.56% (over plan), −0.56% (under plan), −2.0% and −2.01% (under plan, no risk), and −2.06% (risk). | model/DAX |
| GOV-01 Status colour and wording come from measures | pass | The risk is status code 2 of the same function, so neither the sentence nor the words test a figure or a text for it (the headline no longer uses `CONTAINSSTRING`; pytest). | model/DAX |
| LAY-01 Lay the page on a module grid | pass | **Accepted** with a changed check. Panel 1's drawn text spreads 2.5 px, over the old 2 px limit. Every box in that panel is at x 24, and the spread comes from the hyphen that starts its value, whose ink starts about 1.2 px right of a "£". `tools/check_exec_alignment.ps1` now checks two things: the heading, callout and first small card have identical x positions in the report files (24, 440, 856, all identical), and the drawn text starts within 3 px on the capture (2.5, 1.9 and 1.3 px; baselines level). The files check catches a box out of place; the drawn check catches different padding. The callout is now 168 px wide and the status word 232 px. | visual-only |

The year-end state was checked again with 2026-27 left out of `Fiscal Year`
(`screenshots/executive-summary-2026-12-11-year-end.png`; 25 of 25 rows of test 779 against SQL, `evidence/report/year_end_779_*.csv`).
The subtitle reads "No 2026-27 data released yet. Full-year 2025-26 is in the first panel." ACC-01 and ACC-03 still fail: the seven
alt-text bindings and the tab order are the manual steps in [docs/manual-steps.md](../manual-steps.md).

## Page load

**Tested**, 2026-12-10, on the final report of [PR #45](https://github.com/Shivansh9307/uk-group-finance-reporting/pull/45), in Power BI Desktop (Store build 2.159) on this machine. I opened the project, refreshed the
data (`tools/run_dax.ps1 -Refresh`), opened the page and ran Performance analyzer three times: Start recording, Refresh visuals,
Export, then Clear and Refresh visuals again for runs 2 and 3. Run 1 was the first after the data refresh, so the engine cache was
cold; runs 2 and 3 were warm. Page load is the time from the first visual starting to the last one finishing. Per-visual times:
[evidence/report/perf_executive_summary.csv](../../evidence/report/perf_executive_summary.csv) (all 32 visuals in each run).

| Run | Page load | Slowest visual | Longest DAX query |
|---|---|---|---|
| 1 (cold) | 638 ms | `p2_variance` 574 ms | 101 ms |
| 2 (warm) | 509 ms | `p2_variance` 447 ms | 93 ms |
| 3 (warm) | 518 ms | `p1_pct` 446 ms | 103 ms |

All three are under my 3 second limit for the page. Most of each visual's time is what Performance analyzer counts as "other" (preparing
queries and waiting for other visuals), not the DAX query or the drawing. One machine and three runs: this is a check
against the limit, not a benchmark.

## Model items this page waits for

Order: B7 first, because the empty band at the top of the page is the most visible gap; then the other approved items.

Built 2026-12-11: B1, B2, B7 (the measure-driven alt text is in the model; binding it to the charts is a manual step) and the
reporting-position part of B4 (panels, charts and sentence on the latest release's flags). Still to come: B3, B8, B9, the
period label of B4, and the items to be shown first.

Approved: B1 tolerance measures (`Plan Tolerance`, `Underspend Risk Threshold`); B2 plan status measures (full year and year to
date, favourable / on plan / adverse); B3 status colour measure; B4 period label ("Data to Jun 2026 (P3)"); B7 the headline
sentence, with measure-driven alt text in its scope; B8 prior-year outturn and variance; B9 department short names. To be shown
before any change: B12 (`Plan Source and Grain` is blank under the year-to-date filters; fixing it would let both panel subtitles
come from the measure again), B13 (signed variance format, with "+" and a true minus sign, U+2212) and B17 (Variance % BLANK when
the plan is blank or zero or has the opposite sign to the actual, a blank actual counting as zero; VAR-05). B15 (departments chart: top 10 plus "Other", or variance to plan by
department) and B16 (panel 3 against the prior year, with the budget split moved into the trend chart as stacked columns) are to be
shown as options and a mock-up first. B14 was removed.

## Notes for next time

- **Precision override (TXT-01).** `value.labelPrecision` on a new card and `labels.labelPrecision` on a chart are applied by
  Desktop over the dynamic format string of the `Display Unit` item; panel 3 uses 0, panels 1 and 2 use 1, and the other pages keep
  two decimals. Tested on the canvas, 2026-12-08 and 2026-12-10.
- **Panel headings.** A shape has no query, so a measure-driven subtitle on it showed the title text again, and a new card holding
  `Plan Source and Grain` did not wrap it. Both plan sources are fixed texts equal to the measure's result for the year (test 785).
  A shape's title has about 8 px of left padding by default; 12 px of container padding lines it up with the cards.
- **Groups.** `pbir visuals group` places the group at 20,20 and Desktop draws each member relative to the group's corner;
  `pbir validate --qa` then compares member offsets with page positions and reports overlaps. I removed the groups (draft bug
  report: [docs/spikes/pbir_group_offsets.md](../spikes/pbir_group_offsets.md)).
- **Button colours in the theme.** A theme entry for buttons applies only under the state id `default`; a flat entry was ignored.
  The current-page fill is a theme colour reference set per button, which `pbir bpa` does not count as hard-coded. Later the
  same day a theme entry turning the button outline off was not applied on the canvas; the switch is set on each button.
- **Thin shapes.** An 8 px shape draws nothing with the container's default padding; with the padding at 0 a line shape draws.
