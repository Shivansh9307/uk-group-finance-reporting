# Click test

The report's interactions (page buttons, drill-through, Back, hover tooltips) cannot be driven from the command line in this setup, so
[pages.md](pages.md) calls them not verified. This is the list I follow by hand in Power BI Desktop, about ten minutes. The results go
to `evidence/report/click_test.csv`; the Pass/fail column below is left blank until the session is done.

**Before you start.** Open `model/UKGroupFinance.pbip`, wait for the window title to read `UKGroupFinance`, and refresh the data
(`powershell.exe -NoProfile -File tools\run_dax.ps1 -Refresh`). Every visual is empty until that has run. In Desktop a button needs
**Ctrl+click**. Start on the page **Executive summary**. Figures are the ones in
[evidence/report/screenshot_figures.csv](../evidence/report/screenshot_figures.csv), so what you see should equal them; where a step
has no committed figure it says "write down" and I record what you saw, without a verdict on the number.

## A. Page buttons (from Executive summary, Ctrl+click each button in the row under the title)

| # | Page | Action | Expected | Pass/fail |
|---|---|---|---|---|
| 1 | Executive summary | Ctrl+click **P&L** | Page title `UK Group Finance: P&L statement` opens; the P&L button is greyed | |
| 2 | P&L statement | Ctrl+click **Variance** | `UK Group Finance: outturn against plan`; the waterfall shows Outturn 594.45bn and Plan 602.11bn | |
| 3 | Variance | Ctrl+click **Restatements** | `UK Group Finance: restatements`; the card "As at March 2026 release" shows 946.82bn | |
| 4 | Restatements | Ctrl+click **Controls** | `UK Group Finance: data controls` | |
| 5 | Data controls | Ctrl+click **NHS balance** | `NHS providers: balance sheet`; Non-current assets 69,287.1m | |
| 6 | NHS balance sheet | Ctrl+click **NHS cash flow** | `NHS providers: cash flow` | |
| 7 | NHS cash flow | Ctrl+click **NHS control** | `NHS providers: elimination control`; operating income gap 2024-25 shows 267.0m | |
| 8 | NHS elimination control | Ctrl+click **Pay bridge** | `Pay bridge: paybill, volume, rate and mix`; prior paybill 21.23bn | |
| 9 | Pay bridge | Ctrl+click **Forecast** | `Forecast accuracy by method`; cards 31.4%, 14.5%, 268, 21.7%, 13.1%; the bars are blue, vermillion and green (purple on the pay-line chart) | |
| 10 | Forecast accuracy | Ctrl+click **Allocation** | `Allocation and what-if`; the pool card shows 602.847k | |
| 11 | Allocation and what-if | Ctrl+click **Summary** | back on `UK Group Finance: executive summary`; the DEL card shows 637.49bn | |
| 12 | Any page | Look at the row of buttons | The button of the page you are on is greyed, the other ten are not; no drill-through page appears in the row | |

## B. Drill-through to Department detail

| # | Page | Action | Expected | Pass/fail |
|---|---|---|---|---|
| 13 | Executive summary | In the chart "Ten largest departments, 2025-26", right-click the **Department for Education** bar (third from the top) > **Drill through** | **Department detail** is listed; click it | |
| 14 | Department detail | Read the page | Title `Department detail`; "Year to date (period 12)" 155,805.4m (test 790 gives 155,805,364 thousand for Education); the organisation table no longer starts with the DWP's 322,976.9m | |
| 15 | Department detail | Click the **Back** button (top left; Ctrl+click) | Returns to `UK Group Finance: executive summary` | |
| 16 | Executive summary | Right-click the bar of the **Department of Health and Social Care** > Drill through > Department detail | Opens; "Year to date" differs from 155,805.4m (write down the figure) | |
| 17 | Department detail | Ctrl+click **Back** | Returns to the executive summary | |

## C. Drill-through to Group detail, and the Variance page's two buttons

