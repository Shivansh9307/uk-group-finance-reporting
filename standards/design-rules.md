# Design rules for the executive finance page

## Purpose and priority order

These are the rules I build and audit an executive finance page against. The readers are the chief executive, the
finance director and their directors: people who give a page a minute, want the answer first, and act on what is red.
The rules merge five sources. Where they conflict, the higher source wins:

1. accessibility (WCAG 2.2 level AA);
2. IBCS, through my notes in [ibcs.md](ibcs.md);
3. Cole Nussbaumer Knaflic, *Storytelling with Data* (SWD);
4. Stephen Few, *Information Dashboard Design* (Few);
5. Alex Kolokolov and Maxim Zelensky, *Data Visualization with Microsoft Power BI* (O'Reilly, 2024,
   ISBN 978-1-098-15278-9), cited as DVPBI with the chapter. I use it mainly for how to build a rule in Power BI.

Every conflict I settled is in the [conflict log](#conflict-log). The [stress test](#stress-test) checks that the page
still tells the truth when the numbers turn the other way. All wording is mine.

**Source and licence.** Some rules adapt *IBCS Standards Version 2.0* (IBCS Association, 2026) through my notes in
[ibcs.md](ibcs.md), which are under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). This file is
therefore also under CC BY-SA 4.0, not under the repository's MIT licence. Changes: I merged the IBCS rules with the
other four sources, reworded them, and added Power BI build steps and checks. IBCS is a registered trademark of IBCS
Institute.

**How to read a rule.**

- **ID**: three letters for the section, then a number.
- **Sources**: rule numbers in `ibcs.md`, chapters of DVPBI, WCAG success criteria by number, SWD and Few by topic.
- **Change**: **visual-only** (theme, layout, formatting, visual settings) or **model/DAX change** (a measure, format
  string, calculation item, column or table; visual settings usually follow).
- **Check**: a pass/fail test.
- **Evidence labels**: a build step proved in this repository is marked **tested**, with the row of
  [pbir coverage](../docs/spikes/pbir_coverage.md) that proved it. Everything else is **designed**: not run here.
- **Custom visuals**: native visuals come first. A certified AppSource visual is named only as an option and is
  **designed, not run**. AppSource needs a sign-in, which this project does not use. Check the certified badge before
  using one.

**Section counts.** Message and hierarchy 5, Layout and navigation 5, KPI cards 4, Charts 12, Variance and notation 7,
Colour 4, Text and numbers 5, Accessibility 6, Interactivity 4, Governance and maintenance 5. Total 57.

## Rules

### Message and hierarchy

#### MSG-01 Know the reader and the decision before designing

- **Rule**: the page is designed for named readers and the decisions they take from it, written down in
  `standards/stakeholders.md` before any visual is placed.
- **Sources**: SWD (understand the context: who, what, how); Few (clarify what the dashboard is for); IBCS (ibcs.md
  rule 1, which rests on knowing the reader's goal).
- **Why it matters**: a CFO page that answers "are we within our limits, and where not" is a different page from one
  that explains a forecast. Without the decision written down, every figure looks equally important.
- **How to build**: the stakeholder file records audience, decisions, review cadence, variance tolerance and who acts on
  red. The page's key message (MSG-02) and tolerance (VAR-06) are taken from it.
- **Change**: visual-only.
- **Check**: pass if `standards/stakeholders.md` exists, names the decision this page supports, and the page's key
  message answers that decision.

#### MSG-02 Lead with one key message sentence, built from the data

- **Rule**: the page opens with one full sentence, top left above the visuals, that states what the figures show and,
  where it can, why or what to do. It is built by a measure so that it changes with the data.
- **Sources**: IBCS (ibcs.md 1); SWD (the big idea; say the point first); Few (the page must be understood at a glance).
- **Why it matters**: the reader gets the answer in five seconds and uses the rest of the page to check it. A hand-typed
  message goes stale the day the data refreshes.
- **How to build**: a text measure that compares actual with plan, names the direction, the size and the period, and
  takes its words from the status measure (VAR-04, VAR-06). Shown in a one-row table or card with word wrap, in the same
  place on every page. A static text box is acceptable only on a page whose data never changes.
- **Change**: model/DAX change (a text measure).
- **Check**: pass if the sentence is produced by a measure, names a figure, its comparison and the unit, and reads
  correctly in all three states of the stress test.

#### MSG-03 Title describes; the message judges

- **Rule**: the page title says who, what and when (reporting unit; measures and unit; period and scenarios) and holds no
  judgement, which belongs in the key message.
- **Sources**: IBCS (ibcs.md 2); DVPBI (Kolokolov and Zelensky, ch 1 and 3, short titles in business words); SWD prefers a title that states
  the takeaway (conflict log C5).
- **Why it matters**: a page forwarded or printed out of context must still say exactly what it covers. A title that
  says "strong year" mixes evidence with opinion and goes wrong when the numbers turn.
- **How to build**: three short lines in a text box, or a title measure bound through conditional formatting when the
  period follows a slicer (**tested**, rows 10a and 10b). Visual titles carry only what differs between visuals.
- **Change**: visual-only for a fixed title; model/DAX change when the title follows the filters.
- **Check**: pass if the title names unit, measure with its currency unit, period and scenarios, and contains no
  evaluative word (good, strong, poor, concerning and the like).

#### MSG-04 General to specific, on one screen

- **Rule**: everything needed to understand the message fits on one screen without scrolling, arranged from the top left:
  message and title, then KPI cards, then the charts that explain them, then detail.
- **Sources**: IBCS (ibcs.md 30, condense onto one page); Few (exceeding one screen is the first common mistake); DVPBI
  (Kolokolov and Zelensky, ch 10, information levels); SWD (the eye starts top left).
- **Why it matters**: an executive will not scroll or flip pages to compare. If the explanation is below the fold, it is
  not read.
- **How to build**: a 16:9 page (1280×720 or the house size) with zones fixed in a template. Detail that does not serve
  the message goes to a drill-through page (**tested**, rows 6a and 6b).
- **Change**: visual-only.
- **Check**: pass if no visual extends below the page height, no visual scrolls at the house screen size, and the zones
  appear in the order message, cards, explaining charts, detail.

#### MSG-05 Highlight the item the message names

- **Rule**: the bar, row or figure the key message talks about carries the one reserved highlight, and nothing else on the
  page does.
- **Sources**: IBCS (ibcs.md 3); SWD (focus attention with one preattentive cue); Few (ineffective highlighting is a
  common mistake).
- **Why it matters**: the reader's eye goes straight from the sentence to its evidence.
- **How to build**: a flag measure that returns 1 for the item the message names (the same logic as the message
  measure), driving a conditional-format rule on fill or font colour with the highlight colour (**tested**, rows 9b and
  9e). Never highlight by hand: the item changes with the data.
- **Change**: model/DAX change (a flag measure).
- **Check**: pass if exactly one item per page carries the highlight colour, it is the item named in the message, and it
  moves when the stress-test state changes.

### Layout and navigation

#### LAY-01 Lay the page on a module grid

- **Rule**: visuals sit on a grid of equal modules (2×2 or 3×2 below the cards, merged where a visual needs more room),
  with shared heights, titles on one line and edges aligned.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 10); SWD (alignment and white space); Few (poor arrangement is a common mistake).
- **Why it matters**: an aligned page reads as one argument. A ragged one looks unfinished, and the reader's confidence
  in the numbers drops with it.
- **How to build**: `pbir visuals position` and `pbir visuals snap --grid 8`, checked with `pbir validate --qa` for
  overlaps.
