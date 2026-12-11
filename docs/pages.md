# The report pages

`model/UKGroupFinance.Report` is the report that reads the semantic model in `model/UKGroupFinance.SemanticModel` (PBIR, thick
report, Power BI Desktop only). It has fifteen pages: eleven at 1280 x 720 that you navigate to, two of the same size that you reach by
drill-through, and two small tooltip pages (`model/UKGroupFinance.Report/definition/pages/`: 15 page folders, two of them `HiddenInViewMode`, two of the type Tooltip). Every claim below is labelled **tested** (with the command and the file that holds the result) or **designed**.

How it was made: every page was built with the `pbir` CLI, by the commands in [tools/build_report.sh](../tools/build_report.sh), and
no report file was edited by hand. A second pass, [tools/finish_report.sh](../tools/finish_report.sh), made the later changes
the same way: page buttons in place of the page navigator, readable labels, tooltip pages and the theme colours. One theme
(`ukfr-finance`: a white canvas, no borders or backgrounds behind visuals, no value-axis gridlines, dark and mid grey as the first two
data colours and an Okabe-Ito based palette behind them, every colour checked for contrast, Segoe UI) carries the formatting; the exceptions are the card and table settings that `pbir` writes on the visual. One theme entry is left over: `actionButton.*.outline` under the state `default` still holds a weight of 1 and the colour #767676 from the outlined page buttons of 2026-12-08 (conflict C15 in `standards/design-rules.md`, withdrawn on 2026-12-10). Its `show` is false and every button also turns its own outline off (Desktop kept drawing the outline with only the theme entry off), so nothing draws it. It stays because `pbir theme` has no command to delete an entry, and I do not edit report files by hand. `tools/check_contrast.py` no longer checks #767676, because no outline is drawn. Amounts show in
billions or millions through the `Display Unit` calculation group, set by a fixed page filter, and never through a `,,` format
string. Nothing on a page is a slicer selection, a bookmark or a synced slicer: every fixed state is a page or visual filter with
its values written in the file.

## How the figures are checked

- Each data visual has a DAX test in `tests/dax/78x_*` or `79x_*` that returns the figures it shows, in the same filter context, and an
  independent SQL (or Python) expectation over `dw` and `audit` in `tests/expected/`. **Tested**: `tools\run_dax_tests.ps1 -Refresh`,
  `ukfr dax-compare`: 77 of 77 tests passed for the first seven pages, 22 of them new; the whole suite, with the NHS trust accounts, pay bridge, forecast accuracy and allocation pages, is 129 of 129 (`evidence/model/dax_tests.csv`: 129 rows, every status `pass`).
- I read the displayed figures off the cropped screenshots myself and wrote them to
  [evidence/report/screenshot_figures.csv](../evidence/report/screenshot_figures.csv): 199 figures (129 on the first seven pages, 28 on the three NHS pages, 20 on the pay bridge page, 11 on the forecast accuracy page, 11 on the allocation page), each with its page, visual,
  label, the figure as displayed, the test, the row of the test result and how it is displayed (divisor and decimals).
  **Tested**: `pipeline/tests/test_report_evidence.py` rounds the test result as displayed, half up, and compares: all 199 are equal
  (`uv run --project pipeline pytest pipeline/tests/test_report_evidence.py`: 201 passed). A text figure (a plan badge, a status) must
  equal the test result or start with it where the visual cuts the text off.
- Screenshots are in [screenshots/](../screenshots/), one for each page, made with `tools/crop_screenshots.ps1`: `pbir desktop
  screenshot` at scale 2 after a refresh and a wait, cropped to the page canvas (2034 x 1144), so no title bar, account name or path is
  in an image. **Tested**: the same pytest file checks that the thirteen files exist and have the same size. The two drill-through pages
  are captured without a selection, so they show all departments and all groups; reached from a department or a group they open
  filtered to it. The two tooltip pages are not in the screenshot folder (they are 400 x 300, not the page canvas); I looked at their captures.