| # | Page | Action | Expected | Pass/fail |
|---|---|---|---|---|
| 18 | Variance | With nothing selected, look at the **Department detail** and **Group detail** buttons (bottom right) | Both are greyed out | |
| 19 | Variance | Click the **Business and Trade** bar in the chart "DEL variance %" (label -23.8%) | The other charts cross-highlight; the **Group detail** button becomes active | |
| 20 | Variance | Ctrl+click **Group detail** | `Group detail: outturn and phased plan` opens for **2025-26** in millions whatever year the Variance page shows, filtered to Business and Trade: the cards show amounts such as `£1,234.5m`, none ends in a percent sign; the chart axis and the table read in millions; the badge reads `Supplementary Estimate 2025-26, Departmental DEL budgets at Estimates group`; the subtitle `GBP millions, always 2025-26, not the Variance year; ...` fits on one line clear of the Back button; Variance % is a percent. There are no committed 2025-26 figures for the group: write down the four cards and the first two table rows | |
| 21 | Group detail | Ctrl+click **Back** | Returns to the Variance page | |
| 22 | Variance | With the bar still selected, look at **Department detail** | Write down whether it is active. I expect it to stay greyed (the page has no department field), which would be correct, not a fault | |
| 23 | Variance | Click an empty part of the chart to clear the selection, then right-click the **Business and Trade** bar > Drill through | **Group detail** is offered (and Department detail is not); click it: it opens as in step 20 (2025-26, millions, no percent signs on the amounts) | |
| 24 | Group detail | Ctrl+click **Back** | Returns to the Variance page | |
| 30 | Group detail | Open Group detail from its tab with no group selected | With no group filter the cards read 637,487.3m (plan basis) and 645,984.2m (phased plan): all groups, 2025-26, year to period 12, in millions (the sum of the twelve periods of test 794, equal to the year of test 788). If Desktop keeps the last drill-through filter for the session the page can still show the last group; note which | |

## D. Hover tooltips

| # | Page | Action | Expected | Pass/fail |
|---|---|---|---|---|
| 25 | Executive summary | Hover the **2025-26** point of the blue line in "Outturn by year" | A tooltip with the year 2025-26, outturn 1,293.64bn and outturn in 2025-26 prices 1,293.64bn | |
| 26 | Executive summary | Hover the **2021-22** point | The tooltip shows 2021-22 (write down both figures: the real-terms one is higher than the nominal one) | |
| 27 | Variance | Hover the **Business and Trade** bar | A tooltip headed Business and Trade, 2024-25, with plan, outturn, variance and a variance % of -23.8%, the label on the bar | |
| 28 | Variance | Hover the **Cabinet Office** bar | The tooltip changes to Cabinet Office; its variance % is -15.0% | |
| 29 | Executive summary | Hover a card, a bar of "Ten largest departments", and the empty page | No tooltip page opens from them | |

## Result of the repeat

After the manual step steps 14, 19, 20, 21, 23 and 24 passed by hand (step 30, the no-group check, showed the Business and Trade figures: observed, not verified). What follows is the reason for the step and how it was done.

## Repeat after the fix (steps 19, 20, 21, 23, 24, and the unit on step 14)

Steps 20 and 23 failed twice. First the page opened empty (the drill-through carried the Variance year, 2024-25, into a page that fixes 2025-26). Then it opened drawn but every amount was unscaled with a percent format. The cause: a drill-through also carries the filter of the visual it starts from, and the Variance page's bar chart has the filter `Comparison` = `Variance %`, which switches off the `Display Unit` scaling (DAX table in [pages.md](pages.md)). `pbir` cannot turn off "Keep all filters" on a page, so it is one manual step in Desktop, then the repeat. With it off Group detail always shows 2025-26 in millions of pounds, whatever year the Variance page shows (the cost of this design).

**The manual step (the user does it once, in the open `t38` Desktop window):**
1. Go to the page **Group detail** (it is hidden: right-click its tab > Unhide, or open it from the tab list).
2. Click an empty part of the page so no visual is selected. In the Visualizations pane, on the Build visual tab, find the **Drill through** section (it lists `Spending Review Group` under "Drill through fields"). Set **Keep all filters** to **Off**. Change nothing else.
3. File > **Save**. Accept any upgrade or format prompt that appears and say so. Then close Desktop and tell me; I review the diff, restore the `$schema` lines Desktop strips, check only that one setting changed, and reopen Desktop for the repeat.

**The repeat** (one session after I reopen): step 14 again, writing down the unit of the year-to-date card; steps 19, 20, 21, 23 and 24 as written above.

## E. After the last step

Tell me for every step: pass, fail, or the number you saw. For a fail, say what appeared instead. Close Desktop without saving (a save
rewrites the report files). I do not fix a failed click in the same change unless it is a one-line binding.