- **Change**: visual-only.
- **Check**: pass if all visual edges fall on the grid, visuals in one row share top edge and height, and
  `pbir validate --qa` reports no overlap.

#### LAY-02 Group by space, not by decoration

- **Rule**: related visuals are grouped by proximity and white space. There are no borders, shadows, rounded frames,
  coloured backgrounds behind visuals or cards, background images, logos, 3D effects or animation. Page buttons are
  text-only: their label identifies them, so they need no frame (conflict log C15, withdrawn).
- **Sources**: IBCS (ibcs.md 7); SWD (Gestalt proximity; clutter); Few (useless decoration is a common mistake); DVPBI
  (Kolokolov and Zelensky, ch 8 and 10, overridden on backgrounds, conflict log C10); WCAG 2.2.2 Pause, Stop, Hide (no
  moving content).
- **Why it matters**: decoration spends the reader's attention on nothing and, with shadows and 3D, distorts how long a
  bar looks.
- **How to build**: white canvas and borders and shadows off in the theme (**tested**, rows 10c and 11b); button
  outlines off in the theme's button style. No image visuals.
- **Change**: visual-only.
- **Check**: pass if no visual has a border, shadow or background fill (the current-page bar of LAY-04 is a marker,
  not a background), the canvas is white, and the page holds no image visual or animation.

#### LAY-03 The same header on every page

- **Rule**: every page carries the same header in the same place: title, the basis of the figures (unit, nominal or
  real, year), the data release, and any slicers.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 9 and 10); WCAG 3.2.3 Consistent Navigation and 3.2.4 Consistent Identification; IBCS
  (ibcs.md 2 and 4).
- **Why it matters**: moving between pages, the reader always knows what basis a figure is on and how fresh it is.
- **How to build**: a header group copied page to page (`pbir cp`). Release through a measure (this model has
  `Latest Release in View`).
- **Change**: visual-only.
- **Check**: pass if the header elements sit at the same coordinates on every page and the release label comes from a
  measure.

#### LAY-04 Navigation in a fixed place, usable by everyone

- **Rule**: page buttons sit in the same place and order on every page, show the current page by more than colour alone
  (weight, underline or an indicator), and are at least 24 by 24 pixels.
- **Sources**: WCAG 3.2.3 Consistent Navigation, 1.4.1 Use of Color, 2.5.8 Target Size (Minimum); DVPBI (Kolokolov and Zelensky, ch 10).
- **Why it matters**: a director using a laptop trackpad or a keyboard should not miss a button, and a colour-blind
  reader must still see where they are.
- **How to build**: action buttons with page-navigation actions, copied between pages (`pbir cp`; the
  action target is the page id, not its display name). Text-only buttons; the current page is marked by a bar under
  its button with at least 3:1 contrast against the page, and the button text keeps 4.5:1 (COL-03).
- **Change**: visual-only.
- **Check**: pass if every button is at least 24×24 px, positions match across pages, and the current-page button
  differs from the others in a property other than colour.

#### LAY-05 Hide the filter pane and state the fixed basis

- **Rule**: the filter pane is hidden from readers, and every filter the page fixes (year, unit, plan basis) is stated on
  the page.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 9 and 10); IBCS (ibcs.md 2); WCAG 2.4.6 Headings and Labels.
- **Why it matters**: a hidden filter that changes the numbers without saying so is the fastest way to lose a CFO's
  trust.
- **How to build**: report and page filters set through `pbir add filter`; the fixed values written in the subtitle or
  header. Hide the pane for readers.
- **Change**: visual-only.
- **Check**: pass if every report-level and page-level filter that restricts values is named in the visible header or
  subtitle.

### KPI cards

#### KPI-01 No more than six callouts, in the top row only

- **Rule**: the row under the header holds no more than six callouts, with up to three supporting values each, and
  nothing else. A set of cards that add up to another card is a breakdown and becomes a chart.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 10); Few (choose the few measures that matter); SWD (less is more);
  conflict log C16.
- **Why it matters**: six headline figures can be taken in at once. Ten become a list. Supporting values are read only
  after their callout, so they add context without competing with it.
- **How to build**: the new card for the callout, with its supporting values as single-value cards under it (one
  reference label per card can be written through `pbir`, tested 2026-12-08), placed as one panel by position. Not as a Selection-pane group: `pbir validate` reads a group member's offset as a page position and reports overlaps that are not on the canvas (tested 2026-12-10, `docs/spikes/pbir_group_offsets.md`).
- **Change**: visual-only.
- **Check**: pass if the top row holds six or fewer callouts, no callout has more than three supporting values, no set
  of values adds up to another value in the row, and the row holds no slicer, chart or text other than the cards and
  their panel headings.

#### KPI-02 Every card carries its comparison

- **Rule**: each headline card shows the actual, its reference (plan or prior year), the absolute variance and the
  percentage variance.
- **Sources**: IBCS (ibcs.md 28); Few (inadequate context is a common mistake); DVPBI (Kolokolov and Zelensky, ch 8 and 18); SWD (context
  makes the number mean something).
- **Why it matters**: a spending total tells a CFO nothing until it sits beside the limit it is measured against.
- **How to build**: the new card with several values (**tested**, row 1a). The values come from the comparison
  calculation group (`Scenario Comparison`: Actual, Plan, Variance, Variance % over `Comparison Amount`). A card with
  reference labels is an alternative (**designed**).
- **Change**: model/DAX change where a comparison measure is missing; visual-only where it exists.
- **Check**: pass if every headline actual on the page has its reference and both variances visible without
  interaction.

#### KPI-03 Card text names what and when

- **Rule**: each card's title sits above the value, names the measure, scenario and period ("DEL outturn, YTD to Jun
  2026"), and the value is about twice the size of the title. Supporting values under a callout take their measure,
  scenario and period from the panel heading.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 8); IBCS (ibcs.md 2 and 22); WCAG 2.4.6 Headings and Labels.
- **Why it matters**: a year-to-date figure read as a full-year figure is the classic misreading on a finance page.
- **How to build**: new card title on top, left-aligned, sizes set once in the theme. Period words from the period-label
  measure (VAR-07).
- **Change**: visual-only; model/DAX change if the period label must follow a slicer.
- **Check**: pass if every card title names scenario and period and the title sits above the value. The check applies
  to the panel heading and to the callout's alt text.

#### KPI-04 A bullet graph, not a gauge

- **Rule**: a figure against its target is shown as a bar with a target marker (a bullet graph) or as a card with its
  variance. There are no gauges, speedometers, the default KPI visual or traffic-light icons.
- **Sources**: IBCS (ibcs.md 27); Few (the bullet graph replaces the gauge); DVPBI (Kolokolov and Zelensky, ch 6, 15, 19 and 21 to 24); SWD (avoid
  decorative visuals).
- **Why it matters**: a gauge takes a quarter of the page for one number and hides how far off target it is. The default
  KPI visual shows the last period, not the total.
- **How to build**: native: a bar of actual with the target as a marker (error bars or an overlapping series), deviation
  as the label (**designed**). Optional: a certified bullet-chart visual (**designed, not run**).
- **Change**: visual-only where actual and target measures exist.
- **Check**: pass if the page holds no gauge, KPI visual or traffic-light icon set.

### Charts

#### CHT-01 Choose the chart by the question

- **Rule**: time runs horizontally (columns for up to about twelve periods, a line for more), and comparisons between
  departments or other categories run vertically as bars. A line never joins categories that are not in time order.