- **Interactions: what I checked and what I did not.** The first version of this table was written without any click (no input can be sent to Desktop from the tools I use). I then clicked through the report by hand in Power BI Desktop with the script in [click-test.md](click-test.md); the 29 steps and what I saw are in [evidence/report/click_test.csv](../evidence/report/click_test.csv) (**tested**, by hand, `method` column): 30 rows: 29 pass and 1 observed, not verified (the no-group check of Group detail). Steps 20 and 23 failed in the first runs and pass after the fix below. The "Not verified" wording in the rows below is what I wrote before that run; the last column says what the click changed.

  | Interaction | Checked how | Result |
  |---|---|---|
  | Eleven page buttons on eleven pages (121 buttons) | `pbir visuals action` writes the page's name (its folder id, which is what a button must hold) and I read all 121 back from the page files; screenshots of every page | **Tested** (bindings and rendering): every button names an existing page; the page's own button is drawn disabled by Desktop. **Not verified**: the navigation itself, because no click was made |
  | Page navigator | replaced (see the design table): `pbir` cannot set `showHiddenPages`, and a capture showed the two drill-through pages in the navigator's list | Replaced by the buttons |
  | Department detail and Group detail, reached by drill-through | a page filter with `--values` (Department for Education; Education) on each page, captured, then removed (`git checkout` of the page file, because adding a filter on the drill field replaced the drill-through field) | **Tested** (target pages): Department detail year to date 155,805.4m, equal to the 155,805,364 thousand of test 790 for the Department for Education; Group detail drew its months and its plan. **Not verified**: the drill-through gesture and the Variance page's two buttons (they bind `Drillthrough` to the page's name and are disabled with nothing selected) |
  | Back buttons | the `Back` action is on both drill pages, read from the files | **Not verified** by a click |
  | Tooltip pages (executive line, variance bars) | the pages render with the figures of tests 789 and 793 (plan 602.11bn, outturn 594.45bn, variance -7.66bn, -1.3% for all groups at once, the same total as the waterfall's plan bar and outturn bar); each visual's `visualTooltip` names the page's id | **Tested** (pages and bindings). **Not verified**: the hover itself, and that Desktop filters the page to the point hovered (the group card is empty with every group in view, as it should be) |
  | Decomposition tree | none is left in the report (see the Variance page) | Replaced |
- **What the click test found** (by hand, [click_test.csv](../evidence/report/click_test.csv); the rows above stay as I wrote them before it):

  | Interaction | Steps | Result |
  |---|---|---|
  | The eleven page buttons, the greyed button of the current page, no drill-through page in the row | 1 to 12 | **Tested**: pass |
  | Department detail by right-click drill-through from the Executive summary, Back | 13 to 17 | **Tested**: pass (step 16: Department of Health and Social Care year to date read as GBP 229.22bn) |
  | Greyed buttons on the Variance page with nothing selected; Group detail button active after a bar is selected | 18, 19 | **Tested**: pass (step 22: Department detail stayed greyed with a group selected, as expected) |
  | Group detail by the Variance page's button and by right-click drill-through | 20, 23 | **Failed twice, then pass** after the manual step below: first the page opened empty, then unscaled amounts with percent formats. Now it opens for 2025-26 in millions (Business and Trade: plan basis, to date 3,890.0m, phased plan 4,498.2m, variance -608.2m, -13.5%; badge "Supplementary Estimate 2025-26, ..."); Back works (21, 24) |
  | Hover tooltips on the Executive summary line and the Variance bars | 25 to 29 | **Tested**: pass (step 26: 2021-22 read as 1236.29bn nominal and 1495.54bn in real terms) |

  **Group detail, what failed and what I did.** Two repeats of steps 20 and 23 after two fixes of mine both failed, and the cause turned out to be a third thing. (1) The first run: the page opened empty. The drill-through carries the Variance page's year (2024-25) and the page fixed 2025-26 as well, so the years were ANDed (**tested** with DAX on the open model, Business and Trade, plan measures DEL, period 12 alone: 681,012.6 thousand with 2024-25, 994,957.7 with 2025-26, blank with both, badge "No plan is published for this selection"). (2) I removed the page's year filter: the page drew for 2024-25 but every amount was unscaled with a percent format (Plan basis, to date 247074400.0%, Phased plan 324300000.0%, Variance to phased plan -77225600.0%, Variance % -23.8%). (3) I thought it was the unit filters (Variance £bn, Group detail £m) and removed the page's £m filter: the same screen. Neither fix helped. What the DAX shows (Business and Trade, 2024-25, year to date at period 12, in thousands, `Plan (phased)`; the first figure is the plan, the second the outturn on the plan's basis): £bn alone 3.243 and 2.470744; `Comparison` = `Variance %` alone 3,243,000 and 2,470,744; £bn with `Variance %` 3,243,000 and 2,470,744; £m and £bn with `Variance %` the same. **Tested**: with the `Variance %` item in force the `Display Unit` scaling is off, and the unscaled figure times 100 is what the cards showed (the 3,243,000 is the plan to period 12 of the year, not the 681.0m of March alone). The `Variance %` item is in force because the drill-through carries the filter of the visual it starts from, and the Variance page's bar chart is the `Comparison Amount` measure under a visual filter `Comparison` = `Variance %`. No measure gives that percent by group, and `pbir` cannot change what a page accepts, so the fix is a manual step in Desktop (below).

  **The manual step (recorded).** On Group detail, with no visual selected, Build visual > Drill through > Keep all filters: off, then Save. With it off the page receives only the group from the drill-through, and its own fixed filters apply (2025-26, £m, as I first built it); I restored those filters, and shortened the subtitle (it overflowed onto the Back button) to say plainly that the page always shows 2025-26 in millions of pounds whatever year the Variance page shows. **Design cost**: Group detail is always 2025-26, so after a click on a 2024-25 bar on the Variance page the page shows the group's 2025-26 year, not 2024-25. With no group filter the cards are the all-groups figures 637,487.3m and 645,984.2m (2025-26, year to period 12, millions; test 794 sums to them and test 788 gives the year); with a group they are the group's 2025-26 figures, which are not in the figures file. I could not confirm the no-group state in Desktop (see step 30). **Tested** by hand after the step: steps 19, 20, 21, 23 and 24 pass (`evidence/report/click_test.csv`). The cards of the Business and Trade bar read plan basis, to date 3,890.0m, phased plan 4,498.2m, variance to phased plan -608.2m and -13.5% (read off the screen by the tester; I did not test these four figures against a DAX test, so they are observations, not checked figures). The no-group check (step 30) opened the page from its tab and showed the Business and Trade figures, not the all-groups ones; I read that as Desktop probably keeping the last drill-through filter for the session, and did not verify it. The diff Desktop wrote on Save was reviewed and reverted except for the one setting (`acceptsFilterContext: None` in the page file); the other pages' files were rewritten in key order only and I restored them. Department detail has a page filter £m and gets £bn from the Executive summary; it passed and was not changed (step 14 read the card as GBP 155.81bn, equal to the Education 155,805.4m of test 790).
  
- `pbir validate --all`: valid, 283 visuals, 201 advisory warnings (below). `pbir bpa run`: passed, 0 errors, 190 warnings and 4 information findings, 30 rules, 446
  objects, listed in [evidence/report/pbir_bpa.csv](../evidence/report/pbir_bpa.csv).
- CI (`report-checks`) runs Fab Inspector with the rules in `tests/report/report-rules.json` on the real report and keeps a negative
  control that must fail (`tests/report/report-rules-negative.json`), gating on the JSON output.

## The pages

**The plan filter.** One report-level filter keeps the plan measures resource DEL excluding depreciation and capital DEL (`Fact Plan[Plan Measure]`; `tools/build_report.sh report_filters`), so every plan figure on a page is DEL, the voted limits. Departmental AME is a forecast and the in-year outturn of AME is a first look, so an AME variance is a different quantity; it is reconciled on the Variance page and left out of the headline. With every measure the first version of the report led with -8.5% in 2025-26; the DEL figure is -1.3% (`docs/reconciliation.md`, section 9).

Each page has the same header: the title, a subtitle that states the basis (unit, nominal or real terms, structure, year), the latest
release in the model (measure `Latest Release in View`) and a row of eleven page buttons in three groups, group finance, NHS providers, and
workforce and forecasts. The buttons are text only, with no frame or fill; a dark bar under a button marks the page you are on (LAY-04). On the two drill-through pages the Back button is text only as well, labelled “← Back” so that it reads as a control without a frame (120 x 32 px; its alt text stays “Back”). The header sits on an 8 px grid (`tools/finish_report.sh header_grid`). Each plan figure sits beside the plan badge, a table of the
measure `Plan Source and Grain`, which names the plan source and the grain it is published at for the year in view (test 785); a plan
below its grain is BLANK by the model's grain guard, never a coarse plan repeated.