- **Sources**: IBCS (ibcs.md 20); DVPBI (Kolokolov and Zelensky, ch 2, 3 and 6, bars keep long category names horizontal); SWD
  (choosing an effective visual); Few (inappropriate display media is a common mistake).
- **Why it matters**: if orientation always means the same thing, the reader knows from the shape whether a chart is a
  trend or a ranking.
- **How to build**: column or line chart on the fiscal period with an explicit ascending sort (**tested** with a caveat,
  row 1d); bar chart sorted by the measure for categories (**tested**, row 10l).
- **Change**: visual-only.
- **Check**: pass if every time axis is horizontal and in time order, every category comparison is a bar chart, and no
  line runs across non-time categories.

#### CHT-02 No pies, gauges or decorative chart types

- **Rule**: the page uses no pie, donut, treemap, funnel, radar, ribbon, word cloud, 3D chart or filled map, and no
  exploration visual (decomposition tree, key influencers and other AI visuals) on the executive page itself.
- **Sources**: IBCS (ibcs.md 27); SWD (avoid pies and 3D); Few (inaccurate encoding is a common mistake); DVPBI
  (Kolokolov and Zelensky, ch 2, 4, 5, 6, 19 and 21 to 24; its allowance for small pies is overridden, conflict log C8).
- **Why it matters**: angles and areas cannot be compared accurately, so the reader guesses at the very figures the page
  exists to show.
- **How to build**: shares as sorted bars or one stacked bar; flows as a waterfall (CHT-03); exploration visuals, if
  wanted, on a drill-through page.
- **Change**: visual-only.
- **Check**: pass if no visual on the page is of a listed type (checked from each visual's `visualType`).

#### CHT-03 Bridge plan to actual with a zero-based waterfall

- **Rule**: the movement from plan (or prior year) to actual is a waterfall that starts at zero, begins with the
  reference and ends with the actual, with drivers coloured by business impact and small drivers grouped into "Other".
- **Sources**: IBCS (ibcs.md 29); DVPBI (Kolokolov and Zelensky, ch 14; its non-zero axis is overridden, conflict log C9); Few (show
  causes).
- **Why it matters**: the CFO sees which drivers moved the result and by how much, and that they add up.
- **How to build**: native waterfall with Scenario as category and driver as breakdown (**tested**, row 2), axis start
  0, the breakdown's maximum count set so "Other" holds only what it should. The native visual orders drivers by size; a
  logical order needs reshaped data or a certified waterfall visual (**designed, not run**).
- **Change**: model/DAX change where a scenario-aware measure is missing.
- **Check**: pass if the axis starts at zero, the first and last bars are the reference and the actual, and the steps sum
  to the difference (checked by DAX).

#### CHT-04 Label the data, drop the axis, integrate the legend

- **Rule**: bars, columns and waterfalls carry data labels, with value axis, gridlines and axis titles off. Legends sit in
  the chart (series named at the line end or in the title). Dense series label only significant points.
- **Sources**: IBCS (ibcs.md 9, 13 and 21); DVPBI (Kolokolov and Zelensky, ch 1 and 3); SWD (declutter); Few (data-ink).
- **Why it matters**: the executive wants the number, not an estimate from a scale, and should not have to decode a
  legend.
- **How to build**: labels on, value axis and gridlines off in the theme defaults. Legend off. For dense lines, a label
  measure that returns only the last, highest and lowest points (**designed**).
- **Change**: visual-only; model/DAX change for a selective label measure.
- **Check**: pass if every bar, column and waterfall chart shows data labels and no value axis or gridlines, and no
  chart has a separate legend box.

#### CHT-05 Zero-based linear axes, one axis per chart

- **Rule**: every value axis that is shown starts at zero and is linear. There are no broken bars, logarithmic scales or
  secondary axes.
- **Sources**: IBCS (ibcs.md 23); SWD (avoid dual axes); DVPBI (Kolokolov and Zelensky, ch 6; zoomed and secondary axes overridden,
  conflict log C9 and C12).
- **Why it matters**: a cut axis makes a 2% overspend look like a doubling, and the picture then disagrees with the
  label beside it.
- **How to build**: axis start set to 0 explicitly on line charts (their default is not zero). A second unit gets its own
  chart aligned on the same category axis.
- **Change**: visual-only.
- **Check**: pass if every value axis has start 0 (or is hidden on a zero-based bar chart), and no visual uses a secondary
  axis or log scale.

#### CHT-06 Same unit, same scale

- **Rule**: charts of the same unit on one page share one scale, including small multiples and a variance tier against
  its base chart. Sparklines are indexed or share one scale.
- **Sources**: IBCS (ibcs.md 24 and 30); Few (sparklines; conflict log C7).
- **Why it matters**: equal-looking bars on two scales stand for different amounts, and the reader compares the wrong
  things.
- **How to build**: small multiples share an axis by default (**tested**, row 10m). For separate visuals, bind axis
  minimum and maximum (fx) to one shared-range measure (**designed**).
- **Change**: visual-only for small multiples; model/DAX change for a shared-range measure.
- **Check**: pass if every pair of charts with the same unit shows the same axis range (read from settings or bound
  measure).

#### CHT-07 Categories that add up: sorted, Top N then Other

- **Rule**: categories on one level do not overlap and add up to the total. They are sorted by the measure, and when only
  the largest fit, the rest are grouped into "Other", placed last.
- **Sources**: IBCS (ibcs.md 5); DVPBI (Kolokolov and Zelensky, ch 2, 4, 5 and 7); Few (meaningful arrangement).
- **Why it matters**: if the bars do not add up to the headline total, the page contradicts itself.
- **How to build**: a native Top N filter (**tested**, row 10k) drops the rest, so a true remainder needs a category table
  with the N names plus "Other" and a measure that gives "Other" the total less the top N (**designed**).
- **Change**: model/DAX change (category table and measure).
- **Check**: pass if the categories shown sum to the page's total (DAX check) and "Other", when present, is last.

#### CHT-08 At most four lines on one chart

- **Rule**: a line chart has at most three or four lines. More series become small multiples.
- **Sources**: IBCS (ibcs.md 30); DVPBI (Kolokolov and Zelensky, ch 6); SWD (avoid spaghetti).
- **Why it matters**: crossing lines turn a trend into a puzzle.
- **How to build**: small multiples by the category (**tested**, row 10m).
- **Change**: visual-only.
- **Check**: pass if no line chart draws more than four series.

#### CHT-09 Cap and mark outliers

- **Rule**: an extreme, immaterial value (a large percentage on a tiny base) is capped at the edge of the scale and marked
  as cut, with its true value in the label.
- **Sources**: IBCS (ibcs.md 25).
- **Why it matters**: one +400% on a negligible line flattens every material variance on the chart.
- **How to build**: a capped measure for the bar, an outlier flag measure for a marker or colour rule, and the true value
  as the label (**designed**).
- **Change**: model/DAX change.
- **Check**: pass if no single value sets an axis range more than three times the next largest without an outlier
  marker.

#### CHT-10 Real terms beside nominal on long series

- **Rule**: a money series over several years shows real terms beside nominal, or says which it is, with the price base
  in the title.
- **Sources**: IBCS (ibcs.md 26).
- **Why it matters**: across eight years, inflation alone looks like spending growth.
- **How to build**: the real-terms measure (this model has `Outturn (real terms)`, on the `Deflator` table) as a second
  series, price year in the title.
- **Change**: model/DAX change where no deflated measure exists; visual-only here.
- **Check**: pass if every series of five or more years of money states nominal or real terms and the price base.

#### CHT-11 Tables that read like statements

- **Rule**: tables right-align figures and their headers, use no vertical lines, put children above their subtotal and
  subtotals above the total, set totals in bold, and are sorted by a measure unless the order is a statement order.
- **Sources**: IBCS (ibcs.md 6 and 10); DVPBI (Kolokolov and Zelensky, ch 7); Few (tables for precise values); WCAG 1.3.1 Info and
  Relationships (header rows).
- **Why it matters**: a finance director reads a table down the column. Alignment by place value and a visible
  calculation scheme let them do that.
- **How to build**: Minimal style, vertical grid off, right alignment, fixed widths; statement matrices on a statement-line
  dimension with sort order (**tested** with a caveat, row 1g).
- **Change**: visual-only; model/DAX change for a statement-line table.
- **Check**: pass if number columns and their headers are right-aligned, there are no vertical grid lines, totals sit
  below their parts, and the sort is a measure or a defined statement order.

#### CHT-12 Conditional formatting sparingly

- **Rule**: at most two columns per table carry conditional formatting, each with one rule, in colours light enough that
  the number stays readable.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 7); Few (misuse of colour is a common mistake); SWD (focus attention); WCAG 1.4.3
  Contrast (Minimum).
- **Why it matters**: when everything is coloured, nothing stands out.
- **How to build**: data bars in a light colour (**tested**, row 9c); a background scale with light end colours
  (**tested**, row 9a); font colour from the status measure (**tested**, row 9e).
- **Change**: visual-only.
- **Check**: pass if no table formats more than two columns, no column carries more than one rule, and text on any
  formatted background keeps 4.5:1 contrast.

### Variance and notation

#### VAR-01 Scenario notation, within contrast limits

- **Rule**: actual is solid dark grey, prior year solid mid grey, plan outlined, forecast hatched. Every fill and outline
  keeps 3:1 contrast against the white background.
- **Sources**: IBCS (ibcs.md 15); WCAG 1.4.11 Non-text Contrast (conflict log C6).
- **Why it matters**: the reader tells measured from planned figures before reading a label, which is the core of the
  notation.
- **How to build**: AC and PY as series colours in the theme. A candidate pair is AC #404040 (10.37:1 on white) and PY
  #8C8C8C (3.36:1), 3.08:1 apart, computed with the WCAG relative-luminance formula (**designed**: confirm when the theme
  is built). Plan outlined is partial in native visuals (a marker or error bar over the actual, **designed**). Forecast
  hatching is not native: Power BI has no pattern fill, so it needs an SVG measure or a certified IBCS visual
  (**designed, not run**).
- **Change**: visual-only for solid fills; model/DAX change for SVG outlines or hatching.
- **Check**: pass if each scenario has one consistent encoding across the page and every scenario colour measures at
  least 3:1 against white.

#### VAR-02 Scenario codes, in a fixed order

- **Rule**: comparisons are labelled by scenario (AC, PY, PL, FC), not by year, with the year stated once in the title,
  and scenarios appear in a fixed order (prior year before actual; plan, forecast, actual for one year).
- **Sources**: IBCS (ibcs.md 16); SWD (consistent, plain labels).
- **Why it matters**: "AC and PL" says which is the result and which is the yardstick; "2025-26 and 2025-26" does not.
- **How to build**: calculation-item names and ordinals, or display names per visual. This model's items are named
  Actual, Plan, Variance (renaming them is a model change, and tests refer to them).
- **Change**: model/DAX change to rename items; visual-only to relabel per visual.
- **Check**: pass if every scenario label on the page uses the codes or the agreed full words consistently, and the order
  matches the rule.

#### VAR-03 Variance names and signs

- **Rule**: absolute variances are named by their reference (ΔPL, ΔPY), relative ones with a % (ΔPL%), positive
  variances always carry "+", and variances of percentages are shown in percentage points.
- **Sources**: IBCS (ibcs.md 17); WCAG 1.4.1 Use of Color (the sign carries meaning without colour).
- **Why it matters**: "+13" can only be a variance; "13" could be anything. The sign also tells a colour-blind reader
  the direction.
- **How to build**: format strings with an explicit sign on variance measures and calculation items, for example
  `+#,0.0;-#,0.0;0.0` and `+0.0%;-0.0%;0.0%`.
- **Change**: model/DAX change (format strings).
- **Check**: pass if every positive variance on the page shows "+" and every variance column or label names its
  reference.
- **Amended 2026-12-11 (C19)**: in the headline sentence (MSG-02) a direction word replaces the sign: "£8.5bn (1.3%)
  under plan", "£3.2bn (2.0%) over its phased plan". The word comes from the status measure (VAR-04), so it says the
  judgement the sign leaves to the reader. Only an on-plan clause keeps its signs ("on plan (+£1.3bn, +0.2%)"), because
  it has no direction word. Cards, tables and chart labels keep the signs. The check for the sentence is that each
  direction word matches the status word on its card.

#### VAR-04 Favourable or adverse by business impact

- **Rule**: a variance is judged favourable or adverse by its effect, not its sign: spending under its limit is
  favourable, income under plan is adverse. The judgement comes from a measure.
- **Sources**: IBCS (ibcs.md 18); DVPBI (Kolokolov and Zelensky, ch 8 and 10); Few (alerts must mean something).
- **Why it matters**: colouring by sign paints an underspend red, the opposite of the message.
- **How to build**: a sentiment measure returning 1, 0 or -1, used by colour and wording rules (**tested**: rules, row 9b;
  colour by measure, row 9e). This model has the `Favourable/Adverse` item of `Scenario Comparison` (spending positive,
  so actual less plan below zero is favourable).
- **Change**: model/DAX change.
- **Check**: pass if every coloured variance takes its colour from the sentiment measure and an underspend on a spending
  line shows as favourable.

#### VAR-05 Relative variances as pins, with a guard

- **Rule**: percentage variances by category are drawn as thin bars (pins) coloured by impact, and a percentage whose
  reference is zero or of the opposite sign shows N/A.
- **Sources**: IBCS (ibcs.md 19).
- **Why it matters**: thin pins keep percentages visually apart from amounts, and the guard stops a meaningless -200%
  from leading the page.
- **How to build**: a bar chart with a wide category gap and sentiment colour (**designed**); pin heads are not native
  (SVG measure or certified IBCS visual, **designed, not run**). The guard returns BLANK in the measure, with "N/A" shown
  in tables.
- **Change**: model/DAX change (guarded percentage measure).
- **Check**: pass if the percentage measure returns BLANK when the reference is zero or of the opposite sign, and
  percentage variances are drawn thinner than amounts.

#### VAR-06 A tolerance band: favourable, on plan, adverse

- **Rule**: a variance inside the tolerance agreed in `standards/stakeholders.md` is "on plan" and shown neutral; only
  variances beyond it are favourable or adverse.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 7, business thresholds); IBCS (ibcs.md 18, neutral variance; conflict log C13); Few
  (exceptions should stand out).
- **Why it matters**: an executive acts on red. A 0.1% overspend coloured like a 10% one wastes a meeting.
- **How to build**: tolerance as a parameter value or a small table (one place), and a three-state status measure that
  the colour, word and highlight measures all use. This model's `Favourable/Adverse` returns 0 only on exact equality,
  so the band is a model change.
- **Change**: model/DAX change.
- **Check**: pass if the tolerance lives in one model object, the status measure returns the neutral state within it, and
  the stress-test state S3 shows "on plan" everywhere.