### 1. Executive summary

![Executive summary](../screenshots/01_executive_summary.png)

The screenshot above is the page as of 2026-12-11, with the headline sentence, the status words and the reporting position (model
items B1, B2, B4 and B7). The page after a year-end release is
[executive-summary-2026-12-11-year-end.png](../screenshots/executive-summary-2026-12-11-year-end.png) (see "Year-end check" below).
The earlier previews are
[executive-summary-2026-12-08-before.png](../screenshots/executive-summary-2026-12-08-before.png) (the page before the redesign) and
[executive-summary-2026-12-10-after.png](../screenshots/executive-summary-2026-12-10-after.png). The redesign follows the design-rule
audits in [docs/audits/](audits/); the latest is [executive-summary-2026-12-10-after.md](audits/executive-summary-2026-12-10-after.md).

- **Fixed**: page filter `Display Unit` = GBP billions; each visual carries its own filters.
- **Headline sentence** (MSG-02): one line under the page buttons from the measure `Headline Message`, today "2025-26 closed £8.5bn
  (1.3%) under plan, but 2026-27 is £3.2bn (2.0%) over its phased plan to June." (**tested**: 779 against an expected file that rebuilds
  the wording in Python). Each clause takes its direction word from the same status measure as the card beside its panel (`Plan Status`,
  `Phased Plan Status`), so the sentence and the cards cannot disagree. Both read one function, `PlanStatus.FromVariance`, the only
  reader of the tolerance (`Plan Tolerance`, 0.5% of the plan) and of the risk threshold (`Underspend Risk Threshold`, −2%). It
  decides on the variance rounded to 0.1%, as the page shows it, and returns 2 for an underspend beyond the threshold, 1 under plan,
  0 on plan and −1 over plan. The edges are **tested** by DAX test 804: 0.51% is on plan and −2.01% is not a risk, because both
  show as 0.5% and −2.0%; 0.56% and −2.06% are the first values outside. The sentence joins its clauses with "and" when the two codes
  point the same way and "but" when they do not. `tools/stress_exec_summary.py` forces four other states with query-scoped
  overrides and checks the sentence and both card words in each (**tested**, `evidence/report/stress_exec_summary.csv`, 5 of 5
  pass). The words "under" and "over" replace the signs in the sentence and on the cards (VAR-03 as amended, conflict C19); an
  on-plan clause keeps them. A risk adds "enough to flag as a forecasting risk" to the sentence. The longest sentence the measure can
  write is 153 characters, 1,101 px at 12 points in the 1,216 px band (GDI+). At 14 points it would need 1,284 px, so the
  sentence stays at 12 points.
- **Reporting position** (model item B4): the panels and charts are not filtered on fixed years. SQL works out, from the latest release,
  the last full year, the current year, its latest period and the closed years (`sql/dw/690_reporting_position.sql`, one of each
  **tested** by `sql/tests/690_…`), and the model carries them as flags on `Fiscal Year` and `Fiscal Period` (test 778). The last
  full year of a release is the newest year-end release that came out no later than it; `sql/tests/691_…` checks every release
  against the publication dates. A year-end release published after the next year's first release does not happen in today's
  data, so I proved the test can fail by swapping two releases inside a transaction that I rolled back. The headline and the
  panels read the same flags, and test 779 checks that the sentence's figures equal the panels'. Every measure that reads the
  flags says in its description that it reports on the latest release only.