- **Amended 2026-12-11 (review of the model items)**: the status is decided on the variance rounded to 0.1%, the precision
  the page shows, so a variance shown as 0.5% is always on plan whatever its unrounded value. The forecasting risk of
  `standards/stakeholders.md` is a fourth state of the same status code (2: under plan beyond the risk threshold), so the
  status function is the only reader of both thresholds and no word or sentence tests a figure or a text for it. The
  status words are direction words (Under plan, On plan, Over plan, Under plan: forecasting risk), as in the headline
  (C19).

#### VAR-07 Period notation in words

- **Rule**: every figure says its period in plain words ("YTD to Jun 2026", "full year 2025-26", "rolling 12 months"),
  with the fiscal year start (April) stated once on the page.
- **Sources**: IBCS (ibcs.md 22, adapted: words instead of its underscore and tilde marks); SWD (plain language).
- **Why it matters**: a year-to-date outturn read against an annual plan is the most common finance misreading.
- **How to build**: a period-label measure built from the selected fiscal period and the time calculation (this model has
  `Fiscal Period` and the `Time Intelligence` calculation group), used in card and visual titles.
- **Change**: model/DAX change (period-label measure).
- **Check**: pass if every card and chart title names its period and no year-to-date figure appears without the words
  "YTD" or "year to date".

### Colour

#### COL-01 Grey for data; colour only for meaning

- **Rule**: ordinary data is drawn in greys; colour is kept for impact (favourable, adverse) and for the one reserved
  highlight; no colour is used for decoration or brand.
- **Sources**: IBCS (ibcs.md 8); SWD (start grey, add colour to focus); Few (muted colours, sparing emphasis); DVPBI
  (Kolokolov and Zelensky, ch 10; brand colours overridden, conflict log C10).
- **Why it matters**: if colour means something everywhere it is used, the reader trusts it at a glance.
- **How to build**: theme data colours from dark to mid grey; sentiment and highlight colours defined in the theme but
  applied only by conditional formatting. Candidate highlight #1F5FBF (6.09:1 on white, computed).
- **Change**: visual-only.
- **Check**: pass if every non-grey colour on the page is either a sentiment colour driven by the status measure or the
  highlight on the message item.

#### COL-02 A sentiment palette that works without hue

- **Rule**: favourable and adverse colours differ clearly in lightness as well as hue, and their meaning never rests on
  colour alone (see ACC-02).
- **Sources**: WCAG 1.4.1 Use of Color; IBCS (ibcs.md 18, bright favourable, dark adverse, blue-green allowed); Few
  (colour-blind readers); DVPBI (Kolokolov and Zelensky, ch 8 and 10, overridden on pure red and green, conflict log C1).
- **Why it matters**: about one man in twelve has a red-green deficiency. Board members are not exempt.
- **How to build**: for bars and markers, a candidate pair is favourable #1B9E77 (3.39:1 on white) and adverse #B2182B
  (6.87:1), 2.03:1 apart. For variance text, which needs 4.5:1, a darker favourable #0F7A5C (5.30:1) with the same red;
  that text pair is close in lightness (1.29:1), so the sign and the word carry the meaning. On plan uses #767676
  (4.54:1). All ratios computed with the WCAG relative-luminance formula (**designed**: confirm in the theme and in a
  colour-blindness simulator).
- **Change**: visual-only (theme), with the colour chosen by the status measure.
- **Check**: pass if favourable and adverse fills are at least 2:1 apart in contrast (my house threshold) and every
  coloured status also shows a sign or a word.

#### COL-03 Contrast for text and graphics

- **Rule**: text keeps 4.5:1 contrast against its background (3:1 for large text, 18 pt or 14 pt bold), and bars,
  markers, outlines and focus indicators keep 3:1.
- **Sources**: WCAG 1.4.3 Contrast (Minimum), 1.4.11 Non-text Contrast.
- **Why it matters**: pale grey labels on a projector in a board room disappear.
- **How to build**: text near-black (candidate #252423, 15.49:1); check every theme colour and every conditional-format
  colour with a contrast checker.
- **Change**: visual-only.
- **Check**: pass if every text colour and graphic colour used on the page meets its threshold against the background it
  sits on.

#### COL-04 One theme, one colour per meaning

- **Rule**: one saved theme holds all colours; the same measure or scenario has the same colour on every visual; visuals
  take their colours from the theme or from the status colour measures (GOV-01), never from hex values typed into a
  visual.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 10); Few (consistency); IBCS (ibcs.md 15).
- **Why it matters**: when "actual" is dark grey in one chart and blue in the next, the reader stops to check.
- **How to build**: theme JSON applied through `pbir` (**tested**, row 11b). `pbir bpa` has a rule for visuals with
  hard-coded colours that bypass the theme (seen in `pbir bpa rules list`; not yet run against this rule set).
- **Change**: visual-only.
- **Check**: pass if `pbir bpa` reports no hard-coded colour finding and each measure has one colour across the page.

### Text and numbers

#### TXT-01 Short numbers that survive filtering

- **Rule**: at most three significant digits in chart labels, four in cards and tables. The page keeps one unit
  throughout; where a value needs an extra digit to stay in that unit, keep the unit. The unit is stated once in a title
  or header, and still reads after the reader filters.
- **Sources**: IBCS (ibcs.md 12, against ibcs.md 14 on one unit; conflict log C17); DVPBI (Kolokolov and Zelensky, ch 3 and 8); Few
  (excessive precision is a common mistake).
- **Why it matters**: a figure printed to the last pound (an illustrative £1,234,567,000) says nothing that "£1.2bn"
  does not, and a filtered card showing "0.0bn" says nothing at all.
- **How to build**: display units per visual or per column, or the `Display Unit` calculation group (£k, £m, £bn). Never
  `,,` formats: Desktop prints the unscaled number (**tested**, row 1i).
- **Change**: visual-only; model/DAX change for a unit switch across visuals.
- **Check**: pass if no chart label has more than three significant digits and no card or table value more than four,
  except where the extra digit keeps the page's one unit; every visual states its unit once; and no figure reads 0.0
  under the common filters.

#### TXT-02 One glossary, one format each

- **Rule**: each term and abbreviation (DEL, AME, outturn) means one thing across the report, and negatives, dates and
  financial years each have one format (for example -1.2, 2026-03-31, 2025-26).
- **Sources**: IBCS (ibcs.md 14); Few (consistency).
- **Why it matters**: a term that drifts between pages makes the reader wonder whether the figure changed meaning.
- **How to build**: descriptions on measures and columns, one format string per measure family, a glossary in the docs.
- **Change**: model/DAX change (format strings, descriptions).
- **Check**: pass if all measures of a family share one format string and every abbreviation on the page is defined in
  the glossary or a footnote.

#### TXT-03 No redundant words

- **Rule**: labels drop "Sum of", "Total of", "Analysis" and any word repeated on every label.
- **Sources**: IBCS (ibcs.md 11); DVPBI (Kolokolov and Zelensky, ch 1, 3 and 7); SWD (declutter).
- **Why it matters**: repeated words push the part that differs out of view.
- **How to build**: field display names per visual (`pbir fields rename`) or short measure names.
- **Change**: visual-only.
- **Check**: pass if no label on the page contains "Sum of", "Count of", "Average of" or a word repeated in every
  category label.

#### TXT-04 One font, a clear size hierarchy

- **Rule**: one sans-serif font, with size and weight used only for hierarchy (message, title, value, label), bold only
  for totals and titles, and my house minimums of 10 pt for text and 9 pt for data labels.