- **Three panels**, each a heading over a callout and three small cards, all from one left edge, with the three callouts on one
  baseline. `tools/check_exec_alignment.ps1` checks two things (**tested**, 2026-12-11, `evidence/report/exec_alignment.csv`).
  In the report files, the heading, the callout and the first small card of each panel have identical x positions (24, 440,
  856). On the capture, the drawn text starts within 3 px: 2.5 px in panel 1, 1.9 px in panel 2 and 1.3 px in panel 3, with the
  three callout baselines level (spread 0). The limit was 2 px until the review of 2026-12-11. Panel 1's value starts with a
  hyphen used as the minus sign, whose ink starts about 1.2 px further right than a "£", so with every box at the same x
  the drawn spread is 2.5 px. A heading is a new card with
  no value, so that its title and subtitle can come from measures; its title sits about 9 px inside the card and the card padding does
  not move it, so the other cards have no inner padding to match it (`tools/build_report.sh exec_page`).
  The small cards follow the order variance %, plan, outturn. The panels are not grouped in the Selection pane: `pbir validate` reads a
  grouped visual's position as a page position and reports overlaps that are not on the canvas
  ([docs/spikes/pbir_group_offsets.md](spikes/pbir_group_offsets.md)).
  - **Variance to plan, last full year (DEL)**, today 2025-26: the variance (`Comparison Amount`, item Variance) with its status word
    (`Plan Status Word`, "Under plan"; the callout is 168 px wide and the word beside it 232 px, because "Under plan: forecasting
    risk" is 225 px at 14 points), under it the variance %, the plan and outturn on the plan's basis ("Outturn (DEL)"): -8.5bn,
    -1.3%, 646.0bn, 637.5bn (tests 788 and 779). The heading is a card with no value whose title and subtitle are measures
    (`Full Year Panel Title`, `Full Year Panel Subtitle`, which is `Plan Source and Grain` at the last full year), so the year moves with
    the next year-end release.
  - **Variance to phased plan, year to date (DEL)**, today to June 2026: `Variance to Phased Plan` with its status word (`Phased Plan
    Status Word`, "Over plan"), its percentage, `Plan (phased)` and `Outturn (plan basis)`, filtered on `Is Year To Date` (periods 0 to the
    latest period of the current year) with no YTD calculation item: 3.2bn, 2.0%, 156.6bn, 159.8bn (tests 788 and 779, which agree with the
    fixed filters it replaced). The September 2026 release reports to June 2026, so the year to date stops at period 3 (test 786). The
    phased plan is my allocation of the annual plan; the subtitle says "derived monthly phasing" and the visual header tooltip gives the
    method (`sql/dw/555_plan_phasing_profile.sql`).
  - **After a year-end release** (a P12 release, before the first in-year release of the next year) no period is in the year to date. The
    sentence then has the full-year clause only, the panel title reads "Variance to phased plan, no year to date yet (DEL)", the subtitle
    says which year has no data released yet and that the closed year is in the first panel, and the cards show a dash
    (`showBlankAs`), not a blank box. The subtitle builds the next year's name from the current year's start, so it does not need a
    row for that year in `Fiscal Year`. Each of the five cards has an alt-text measure (`Year to Date Variance Alt Text` and four
    more) that gives its value, or "not yet available" after a year-end release, so a screen reader does not read the dash. They
    are bound in Desktop (see [manual-steps.md](manual-steps.md)). See "Year-end check" below.
- **Year-end check** (**tested**, 2026-12-11, on my local database only). I pointed the two model time views at release 30, the
  2025-26 P12 release, and left 2026-27 out of the year view, so that `Fiscal Year` had no row for the next year. I refreshed the
  model, captured the page and ran test 779, then put the views back from `sql/dw/700_v_model_time.sql` and refreshed again. The
  sentence read "2025-26 closed £8.5bn (1.3%) under plan."; panel 2's title read "Variance to phased plan, no year to date yet
  (DEL)" and its subtitle "No 2026-27 data released yet. Full-year 2025-26 is in the first panel."; its cards showed a dash and their
  alt-text measures said "not yet available"; panels 1 and 3 were unchanged. The 25 rows of test 779 equal an expected file generated from SQL at
  the same position (`evidence/report/year_end_779_result.csv` and `year_end_779_expected.csv`; for that file I set release 30 as the
  latest release in `dw.dim_release` and set it back straight after). Only the reporting position moved: the release card still says
  Sep 2026 and the data of the September release stayed loaded, so this checks the flags and the wording, not a real year-end load.
  - **Outturn, all budgets, last full year** (title from `Outturn Panel Title`): `Outturn`, 1,294bn, and the same measure filtered to DEL, AME and non-budget: 671bn, 560bn and
    63bn (tests 788 and 791). This panel is in whole billions, so that the parts add to the total as printed. The DEL card here is all of
    DEL ("DEL (all budgets)"); the DEL in the first two panels is on the plan's basis ("Outturn (DEL)").
- **Decimal places.** The cards set a value precision (1 in the first two panels, 0 in the third), and Desktop applies it over the
  format string of the `Display Unit` item, which keeps two places on the other pages (**tested** on the canvas, 2026-12-08 and
  2026-12-10). The chart labels are in whole billions the same way (labels precision 0).
- **Charts**: outturn by year in real terms, every closed year (`Is Closed Year`; today 2018-19 to 2025-26; 2017-18 is closed but has a
  plan and no outturn), as columns with a label on each (983bn to 1,294bn) and no value axis
  (test 789); the ten largest departments of the current structure in the last full year, a Top N filter, labelled bars and no value axis
  (test 790), titled from `Department Chart Title`. The trend chart's title comes from `Trend Chart Title`, which names the price
  base from `Price Base Year`, the year whose published deflator index is 100 in the default vintage (test 805). `Real.Deflate`
  reads the same year, so the title and the figures cannot name different prices; tests 770 to 776 did not change when it moved
  from a typed year to the measure. The chart and its alt text both filter on `Is Closed Year`. The alt text that states each chart's main finding is a measure (`Trend Chart Alt
  Text`, `Department Chart Alt Text`, test 803), for example "…the highest year was 2021-22 at £1,496bn". `pbir` 0.9.33 cannot bind a
  measure to alt text (it resolves `general` to the visual's own object, which has no alt text), so binding it is one manual step in
  Desktop (Format, General, Alt text, fx), listed in [manual-steps.md](manual-steps.md); until then each chart has a fixed alt text
  that describes it without the finding (**designed**).
  A click on a chart filters neither the cards, the release card in the header nor the other chart (`pbir pages interactions`).
- **Removed**: the cards in 2025-26 prices, and the year-to-date real-terms figure with them (dropped from the report, 2026-12-10); the
  nominal line of the trend chart (no other page shows nominal outturn by year, so it is not on hover only either); and the DEL, AME and
  non-budget bar chart (now the third panel).
- **Footnote**: the sources (HM Treasury OSCAR II in-year releases, GDP deflators) and that financial years run April to March, and what DEL and AME stand for, at 10 points. The subtitle names the plan basis (DEL), the report-level plan filter.
- Departments are not a drill-through button here: a right-click on a bar opens Department detail (**designed**; the Variance page has buttons).
- **Tooltip.** The column chart keeps Desktop's default tooltip (the year and the real-terms value). The report-page tooltip
  `Tooltip outturn by year` (outturn and outturn in 2025-26 prices) is no longer linked from it; the page stays in the report. Click-test
  step 26 below was run on the line chart before this change.
- **Why small cards and not reference labels.** A new card written through `pbir` carries one reference label (a second one is not
  drawn), and the fields of one card share its filters: the filter Comparison = Variance % switches off the `Display Unit` scaling for every
  measure in the visual, and the card's Rows role on Control Budget drew one empty header. One card per value gives each its own filter,
  from measures that exist, so the redesign needed no model change (**tested** on the canvas, 2026-12-08).

### 2. P&L statement

![P&L statement](../screenshots/02_pnl_statement.png)

- **Fixed**: financial year 2025-26, GBP millions.
- The 39 lines of the statement (subtotals, totals and three spacer rows with their own zero-width labels, `show-all` on rows) are two matrices that
  split after net resource expenditure, because 39 rows do not fit one matrix at a readable size. Both show the amount and the prior year
  (`Statement Amount`, `Statement Amount PY (OFFSET)`). **The plan columns are gone**: the plan exists only for the net lines and the total, and the total
  adds DEL limits to an AME forecast (a variance of -110.24bn, -8.5% in 2025-26), which is a mismatch of bases and not an underspend. The measures
  `Statement Plan` and `Statement Variance` remain in the model and are tested (792), but no visual shows them.
  Column headings are shortened with `pbir fields rename` (display names of the visual's fields only).
- **Tested**: test 792 returns every line (36 rows, plan and variance included) and ties to `dw.v_statement_pnl`; the amount and prior-year figures of the lines shown are in the figures file
  and equal the test. The field `Statement Measure` (a field parameter) is not on a visual: `pbir` cannot author one, so each column is a fixed measure.

### 3. Variance

![Variance](../screenshots/03_variance.png)

- **Fixed**: financial year 2024-25 (the year at the Spending Review group grain with a full outturn), GBP billions.
- DEL only (the report filter). The native waterfall has Scenario as its category and the Spending Review group as its breakdown (measure `Plan and Outturn by Scenario`,
  test 793). It reads as a bridge from outturn to plan by group; the largest steps are the Single Intelligence Account (a plan with no outturn in OSCAR), Defence and Business and Trade, and Home Office goes the other way (its in-year outturn lacks fee income).
- The bar chart shows the variance % by group with the model's favourable/adverse colouring (a conditional-format rule on the value: above zero
  is the theme's `bad`, otherwise `good`; blue and orange, not red and green).
- **The decomposition tree is gone.** It opened collapsed and showed one number, and the plan measures it split by were mostly AME. In its place is the reconciliation table
  (model table `Plan Variance Check`, from `audit.plan_variance_reconciliation`): the 2024-25 variances that are explained, fixed or unexplained, DEL and AME, in GBP thousands, with the verdict and its reason.
  The plan measure shows in words (Resource DEL excl. depreciation, Capital DEL, Resource AME, Capital AME) through the text measure `Plan Measure Label` (test 990: each code, its label and the rows that carry it), not as RDEL_EX_DEPN, RAME or CAME. The columns have fixed widths so that the verdict wraps over several lines instead of being cut at the cell edge; the full text is also in `evidence/full/plan_variance_reconciliation.csv`. Test 800 returns every row of the table (364) and the three
  figures and one verdict I read off the capture are in the figures file (**tested**). The cell counts by verdict are in `docs/reconciliation.md`, section 9.
- **A change from my first design**: I had planned department as the breakdown and control budget below it. Plan is published by Spending
  Review group, so any department or control budget selection is below the plan's grain and `Plan` is BLANK (test 723). The page uses the group and says so.
- Buttons for the two drill-through pages (greyed in a capture, because nothing is selected).
- **Colour and sign.** The waterfall's total bars (outturn and plan) are purple, the increase bars dark blue and the decrease bar orange, so the total no longer shares the blue of the increases (theme setting `waterfallChart.sentimentColors.totalFill`, not a local override). Both charts carry data labels: the variance bars show their percentage, whose sign is the direction (below plan is negative and favourable, above plan is positive and adverse), so favourable and adverse are not told by colour alone. The open data questions behind this page (the seven plan variances I cannot explain, among them CLG Communities, and the Home Office fee income) are in [open-questions.md](open-questions.md), questions 1 and 9.
- **Tooltip.** Hovering a bar of the variance chart opens the report-page tooltip `Tooltip variance by group` (plan, outturn on the plan basis, variance and variance % of the group, 2024-25, GBP billions): the figures of test 793.

### 4. Department detail (drill-through)

![Department detail](../screenshots/06_department_detail.png)

- **Drill-through** on `Department (current structure)[Department]`, Back button. **Fixed**: 2025-26, GBP millions.
- Outturn by month (`Outturn (current structure)` by `Fiscal Period[Period]`; test 795), the year to date at period 12, as first reported, the revision since first reported and its
  percentage (test 797), and the ten largest organisations (test 796).
- **No plan here, and why**: I had planned monthly outturn against the phased plan on this page. `Plan (phased)` is BLANK when a department is selected, because the
  plan is not published below the Spending Review group (the grain guard, test 723). The page says so and points at Group detail.

### 5. Group detail (drill-through)

![Group detail](../screenshots/07_group_detail.png)

- **Drill-through** on `Spending Review Group[Spending Review Group]`, Back button. **Fixed**: GBP millions; the page always shows 2025-26, whatever year the Variance page shows (Keep all filters is off, see the click test).
- Monthly outturn on the plan's basis against the phased plan (`Plan (phased)`, labelled derived in the title, the subtitle and the measure), the year to date at period 12 and the
  variance to it (`Variance to Phased Plan`), a table by month, and the plan badge. DEL only (the report filter): with every group in view the year is 637,487.3m against a phased plan of 645,984.2m, -8,496.9m or -1.3%, where the same page with AME had a derived plan of 1,302,730.2m and a month-one variance of -39,498.0m. Tests 794 and 788.
- This page is the one place the model compares a monthly outturn with a plan, and the plan it uses is mine.

### 6. Restatements

![Restatements](../screenshots/04_restatements.png)

- **Fixed**: GBP billions; the three cards are fixed to the March 2026 release and 2025-26.
- Net change each release made (`Revision in Release`) and the part that restated earlier figures (`Restatement in Release`), by release (test 798); gross restatement
  with and without flagged rows (`Gross Restatement in Release` and its `(excl. flagged)` variant; tests 763, 798); the data-quality findings (`Data Quality Issue`, rules a to d, test 787);
  the outturn of 2025-26 as the March 2026 release stated it, as first reported and the revision between them (test 799).
- The page says what "as at a release" (the outturn that release stated) and "as first reported" (the first amount each line and month had) mean.
- Flagged rows: the NHS Pension Scheme unit error and its offsetting line are both flagged (nine findings, thirteen flagged rows), so the excluding variant
  leaves out both halves: the gross restatement of December 2023 falls from 8,645bn to 13.9bn (`docs/model.md`).

### 7. Data controls

![Data controls](../screenshots/05_data_controls.png)

- Amounts in GBP thousands. The tables list the audit tables the build writes, through five model tables labelled audit and control (`docs/model.md`).
- File controls (31 releases): rows read, loaded, quarantined, the exact sum of the file, the four-decimal file total, the model's as-at outturn of the release's year and their difference, which is 0 in every row
  (test 780). In-year outturn against the restated annual files for DEL (test 781, 60 rows before the filter). The Public Spending Statistics against OSCAR on the
  annual-file basis for the total excluding Scotland, sorted so that the two known failures come first: capital DEL in 2023-24 (-0.46%) and 2024-25 (-0.36%) against a tolerance of
  0.1% (test 782; cause unknown, pinned by `sql/tests/412`). Plan coverage (test 783). Rows read, loaded and quarantined by source family, and the web quarantine count, 0 (test 784).
- A table that is longer than its visual scrolls; the screenshot shows the first rows.

### 8. NHS balance sheet

![NHS balance sheet](../screenshots/08_nhs_balance_sheet.png)

- **Fixed**: 2024-25 on every visual that is a point in time, GBP millions, TAC sign. The page shows the **sum of the provider accounts**, not the consolidated accounts (the next but one page compares them).
- Six cards: the closing balance of the four blocks of the balance sheet, total assets employed as published and the number of providers with statements. A matrix by block gives, for 2024-25, the closing balance, the opening balance as the file of the year restated it, the closing balance of the year before as that file published it, their difference and the restatement (the values both files hold that differ by GBP 1,000 or more). A column chart gives the restatement of opening net assets by year, one more gives total assets at each year end, a line the providers with statements, and a table the providers that stop reporting with their last year and successor.
- **Tested**: tests 152 (closing balance and providers by year and block), 153 (opening, prior-year closing, difference, restatement), 154 (restatement against `audit.tac_prior_year_summary`), 155 and 156 and 157 (a balance over a span is the last year; a provider that has gone adds nothing to later years); the 6 card figures are in the figures file and equal test 152.
- The matrix is by block because the 40 lines of the balance sheet do not fit a readable table beside the charts; the lines are in the model and in test 158.
- Two column headings of the matrix are renamed with `pbir fields rename` (the display name of the field only): "Opening minus last year's close" (the opening balance of 2024-25 less the closing balance of 2023-24 as that year's file published it) and "Restated, lines in both files" (the restatement). The first is every difference, entries and exits of providers included, the second only the lines that both files hold.

### 9. NHS cash flow

![NHS cash flow](../screenshots/09_nhs_cash_flow.png)

- **Fixed**: 2024-25 in the table, 2019-20 to 2024-25 in the chart and the net-change table; GBP millions, an inflow is positive.
- The table sets, for each of the 22 lines of the derived (indirect) cash flow, the derived amount, the published lines it is compared with and the residual, with the total row; the chart shows the residual by section and year; the second table gives the net change in cash by year (derived, published, balance sheet movement, residual).
- 2024-25 reads: the operating surplus, inventories and public dividend capital tie to the pound (residual 0); the non-cash adjustments the published cash flow adds back (+6,847.7) have no counterpart in the two primary statements, so the operating residual is -6,997 and the investing residual +6,115 (property, plant and equipment +5,847.4). The net change is -729.9 derived against -728.6 published and -729.9 on the balance sheet. The residual is not forced to zero and the page says so.
- **Tested**: tests 159 (22 lines x 6 years), 160 (sections) and 161 (net change); 14 figures in the figures file equal them. The tie of the published cash flow to itself and to the balance sheet is in `audit.tac_cash_flow_tie` and `sql/tests/151`, `152`.

### 10. NHS elimination control

![NHS elimination control](../screenshots/10_nhs_elimination_control.png)

- **Fixed**: 2024-25 on the cards and the keyed values; every year on the gap table and chart; GBP millions, TAC sign.
- Four cards (the gap in operating income, operating expenses, total assets and cash), a table of the six control lines for each of the six years (provider sum, consolidated, gap, gap %), a line chart of the gap as a share of the consolidated figure and the eight values keyed for 2024-25 with their printed and PDF pages. The consolidated figures are **authored** (hand-keyed from the published report); the gap is a difference, never a sum.
- The gap table is longer than its visual and scrolls: the screenshot shows the first 27 of its 36 rows; the figures are in test 162.
- The note under the keyed values is no longer cut off: the table above it is 24 points shorter and the note 24 points taller. The two open questions about the NHS accounts (the 72 provider-years whose published cash change differs from the balance sheet movement, and the cash-flow residual that I read as depreciation) are in [open-questions.md](open-questions.md), questions 6 and 7.
- **Tested**: test 162 (36 cells against the provider lines and the keyed values), 163 (the keyed values stay out of real totals); 8 figures in the figures file equal 162. The keyed values are checked in `sql/tests/156`.

### 11. Pay bridge

![Pay bridge](../screenshots/11_pay_bridge.png)

- **Fixed**: 2025-26 against 2024-25 on the cards, the waterfall and the department table (a visual filter on the year); every month on the two trend charts; every series and month on the coverage table. Amounts are pounds (the model's other pages are GBP thousands), so the cards show billions through the card's own automatic unit and the waterfall millions through its label unit; no `Display Unit` item is involved.
- Five cards (prior paybill £21.23bn, current £23.14bn, change £1.91bn, the tie difference £0.0000 (an identity, shown so that the bridge visibly adds up; it is not a test of the volume) and the 93 department-organisation-month rows left out of the bridge in the year), a native waterfall (prior paybill, volume, rate, mix, entry and exit, and the waterfall's own total bar, which is the current paybill), a table of the bridge by department with the group's own total row (the total row's volume and mix are not the sums of the rows above; see the model page), the full-time equivalent and the average monthly paybill per full-time equivalent by month, and the coverage table of the workforce files with a text box for what is not covered.
- The month axis of the two trend charts is the first day of the month from `Fiscal Period`; the fiscal period is the model's time dimension, so a fiscal year filter would apply. The full-time equivalent line falls at the end because the latest month (October 2026) has the fewest departments with a valid cell (9, against 17 to 19 in the three months before it); it is a change in who has published, not in the workforce.
- The department table and the coverage table scroll (the screenshot shows the first eight and five rows); the figures are in tests 909 and 905.
- **Tested**: tests 910 (cards), 906 (waterfall steps), 902 (group by year, the table's total row), 909 (the departments), 908 (coverage total), 903 and 904 (the trend measures), 901 (the latest three months); 20 figures in the figures file equal them. The waterfall's deltas are small beside the 21bn base, which is why the bars have data labels.
- The page needs the full-scope database (the bridge reads `dw.workforce_month`).

### 12. Forecast accuracy

![Forecast accuracy](../screenshots/12_forecast_accuracy.png)

- **Colours**: one colour for each method on all four charts (blue, vermillion, green and, for the pay line only, purple), set on the visuals; see Contrast below.
- **Fixed**: nothing is a slicer. The three charts at the top read the budget measure totals (a visual filter on `Forecast Line`) on the cells that every method scored (a visual filter on `Scored By Every Method`); the pay-line chart reads the pay line on the cells all four methods scored; the department table reads the department's own forecast. The with and without versions are two charts side by side (all returns, then without the flagged returns), not a bookmark.
- Five cards: the department's WAPE over every year and return with the flagged returns kept in (31.4%) and without them (14.5%), the number of cells that belong to a flagged return (268), the share of the pay-line cells of FY2018-19 to FY2022-23 that have an FTE x cost forecast (21.7%) and the share of the pay line that the workforce paybill is over those cells (13.1%).
- Charts: WAPE by year for the department, my run rate and my seasonal method, all returns and without the flagged returns; the bias without them; the pay line with FTE x cost added, which scores 40% to 45% against 2% to 10% for the department. FY2020-21 is where the two WAPE charts differ most (FCDO R0, keyed in pounds, is a flagged return); the all-returns chart on the common cells does not show it, because R0 has no score from my methods, which is why the department table and test 922 (all cells) do.
- The department table is the department's own forecast on every cell, by department of the current structure, with the coverage of FTE x cost beside it. It scrolls: the screenshot shows two WAPE columns and the first nine departments; the FTE columns are to the right. Its top rows are not departments I would call poor forecasters: the group of the Electoral Commission (a units error in R0 and R1 of FY2019-20), the National Crime Agency (a units error in R1 of FY2021-22) and FCDO (R0 of FY2020-21) are flagged returns, and their WAPE falls to 28.9%, 8.2% and 7.8% without them.
- Two text boxes: the 268 flagged returns are left out of the middle and right charts (the largest are FCDO R0 of FY2020-21 and the Department of Health R1 of FY2018-19), and the FTE x cost caveat, first that its error mostly reflects the workforce paybill being about 13% of the pay line it is scored against, then that the Home Office, Ministry of Justice, Cabinet Office and ONS are not in the workforce source. The comparison by cover band is post hoc and is in the data dictionary, not on the page.
- Every visual that reads the accuracy measures carries a visual filter on `Forecast Line`, because the measures are blank without exactly one line ([model.md](model.md#forecast-accuracy-the-department-against-my-own-methods)).
- **Tested**: tests 921 (the three charts), 925 (the pay-line chart), 928 (the cards) and 929 (the table); 11 figures in `evidence/report/screenshot_figures.csv`.
- The page needs the full-scope database (the forecast returns and the workforce are scope full). The legend of the pay-line chart is cut off at the right in the screenshot (FTE x cost is the fourth entry).

### 13. Allocation and what-if

![Allocation and what-if](../screenshots/13_allocation_and_whatif.png)

- **Fixed**: nothing is a slicer. The cards, the bar chart, the department table and the what-if table carry a visual filter on financial year 2025-26; the year table shows all eight years. GBP thousands.
- **What it is.** My own allocation (authored rule, not a government charge) of a real pool, the Cabinet Office administration budget of departmental expenditure limits, over the departments that publish a workforce, by payroll full-time equivalent ([data-dictionary/allocation.md](data-dictionary/allocation.md)). Five cards: the pool of 2025-26 (GBP 602,847k), the allocated amount (the same), their difference (0.0000, to four decimals), the 20 departments that take part and the 35 live departments with no workforce data.
- **The tie.** The year table shows, for 2018-19 to 2025-26, the pool, the allocated amount, the gap (0.0000 in every year), the rounding adjustment (at most 0.0002, shown, on the department of the largest weight), the departments taking part and the share of the full-time equivalent that departments left out for too few months would have carried (15.6% in 2022-23, 0.0% in 2025-26).
- **The weights.** A bar chart and a table of the 20 departments of 2025-26: months of data, weight and allocated amount (Work and Pensions 23.9%, HM Revenue and Customs 18.3%, Defence 14.7%). The table scrolls: the screenshot cuts the allocated amount off at the right and shows the first nine departments.
- **The what-if (synthetic).** A table of the five invented settings applied to 2025-26: the pay award, the headcount change, the allocated amount if the pool rose by the pay award, what that adds and what the pay award and headcount change add to the annualised paybill. I did not use a slicer: `pbir` cannot set a selection, so all five settings are rows. The base pay award, 3.4%, is the ONS CPI annual rate for 2025; every other value is invented.
- A text box says the rule is authored and the what-if is synthetic. Alt text is on every visual.
- **Tested**: tests 951 (department table), 954 (cards and year table) and 956 (what-if table); 11 figures in `evidence/report/screenshot_figures.csv`.
- The page needs the full-scope database (the pool and the workforce are scope full).

## Design alternatives chosen, and what I dropped

| Wanted | What I did | Why |
|---|---|---|
| Synced slicers, state bookmarks | page and visual filters with fixed values; page buttons | `pbir` cannot author them (`docs/spikes/pbir_coverage.md`) |
| Field parameter switching a visual | fixed measures in fixed visuals | `pbir` cannot author a field parameter on a visual |
| Expanded decomposition tree | no tree: a reconciliation table and ranked bars on the Variance page | a tree opens collapsed and showed one number; no `pbir` command writes the expansion state |
| Page navigator | eleven page buttons on every page that has a header | the navigator lists the two drill-through pages and truncates its labels, and `pbir` cannot set `showHiddenPages`; the cost is 121 more visuals (every page now has 11 more) |
| Synced slicers, bookmarks | not built | report-level and page filters with fixed values, and the page buttons, do the job; no manual Desktop step was taken |
| Department variance and department phased plan | Spending Review group on the Variance and Group detail pages | the plan grain guard: no plan below the group |
| One statement matrix | two matrices | 39 rows do not fit at a readable size |
| Text boxes in a small font | 14 point text boxes | `pbir set` writes a text box's paragraphs as a string; only `pbir add title` and `add subtitle` write valid ones, at 24 and 14 points |
| A 10 point footnote | the title of an empty shape, at 10 points | a text box keeps its 14 points and a shape's own text was not drawn (executive summary, 2026-12-08) |
| One visual calculation on a table | dropped | matrix visual calculations do not render (`docs/spikes/pbir_coverage.md`) and no page needed one |
| Image, map and Q and A visuals | none | out of scope; CI rejects them |
| Tab order | not set | `pbir` cannot set a tab order |
| Mobile layout | **designed, not built** | it cannot be authored with `pbir` and checked without manual steps in Desktop's phone view; the 1280 x 720 pages are the only layout |
| Hover tooltips | two report-page tooltips, on the executive line and the variance bars | `pbir visuals tooltip --type Canvas` with `visualTooltip.section`; the cards are measures that tests 789 and 793 cover |

## What the validators say

On the 15 pages and 294 visuals, `pbir validate UKGroupFinance.Report --qa` (run from `model/`) is valid with 201 advisory warnings and no error (2026-12-10, after the page buttons became text-only tabs): 83 visual-level filters (a card must fix its own year, scenario item or period; a page filter cannot differ between cards on one page), 79 visuals under the recommended size (cards of 192 x 92 pixels on the other pages, the 128 x 56 comparison cards of the executive summary and the 188 x 100 tooltip cards, all on purpose), 14 visuals with more than four fields, 13 text boxes under the height floor for their text, 11 pages with more than fifteen visuals and one for the number of pages. The eleven pages with a header have crossed fifteen visuals because of the eleven page buttons and the current-page bar on each; CI counts data visuals only and keeps the limit at thirty.
`pbir bpa run UKGroupFinance.Report -o json` passes: 0 errors, 190 warnings, 4 information findings, 30 rules, 457 objects. There is no missing-alt-text finding: every visual, the buttons, the bars and the tooltip cards included, carries alt text. The committed list [evidence/report/pbir_bpa.csv](../evidence/report/pbir_bpa.csv) has the 194 findings. I ignored none, and each kind that remains is there for a reason:

| Finding | Count | Why it stays |
|---|---|---|
| `PBIR_HARDCODED_COLOR` (information) | 4 | four charts on the forecast accuracy page carry one hex colour for each method (the theme's own data colours: a series from a legend column does not take them from the theme). The page buttons and the current-page bar carry no hex value: no fill or outline, and the bar's colour is a theme reference |
| `PBIR_VISUAL_LEVEL_FILTERS` | 83 | each card fixes its own year, scenario item or period |
| `PBIR_VISUAL_UNDERSIZED` | 79 | cards of 192 x 92, 128 x 64 and 188 x 100 are chosen to fit six in a row, three under a callout and four on a tooltip |
| `PBIR_TOO_MANY_FIELDS` | 14 | the statement matrices and the control tables |
| `PBIR_TOO_MANY_VISUALS` | 11 | the page buttons and the current-page bar count as visuals |
| `PBIR_TOO_MANY_PAGES` | 1 | fifteen pages, two of them drill-through and two tooltips |
| `PBIR_SHOW_ALL_ITEMS` | 2 | the statement matrices, which need their empty spacer rows |

**Contrast.** `tools/check_contrast.py` computes the WCAG 2.1 contrast ratio of the theme's text colours against the backgrounds they sit on (4.5:1 needed) and of its data and semantic colours against the white background of a visual (3:1 needed), and writes [evidence/report/contrast.csv](../evidence/report/contrast.csv): 27 pairs, 0 fail (**tested**: `uv run --project pipeline python -I tools/check_contrast.py`). Before I changed the theme the same script reported six failures: neutral grey on the page background (4.39), amber (2.25), light blue (2.31), yellow (1.32), the null colour (2.54) and good against bad (1.34, my own criterion of 2:1 so that the two read differently in greyscale). I changed the theme only: amber to #B37400, light blue to a purple #8E5EA2, yellow to an olive #8C7B00, good to #00508A, neutral to #5F6673, null to #7B8494. **The forecast accuracy page.** Its method series were drawn in Desktop's own pastel palette (a pale pink bar was below 3:1). The theme's data colours do not reach a series that comes from a legend column, so I set one colour for each method on the four charts with `pbir set "...dataPoint.series(Forecast Method.Method=<method>).fill"` (`tools/finish_report.sh forecast_colours`): Department #0072B2, Run rate #D55E00, Seasonal #009E73, FTE x cost #8E5EA2, all four already data colours of the theme. The script now also reads those four colours from the page and checks them: 27 pairs, 0 fail, the four at 5.19, 3.87, 3.42 and 4.91 against white (**tested**: `uv run --project pipeline python -I tools/check_contrast.py`, `evidence/report/contrast.csv`). The first attempt took; no second was needed. The cost is four charts with a hex colour on the visual, which the report validator lists as information. The legend of the pay-line chart still cuts FTE x cost off at the right. Text drawn on top of coloured marks was not measured. **The page buttons** (2026-12-10) are text-only, so the script checks their text against the page (#4B5563, 7.56:1; all 125 buttons, the two Back buttons included, take that colour from the theme, and the script stops if a button sets its own) and the current-page bar it reads from every page (#404040, 10.37:1): 29 pairs, 0 fail (**tested**, same command). On the captures the current page's label draws in the same #4B5563 as the others and the bar in #404040 (darkest label pixel and bar pixel read from `screenshots/01`, `09` and `13`).

## Things I could not do or check

- Clicks: the click test above covers navigation, Department detail, Group detail, Back and both tooltips (**tested** by hand, once, on one machine; `click_test.csv`). Observed, not verified: Group detail opened from its tab showed the last group's figures, not the all-groups 637,487.3m and 645,984.2m (those are the sum of the twelve periods of test 794, 2025-26, in millions, equal to test 788; probably a retained drill-through filter). I did not test the four Business and Trade card figures against a DAX test. Group detail always shows 2025-26 in millions of pounds whatever year the Variance page shows; I accept that cost.
- The tooltip pages show their figures only when a point is hovered, and their group and year cards are empty in a capture with no point selected.
- The page buttons in a capture: Desktop draws the button of the page itself as disabled; I took that as evidence that it resolves the page, not as a test of the click.
- The data controls page needs the full-scope database (three of its tables read audit tables that exist only after a full build).
- The report was captured on one machine in one session; the figures file says what I read, and the tests say what the model returns. They agree on all 199 figures.