- **Sources**: IBCS (ibcs.md 8 and 30); DVPBI (Kolokolov and Zelensky, ch 1, 3, 8 and 10; its 12 pt labels overridden, conflict log C11); SWD
  (visual hierarchy). The minimums are my decision, not a WCAG requirement.
- **Why it matters**: when size means importance, the reader's eye moves in the order the page intends.
- **How to build**: Segoe UI in the theme's text classes, sizes set there, responsive mode off where sizes must hold.
- **Change**: visual-only.
- **Check**: pass if one font family is used and no text on the page is below the house minimums.

#### TXT-05 Sources, release and footnotes on the page

- **Rule**: the page names its source, the data release and its as-of date, and explains adjustments and abbreviations
  in footnotes.
- **Sources**: IBCS (ibcs.md 4); Few (context); SWD (credibility).
- **Why it matters**: published figures are revised. A CFO quoting the page needs to know which release it came from.
- **How to build**: a footnote text box at the bottom; the release from a measure (`Latest Release in View`).
- **Change**: visual-only.
- **Check**: pass if the source and release are visible on the page and the release text comes from a measure.

### Accessibility

#### ACC-01 Alt text on every data visual

- **Rule**: every data visual has alt text that says what it shows and its main finding, and decorative shapes have none.
- **Sources**: WCAG 1.1.1 Non-text Content.
- **Why it matters**: a director using a screen reader gets the same message as everyone else.
- **How to build**: `pbir visuals general <visual> --altText "..."` (**tested**, row 12a). Desktop also offers a
  measure-driven alt text option, which would keep the finding current (not tested here).
- **Change**: visual-only; model/DAX change for measure-driven alt text.
- **Check**: pass if `pbir bpa` reports no missing alt text on a data visual.

#### ACC-02 Never colour alone

- **Rule**: every status shown by colour is also shown by a word, a sign or an icon shape.
- **Sources**: WCAG 1.4.1 Use of Color; IBCS (ibcs.md 17); conflict log C1.
- **Why it matters**: a printout in black and white, a projector washing out colours, or a colour-blind reader must all
  get the same message.
- **How to build**: status words from the status measure beside the variance, explicit signs (VAR-03); icon sets with
  distinct shapes where icons are used (**tested**, row 9d).
- **Change**: model/DAX change where the status word measure is missing.
- **Check**: pass if, with colour removed (greyscale screenshot), every status on the page can still be read.

#### ACC-03 Tab order follows the reading order

- **Rule**: keyboard focus moves through the page in the order it is read (message, cards, charts, detail), and
  decorative shapes and text boxes are left out of the tab order.
- **Sources**: WCAG 2.4.3 Focus Order, 1.3.2 Meaningful Sequence.
- **Why it matters**: a keyboard or screen-reader user otherwise meets the detail table before the headline.
- **How to build**: the Selection pane in Desktop. `pbir` cannot set tab order (**tested**, row 12b), so this is a recorded
  manual step followed by Save and a diff review.
- **Change**: visual-only.
- **Check**: pass if tabbing through the page in Desktop visits visuals in reading order and skips decoration.

#### ACC-04 No figure only on hover

- **Rule**: everything the reader needs is visible on the page or reachable by keyboard; tooltips only repeat or extend
  it.
- **Sources**: WCAG 2.1.1 Keyboard, 1.4.13 Content on Hover or Focus; conflict log C4.
- **Why it matters**: hover is unavailable to keyboard users and unreliable on touch screens. Power BI's conformance of
  tooltips to 1.4.13 is not something I have verified.
- **How to build**: put every figure the message depends on in a card, label or table. Report-page tooltips may add
  breakdowns (**tested** with a caveat, row 7).
- **Change**: visual-only.
- **Check**: pass if, for every tooltip on the page, each figure it shows also appears on the page or in a show-as-table
  view of the visual.

#### ACC-05 Focus stays visible

- **Rule**: no shape, text box or visual overlaps an interactive visual or button, so the focus outline is never hidden.
- **Sources**: WCAG 2.4.11 Focus Not Obscured (Minimum), 2.4.7 Focus Visible.
- **Why it matters**: a keyboard user who cannot see where focus is cannot use the page.
- **How to build**: grid layout without overlaps (LAY-01); no background rectangles behind visuals (LAY-02).
- **Change**: visual-only.
- **Check**: pass if `pbir validate --qa` reports no overlap involving an interactive visual or button.

#### ACC-06 Every chart's figures are also available as a table

- **Rule**: the figures behind every chart can be read as a table, either through Power BI's show-as-table view or a table
  on the page or a drill-through page.
- **Sources**: WCAG 1.3.1 Info and Relationships, 1.1.1 Non-text Content; Few (tables for precise values).
- **Why it matters**: a screen-reader user and an auditor both need the numbers, not the shape.
- **How to build**: keep data-point shapes simple enough for show-as-table (built into Power BI; behaviour not tested
  here), or add the table on a drill-through page (**tested**, rows 6a and 6b).
- **Change**: visual-only.
- **Check**: pass if every chart on the page either supports show-as-table with readable column names or has a matching
  table one click away.

### Interactivity

#### INT-01 The default state answers the question

- **Rule**: with no click, slicer change or drill, the page shows the headline answer for the agreed period and basis.
- **Sources**: SWD (explanatory, not exploratory, displays); Few (at a glance); IBCS (ibcs.md 1).
- **Why it matters**: most executives never click. The page they open is the page they read.
- **How to build**: default slicer values and page filters set to the reporting period; the message measure (MSG-02)
  reads the default context.
- **Change**: visual-only.
- **Check**: pass if, opened fresh, the page shows the reporting period's figures and a correct key message without
  interaction.

#### INT-02 Interactions set on purpose

- **Rule**: every visual-to-visual interaction is chosen (filter, highlight or none), and the headline cards do not
  change when the reader clicks a chart they should not affect.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 3, 9 and 10).
- **Why it matters**: a click that quietly changes a headline card produces a wrong number in someone's notes.
- **How to build**: `pbir pages interactions` (**tested** in files, row 15a; click behaviour not tested).
- **Change**: visual-only.
- **Check**: pass if every source-target pair on the page has an explicit interaction setting and clicks on charts leave
  the headline cards unchanged where the design says they should.

#### INT-03 Few slicers, in the header, reflected in the title

- **Rule**: slicers are few, sit in the header, use the style that suits the data (single choice for period), and the
  title or subtitle shows the current selection.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 9 and 10); IBCS (ibcs.md 2); WCAG 3.2.3 Consistent Navigation.
- **Why it matters**: a screenshot of the page must say which year and basis it shows, whatever the slicer was set to.
- **How to build**: dropdown or tile slicers (**tested**, rows 4a and 4b; fiscal-year tiles per row 4c); a title measure
  reading the selection (**tested**, row 10b).
- **Change**: model/DAX change for the title measure; otherwise visual-only.
- **Check**: pass if the page has at most three slicers, all in the header, and the title text changes with the period
  selection.

#### INT-04 Tooltips and drill-through add, never replace

- **Rule**: tooltips and drill-through pages give breakdowns of what the page already shows, and every drill-through page
  has a Back button and states the filter it received.
- **Sources**: Few (details on demand); DVPBI (Kolokolov and Zelensky, ch 3); WCAG 1.4.13 (conflict log C4).
- **Why it matters**: the executive page must stand on its own; detail is there for the director who asks the next
  question.
- **How to build**: drill-through pages and Back buttons (**tested**, rows 6a and 6b); report-page tooltips (**tested**
  with a caveat, row 7).
- **Change**: visual-only.
- **Check**: pass if each drill-through page has a Back button and a subtitle naming its received filter, and ACC-04
  passes.

### Governance and maintenance

#### GOV-01 Status colour and wording come from measures

- **Rule**: every status colour, status word and threshold is produced by a measure in the model, with thresholds held in
  one place; no visual carries a hand-typed status or a fixed colour rule on raw values.
- **Sources**: IBCS (ibcs.md 18); DVPBI (Kolokolov and Zelensky, ch 7); Few (consistency).
- **Why it matters**: when the tolerance changes, it changes once and every page follows; nothing goes stale.
- **How to build**: a status measure (VAR-06); colour measures that return the theme's hex codes for each state, the
  codes written once in the model; word measures; conditional formatting bound to them (**tested**, row 9e).
- **Change**: model/DAX change.
- **Check**: pass if every conditional-format rule on the page refers to a status or colour measure, and no text box
  contains a status word.

#### GOV-02 Headline figures match the tested baseline

- **Rule**: the page's headline figures equal the outputs of their DAX tests before and after any change.
- **Sources**: project practice (tests in `tests/dax`, expected files built independently from SQL).
- **Why it matters**: a redesign that moves a number by accident is worse than no redesign.
- **How to build**: run the page's tests with `tools/run_dax.ps1` before and after, and compare with `ukfr dax-compare`.
- **Change**: visual-only.
- **Check**: pass if the before and after outputs are identical and `ukfr dax-compare` passes.

#### GOV-03 Pass the stress test and the filter check

- **Rule**: before release, the page passes the [stress test](#stress-test) and is checked under its common filter
  combinations.
- **Sources**: DVPBI (Kolokolov and Zelensky, ch 3); SWD (test the story); Few.
- **Why it matters**: a page designed on a good year must not lie in a bad one.
- **How to build**: the stress-test checklist below; screenshots of each state with `pbir desktop screenshot`.
- **Change**: visual-only.
- **Check**: pass if every stress-test item passes in all three states.

#### GOV-04 Validators pass and the audit is recorded

- **Rule**: `pbir validate` and `pbir bpa` pass on the report, the theme and page template are versioned with it, and
  each audit against these rules is saved in `docs/audits/`.
- **Sources**: project practice; WCAG (testing the accessibility rules above).
- **Why it matters**: rules no one checks decay with each change.
- **How to build**: run the validators; record rule-by-rule results with evidence in
  `docs/audits/<page>-<date>.md`; include the high-contrast and keyboard checks of the accessibility rules.
- **Change**: visual-only.
- **Check**: pass if both validators report no errors and an audit file dated after the last page change exists.

#### GOV-05 An owner and a review date

- **Rule**: `standards/stakeholders.md` names the page owner and a review date, and the page is re-audited when its
  design, its measures or its readers change.
- **Sources**: Few (dashboards serve a defined purpose); SWD (know the audience).
- **Why it matters**: readers, tolerances and decisions change; a page that does not follow them answers last year's
  question.
- **How to build**: owner and review date fields in the stakeholder file.
- **Change**: visual-only.
- **Check**: pass if the file names an owner and a review date that has not passed.

## Conflict log

**C1. Red and green variances against colour-blind access.**
- Sources: IBCS (ibcs.md 18) and DVPBI (Kolokolov and Zelensky, ch 8 and 10) against WCAG 1.4.1 and 1.4.11, with Few.
- What each says: IBCS colours favourable green and adverse red, and allows a blue-green, with bright favourable and
  dark adverse. DVPBI insists on strict red and green. WCAG forbids colour as the only carrier of meaning and asks for
  3:1 contrast on graphics. Few warns that red and green fail for many men.
- Winner: WCAG, then IBCS.
- Final rule: COL-02, ACC-02 and VAR-03. A blue-green and a dark red that differ in lightness (bars 2.03:1 apart, each at
  least 3:1 on white), and every status also carries a sign and a word.
- What is lost: the instant pop of pure red and green, and a little space on each card for the word. For small text the
  green must darken to reach 4.5:1, which brings it close in lightness to the red, so text relies on the sign and word.

**C2. IBCS density against Storytelling with Data minimalism.**
- Sources: IBCS (ibcs.md 30, condense) against SWD (declutter, one point per visual), with Few (one screen).
- What each says: IBCS wants all information needed to understand the situation on one page, with multi-tier charts
  and small multiples. SWD strips every element that does not serve the single point.
- Winner: IBCS on what the page holds; SWD inside each visual.
- Final rule: MSG-04, LAY-02, CHT-04 and INT-04. Everything the message needs stays on one screen, each visual is
  stripped of axes, gridlines, borders and legends, and anything not needed for the message goes to a drill-through page.
- What is lost: SWD's single-focus page. The page is denser than SWD would design it.

**C3. IBCS fixed notation against story-led emphasis.**
- Sources: IBCS (ibcs.md 3, 15 and 18) against SWD (use colour to point at the story).
- What each says: IBCS fixes what each colour and fill means everywhere. SWD recolours whatever item the story is about.
- Winner: IBCS.
- Final rule: MSG-05 and COL-01. Emphasis only through the one reserved highlight colour and the key message. Scenario
  fills and sentiment colours are never borrowed to point at something.
- What is lost: the freedom to make the story bar a bold brand colour; emphasis is quieter.

**C4. Tooltips as a source of information against accessibility.**
- Sources: DVPBI (report-page tooltips) and Few (details on demand) against WCAG 2.1.1 and 1.4.13.
- What each says: Power BI practice puts breakdowns in hover tooltips to save space. WCAG needs everything usable by
  keyboard and hover content that is dismissible, hoverable and persistent. I have not verified Power BI's tooltips
  against 1.4.13.
- Winner: WCAG.
- Final rule: ACC-04 and INT-04. Tooltips only repeat or extend figures already visible or reachable as a table.
- What is lost: tooltip-only detail; some figures take page space instead.

**C5. Action titles against descriptive titles.**
- Sources: SWD (the title states the takeaway) against IBCS (ibcs.md 2, titles describe, messages judge).
- Winner: IBCS.
- Final rule: MSG-02 and MSG-03. A descriptive title, and the takeaway in the key message line above it.
- What is lost: one line of height.

**C6. Light-grey prior year against non-text contrast.**
- Sources: IBCS (ibcs.md 15, prior year in light grey) against WCAG 1.4.11.
- What each says: IBCS wants a clearly lighter fill for the prior year. WCAG wants 3:1 against the background.
- Winner: WCAG.
- Final rule: VAR-01. The prior-year grey is at least 3:1 on white (candidate #8C8C8C, 3.36:1), and actual is darker
  (#404040).
- What is lost: part of the lightness gap between actual and prior year; labels carry the rest.

**C7. Individually scaled sparklines.**
- Sources: Few (sparklines show shape, each on its own scale) against IBCS (ibcs.md 24 and 30, same scale or indexed).
- Winner: IBCS.
- Final rule: CHT-06. Sparklines are indexed to a common base or share one scale.
- What is lost: the shape of a small series, which may look flat.

**C8. Pies and treemaps.**
- Sources: DVPBI (Kolokolov and Zelensky, ch 2, 4 and 5, pies up to six categories, treemaps up to twelve) against IBCS (ibcs.md 27), SWD and Few.
- Winner: IBCS (and both higher-ranked books agree).
- Final rule: CHT-02. Shares as sorted bars or one stacked bar.
- What is lost: a format some executives are used to.

**C9. Zoomed and non-zero axes.**
- Sources: DVPBI (Kolokolov and Zelensky, ch 6 and 14, a zoomed line axis or raised waterfall base is fine if the axis is shown) against
  IBCS (ibcs.md 23).
- Winner: IBCS.
- Final rule: CHT-03 and CHT-05. Every value axis starts at zero.
- What is lost: small fluctuations are harder to see; variance tiers and pins show them instead.

**C10. Backgrounds and brand colours.**
- Sources: DVPBI (Kolokolov and Zelensky, ch 8 and 10) against IBCS (ibcs.md 7 and 8), with SWD and Few.
- Winner: IBCS.
- Final rule: LAY-02 and COL-01. A white page, no backgrounds behind visuals, greys for data.
- What is lost: a branded look.

**C11. Label size.**
- Sources: DVPBI (Kolokolov and Zelensky, ch 1, 3 and 8, labels about 12 pt) against IBCS (ibcs.md 30, as small as stays legible). WCAG sets
  no minimum size.
- Winner: IBCS, with my house minimums.
- Final rule: TXT-04. At least 9 pt for data labels and 10 pt for other text.
- What is lost: some legibility from across a room; the page is meant to be read at a desk.

**C12. Secondary axes.**
- Sources: DVPBI (Kolokolov and Zelensky, ch 6, a secondary axis for a second unit) against SWD (avoid dual axes) and IBCS (ibcs.md 24).
- Winner: SWD and IBCS.
- Final rule: CHT-05. One axis per chart; a second unit gets its own chart aligned on the same categories.
- What is lost: correlation in a single chart.

**C13. Amber thresholds and traffic lights.**
- Sources: DVPBI (Kolokolov and Zelensky, ch 7, green, amber and red icon thresholds) against IBCS (ibcs.md 27, traffic lights only for
  yes/no; ibcs.md 18, neutral variances).
- Winner: IBCS.
- Final rule: VAR-06 and KPI-04. Three states from a measure (favourable, on plan, adverse) shown with words and the
  sentiment colours, with on plan in neutral grey. No traffic-light icons.
- What is lost: the familiar RAG; readers used to amber must learn "on plan".

**C14. Qualitative bands on bullet graphs.**
- Sources: Few (bullet graphs with shaded qualitative ranges) against IBCS (ibcs.md 8, no decorative colour; ibcs.md 15,
  plan notation).
- Winner: IBCS.
- Final rule: KPI-04. A target marker in plan notation, with bands only where they stand for an agreed threshold.
- What is lost: at-a-glance zones on every bullet.

**C15. Undecorated pages against visible controls (withdrawn 2026-12-10).**
- Sources: IBCS (ibcs.md 7) and Few (useless decoration) against WCAG 1.4.11 Non-text Contrast.
- What I logged first: IBCS and Few remove every frame and border; I read WCAG 1.4.11 as asking every button for an
  edge with 3:1 contrast, so LAY-02 exempted controls and the page buttons kept a grey outline.
- Why it is withdrawn: 1.4.11 asks for 3:1 only for the visual information needed to identify a component. A
  component identified by its text needs no border; its text falls under 1.4.3 (4.5:1). The page buttons are
  identified by their labels, so there was no conflict.
- Final rule: LAY-02 without an exemption, and LAY-04. The buttons are text-only, their text keeps 4.5:1, and the
  current page is marked by a bar under its button (3:1 against the page).
- What is lost: nothing; the frame on the button row goes.

**C16. Few headline figures against a comparison on every card.**
- Sources: DVPBI (Kolokolov and Zelensky, ch 10, at most six cards in the top row) and Few (choose the few measures
  that matter) against IBCS (ibcs.md 28) and DVPBI (Kolokolov and Zelensky, ch 8 and 18, every headline card shows
  its reference and deviation).
- What each says: a limit of six values leaves no room for the plan and the variance beside each actual; a comparison
  on every card multiplies the values in the row.
- Winner: both, by counting callouts rather than values.
- Final rule: KPI-01 and KPI-02. No more than six callouts, each with up to three supporting values in a smaller size.
  A breakdown that adds up to a callout is still a chart.
- What is lost: the strict six-figure row; the size hierarchy has to carry the order of reading.

**C17. The digit limit against one unit on the page.**
- Sources: IBCS (ibcs.md 12, short numbers) against IBCS (ibcs.md 14, one format each) and TXT-02.
- What each says: the digit limit would show the largest totals in a larger unit or round them harder; one format
  each wants the same unit for every figure on the page.
- Winner: one unit.
- Final rule: TXT-01. Three significant digits in chart labels and four in cards and tables; where a value needs an
  extra digit to stay in the page's unit, the unit stays.
- What is lost: a fourth digit on the largest values (£1,294bn), which a reader takes slightly longer to read.

**C19. Signed variances against plain language in the headline sentence (2026-12-11).**
- Sources: IBCS (ibcs.md 17, a sign on every variance) against plain-language writing for a sentence that is read, not
  scanned (the readers in standards/stakeholders.md are not analysts).
- What each says: IBCS wants "+" or "−" on every variance so that its direction is never in doubt; a sentence such as
  "2025-26 finished −£8.5bn (−1.3%) against plan, favourable" makes the reader decode a sign and then a word that says
  the same thing.
- Winner: plain language, in the sentence only.
- Final rule: VAR-03 as amended. The headline says "under plan" or "over plan", the word chosen by the status measure;
  an on-plan clause keeps its signs; every card, table and chart keeps its signs. Under plan is favourable because the
  page shows spending only; a page with income lines would need the word from the line's sign convention. The cards'
  status words use the same direction words (amended 2026-12-11), so the card and the sentence read alike.
- What is lost: one notation for every variance on the page. A reader comparing the sentence with a card sees "under
  plan" beside "−£8.5bn".

## Stress test

Run each state on the page and record pass or fail per item. For spending lines, over plan is adverse and under plan is
favourable.

**States.**
- **S1**: full year over plan while year to date is under plan. The two headline comparisons point opposite ways.
- **S2**: year to date under plan beyond the tolerance.
- **S3**: both full year and year to date within the tolerance (on plan). S3 needs the tolerance band of VAR-06; until
  the model has it, S3 can only be checked for exact equality, and that limitation is recorded in the audit.

**How to produce the states (designed).** Use real filter contexts in which each state occurs (years, Spending Review
groups) for screenshots. To force a state for the status measures alone, a DAX query can redefine a measure for that
query only (`DEFINE MEASURE`), which tests the message, word and colour measures but not the rendered page.

**Checklist, for each of S1, S2 and S3.**

- [ ] The key message names the right direction for each comparison, and in S1 names both directions.
- [ ] The key message gives figures with units and a direction word (under or over plan, VAR-03 as amended by C19), or
      signs when on plan, and no sentence is left over from another state.
- [ ] Each card's status word matches its variance (over plan, under plan, under plan with a forecasting risk, on plan).
- [ ] Each variance shows the correct sign, and positive variances show "+".
- [ ] Colours follow the status measure: adverse red, favourable green, on plan grey; nothing is coloured by sign alone.
- [ ] The highlight sits on the item the message names and has moved if that item changed.
- [ ] Pins and waterfall steps change colour and direction with the data; the waterfall still starts at zero and its
      steps still add up.
- [ ] Percentages with a zero or opposite-sign reference show N/A, not a large number.
- [ ] Titles have not changed wording (they describe, they do not judge).
- [ ] Measure-driven alt text, where used, states the current finding.
- [ ] A greyscale screenshot still shows every status through words and signs.
- [ ] No text box or visual setting contains a status word or colour that did not come from a measure.
- [ ] The headline figures still equal their DAX tests (GOV-02).
