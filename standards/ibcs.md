# IBCS checklist for an executive finance page in Power BI

I use this checklist to build and review an executive finance page in Power BI Desktop. It holds 30 rules drawn from the
International Business Communication Standards. I picked the ones that matter on one page that a finance executive reads
on screen: a headline, the comparison to plan and prior year, the variances, and a statement or bridge. I left out the
rules that only apply to slides presented live (SA 5, EX 3.2).

**Source and licence.** Adapted from *IBCS Standards Version 2.0* (IBCS Association, 2026), whose notation chapters follow
ISO 24896 "Notation for business reporting". The standard is published under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). This file adapts it, so **this file is under CC BY-SA 4.0**,
not under the repository's MIT licence. IBCS is a registered trademark of IBCS Institute. The wording is my paraphrase.
The reference in brackets after each rule (for example `[UN 4.1]`) points to the section of the standard.

**How to read each rule.**

- **Rule**: what to do.
- **Why it matters**: the reason the standard gives, applied to a finance page.
- **How to build**: native Power BI Desktop first. On this project the report is edited with the `pbir` CLI and the model
  in TMDL. A certified visual is named only where the native visuals cannot do the job.
- **Change**: **Visual-only** means theme, formatting or visual settings. **Model change** means a measure, format
  string, calculation item, column or table. **Both** means some of each.

**Evidence labels.** Where a build step has been proved in this repository, I mark it **tested** and give the row of the
spike that proved it ([pbir coverage](../docs/spikes/pbir_coverage.md), "row 9b" and so on). Every other build step is
**designed**: I have not run it here. This file says nothing about how far the current pages comply. That would be a
separate review.

**Certified visuals.** Several AppSource visuals implement IBCS notation, among them the Zebra BI and Inforiver visuals.
I have not used any of them. On this project they are **designed, not run**, for two reasons. Desktop asks for a sign-in
to browse AppSource, and the project runs without sign-in and installs no extra software. Before using one, check that
its AppSource listing carries the Microsoft "certified" badge at that time.

## Summary

| # | Rule | IBCS | Change |
|---|------|------|--------|
| 1 | Put the key message first, in the same place on every page | SA 3.1, SA 3.2, UN 2.1 | Both |
| 2 | Use a three-line, purely descriptive title: who, what in which unit, when | UN 2.2 | Both |
| 3 | Highlight the value the message is about | SA 4.3, UN 5.1 | Model change |
| 4 | Name the sources, add footnotes, number the annotations | SA 4.4, SA 4.5, UN 2.4, UN 2.5 | Visual-only |
| 5 | Keep categories mutually exclusive and exhaustive; Top N, then "Other" last | ST 2, ST 3, EX 1.1, UN 4.3 | Model change |
| 6 | Make the table hierarchy visible: children above their total | ST 5.2, EX 1.2 | Both |
| 7 | No decoration: white background, no borders, shadows, 3D, images or logos | SI 1, SI 2.1 | Visual-only |
| 8 | Use colour only for meaning; greys for data; one plain font | SI 2.2, SI 2.3 | Visual-only |
| 9 | Use data labels instead of value axes and gridlines | SI 3.1 | Visual-only |
| 10 | In tables, right-align numbers and their headers; no vertical lines | SI 3.2, EX 1.2 | Visual-only |
| 11 | No redundant words: no "Sum of", "Total of", or a year repeated on every label | SI 4 | Visual-only |
| 12 | Short numbers: at most three digits in charts and four in tables | SI 5.2, UN 1.2 | Both |
| 13 | Label only significant points; skip tiny values | SI 5.1, SI 5.3 | Model change |
| 14 | One glossary, one format each for numbers, negatives and dates | UN 1.1, UN 1.2 | Model change |
| 15 | Scenario notation: AC solid dark, PY solid light, PL outlined, FC hatched | UN 3.2 | Both |
| 16 | Label scenarios AC, PY, PL, FC (not years) and keep their order | UN 4.1 | Model change |
| 17 | Variance notation: ΔPL, ΔPY, ΔPL%, an explicit "+", pp for ratios | UN 4.1 | Model change |
| 18 | Colour variances by business impact, not by sign | UN 4.1, UN 5.1 | Model change |
| 19 | Show relative variances as pins, and N/A where a percentage means nothing | UN 4.1, EX 1.1 | Both |
| 20 | Time runs horizontally, structure runs vertically | UN 3.3, UN 3.4 | Visual-only |
| 21 | Legends inside the chart; labels horizontal and placed by sign | UN 2.3 | Visual-only |
| 22 | Mark year-to-date, rolling and fiscal periods consistently | UN 4.2, UN 3.3 | Model change |
| 23 | Start value axes at zero; no truncated, broken or log axes | CH 1, CH 2.1 | Visual-only |
| 24 | Same unit, same scale: across charts, small multiples and variance tiers | CH 4.1, CH 4.2, UN 4.1, CO 5.1 | Both |
| 25 | Mark outliers instead of scaling the chart to them | CH 4.4, UN 5.3 | Model change |
| 26 | Show the effect of inflation on long series | CH 5.1, UN 4.4 | Model change |
| 27 | Replace pies, donuts, gauges, traffic lights, funnels and filled maps | EX 2, CH 3.3 | Visual-only |
| 28 | Show every headline figure with its comparison and variance | EX 4.1, EX 4.2 | Both |
| 29 | Use waterfalls for bridges and calculation schemes | EX 1.1 | Both |
| 30 | Condense onto one page: multi-tier charts, bars in tables, small multiples | CO 2, CO 4.2, CO 4.4, CO 5.1 | Visual-only |

## SAY and STRUCTURE: message and storyline

### 1. Put the key message first, in the same place on every page `[SA 3.1, SA 3.2, UN 2.1]`

- **Rule**: open the page with one full sentence that states the finding, its cause or the action proposed. Put it at
  the top left, above or beside the title, and in the same place and style on every page.
- **Why it matters**: an executive reads the top of the page first. A message given first and then proved is quicker to
  follow than a page of figures that leaves the reader to find the point. A fixed place means the reader stops searching.
- **How to build**: a text box at a fixed position, set once in the page template. If the message has to follow the
  filters, use a one-row table visual (or a card with word wrap) bound to a text measure that builds the sentence from
  the figures. Keep the wording factual: name the figure, the comparison and the unit.
- **Change**: Both. A static message is visual-only. A dynamic one needs a text measure.

### 2. Use a three-line, purely descriptive title `[UN 2.2]`

- **Rule**: the page title names the reporting unit (who), the measures and their unit (what, for example "Outturn in
  £bn"), and the period, scenarios and variances (when, for example "2025-26 AC and PL"). It carries no judgement: that
  belongs in the key message. A visual's subtitle carries only what differs between the visuals on the page.
- **Why it matters**: a page that is printed, exported or forwarded has to say exactly what it shows. A title that
  judges ("strong year") mixes evidence with opinion.
- **How to build**: three short text lines in a text box. If filters change the content, bind the visual title to a
  title measure through conditional formatting (`title.text`; **tested**, row 10b). On a narrow screen the three lines
  can share one line, separated by "|".
- **Change**: Both. A static title is visual-only. A title that follows the filters needs a title measure.

### 3. Highlight the value the message is about `[SA 4.3, UN 5.1]`

- **Rule**: mark the one figure, bar or row the key message refers to with a single, consistent highlighting marker.
  The standard suggests a blue ellipse or an assisting area.
- **Why it matters**: a page without a highlight reads as a set of statistics, and the reader has to find the point
  alone. One marker links the message to its evidence.
- **How to build**: a flag measure that returns 1 for the item named in the message, used in a conditional-formatting
  rule (fill or font colour; **tested**, rows 9b and 9e) to give that bar or cell the highlight colour. Use the same
  colour for highlights on every page, and never use it for anything else. A shape can serve as an ellipse on a static
  layout.
- **Change**: Model change (a flag measure). Formatting by hand works on a fixed layout but breaks when filters change.

### 4. Name the sources, add footnotes, number the annotations `[SA 4.4, SA 4.5, UN 2.4, UN 2.5]`

- **Rule**: state the source and the data release at the bottom of the page. Explain abbreviations and adjustments in
  footnotes. Number each annotation and put the same number on the visual element it explains.
- **Why it matters**: naming the source makes the page credible. A finance reader also needs to know which release a
  figure comes from, because published figures are revised.
- **How to build**: a footnote text box along the bottom edge. Small numbered markers (text boxes or shapes) on the
  chart, matching the numbers in an annotation box. Add a card bound to a "latest release" measure if the release has to
  follow the data.
- **Change**: Visual-only. A dynamic release label is an optional measure.

### 5. Keep categories mutually exclusive and exhaustive; Top N, then "Other" last `[ST 2, ST 3, EX 1.1, UN 4.3]`

- **Rule**: categories on one level must not overlap (no "Nordics" beside "Sweden"), and together they must add up to
  the total. When only the largest items fit, sort them in descending order and gather the rest into a remainder ("Rest
  of departments"), set apart by a wider gap. Leave the remainder out of averages and ranks. Show the sort with an arrow
  in the title, for example "sorted by outturn (↓)".
- **Why it matters**: if the bars do not add up to the total in the headline, the page contradicts itself. A Top N
  filter on its own silently drops part of the total.
- **How to build**: a native Top N filter is **tested** (row 10k) but drops everything outside the top N. For a true
  remainder, add a category table holding the N names plus "Other", and a measure that gives each top item its own
  amount and gives "Other" the total less the top N. Sort by a sort-order column so that "Other" always comes last.
- **Change**: Model change (a category table or column, and a measure).

### 6. Make the table hierarchy visible `[ST 5.2, EX 1.2]`

- **Rule**: in a statement or matrix, put child rows above their subtotal and subtotals above the total. Set totals in
  bold, separate groups with white space rather than lines, and give "percent of" rows (such as margin %) a smaller or
  italic style.
- **Why it matters**: the reader should see the calculation scheme (income, spending, net) without reading every
  label.
- **How to build**: a matrix on a statement-line dimension with a sort-order column, subtotals at the bottom, and spacer
  rows with distinct invisible labels. This is **tested** with a caveat (row 1g): spacer rows need distinct zero-width
  labels and show-all on rows. Make totals bold through conditional formatting on a line-type column, or through the
  matrix's subtotal style.
- **Change**: Both. A statement-line table with sort order and line type is a model change. The rest is formatting.

## SIMPLIFY: remove clutter

### 7. No decoration `[SI 1, SI 2.1]`

- **Rule**: black text on a white background. No coloured or patterned page backgrounds, visual borders, shadows,
  rounded frames, pseudo-3D, decorative images or logos, and no animation.
- **Why it matters**: decoration uses space and attention and carries no meaning. Shadows and 3D can also distort how
  long a bar looks.
- **How to build**: set it once in the report theme: white canvas, and borders and shadows off for all visuals
  (`visualStyles` wildcard). Turn off any left over per visual with `pbir visuals border --no-show` and
  `pbir visuals shadow --no-show` (**tested**, row 10c). The theme applies on reload (**tested**, row 11b).
- **Change**: Visual-only.

### 8. Use colour only for meaning; greys for data; one plain font `[SI 2.2, SI 2.3]`

- **Rule**: draw ordinary data in greys and black. Keep colour for meaning: variance sentiment (rule 18) and the
  highlight (rule 3). Use one sans-serif font, with bold only for totals and measure names and italic only for "percent
  of" values.
- **Why it matters**: if colour is spent on decoration, it can no longer signal "adverse" or "look here".
- **How to build**: a theme whose data colours run from dark grey to light grey, with the sentiment colours and the
  highlight colour defined but used only by conditional formatting. Set Segoe UI (or another font that ships with
  Windows) as the theme's text classes.
- **Change**: Visual-only.

### 9. Use data labels instead of value axes and gridlines `[SI 3.1]`

- **Rule**: label the bars and columns directly and remove the value axis, tick marks and gridlines. Keep light
  gridlines only where labels would not work: dense series, small multiples.
- **Why it matters**: the reader wants the number. An axis makes them estimate it. Removing the axis and gridlines also
  leaves more room for data.
- **How to build**: on each bar, column and line chart, data labels on, value axis off, gridlines off. Set these as
  theme defaults so new visuals start clean.
- **Change**: Visual-only.

### 10. In tables, right-align numbers and their headers; no vertical lines `[SI 3.2, EX 1.2]`

- **Rule**: right-align number columns and their headers, and left-align text. Leave out vertical grid lines: use a
  narrow white gap between columns of one type and a wider gap between groups (for example between AC/PL and the
  variances). Give all columns of one type the same width.
- **Why it matters**: right-aligned figures line up by place value, so the eye can compare magnitudes down a column.
  Lines add ink without adding information.
- **How to build**: in the matrix or table settings: vertical grid off, values and column headers right-aligned, fixed
  column widths (`columnHeaders.columnAdjustment` set to fixedWidth, then a width per field).
- **Change**: Visual-only.

### 11. No redundant words `[SI 4]`

- **Rule**: drop "Sum of", "Total", "Analysis", "Development", and words repeated on every label ("2026" in every
  quarter label, "Department of" in every row where the title already says departments).
- **Why it matters**: repeated words slow reading and push the distinctive part of a label out of view.
- **How to build**: rename the fields in the visual (display names per visual), or give the measures short names in the
  model. Put the year once in the title and use "Q1, Q2" on the axis. Use the glossary's short forms (rule 14).
- **Change**: Visual-only. Renaming measures in the model is optional.

### 12. Short numbers `[SI 5.2, UN 1.2]`

- **Rule**: at most three significant digits in charts and four in tables. Scale with a unit prefix (£k, £m, £bn) and
  state the unit once, in the title or column header, not on every number.
- **Why it matters**: a nine-digit figure tells an executive nothing more than three digits under "£bn", and it takes
  longer to read.
- **How to build**: display units on cards and data labels (`labelDisplayUnits`), or a calculation group that divides
  and sets the format string. This model already has one, `Display Unit` (£k, £m, £bn). Do not use number formats that
  scale with `,,`: Desktop prints the unscaled number (**tested**, row 1i).
- **Change**: Both. Display units are visual-only. A unit switch that works across visuals is a calculation group in
  the model.

### 13. Label only significant points; skip tiny values `[SI 5.1, SI 5.3]`

- **Rule**: on a dense line or column series, label only the points that matter (the last, first, highest and lowest,
  or the one in the message). Leave out labels on segments too small to hold them.
- **Why it matters**: a label on every point turns the chart into an unreadable table, and the important values get
  lost.
- **How to build**: add a second series bound to a label measure that returns the value only for the selected points
  and BLANK otherwise. Show data labels on that series only, with its line and markers transparent. For small stacked
  segments, set a label threshold in the measure.
- **Change**: Model change (a label measure).

## UNIFY: apply semantic notation

### 14. One glossary, one format each for numbers, negatives and dates `[UN 1.1, UN 1.2]`

- **Rule**: define each term and abbreviation once (DEL, AME, RDEL, outturn) and use it the same way everywhere. Pick one
  negative format ("-123" or "(123)"), one decimal convention and one date form (ISO 8601: 2026-03-31; financial years
  as 2025-26). A positive figure carries no "+" unless it is a variance (rule 17).
- **Why it matters**: if a term or format changes from page to page, the reader has to stop and check whether the figure
  means something different.
- **How to build**: put descriptions on measures and columns in the model, so the definitions travel with the fields.
  Set one format string per measure family. Keep the glossary in the documentation. With a single currency, £ is
  acceptable. IBCS prefers ISO 4217 codes (GBP) only when several currencies appear.
- **Change**: Model change (format strings, display names, descriptions).

### 15. Scenario notation `[UN 3.2]`

- **Rule**: actual (AC) is solid dark grey. Prior year (PY) is solid light grey, when it is compared with AC. Plan or
  budget (PL, BU) is outlined: frame only, no fill. Forecast (FC) is hatched. In stacked charts, apply the notation to
  the bottom segment and use shades of grey above it.
- **Why it matters**: the reader can tell measured, planned and expected figures apart before reading a legend. This is
  the core of the notation that ISO 24896 adopted.
- **How to build**:
  - AC and PY are native: solid fills from the theme or fixed per series.
  - PL outlined is partial in native visuals (**designed**). One option is a plan series drawn as a marker or error bar
    over an overlapping AC column. Another is an SVG measure (an image URL) in a table or card that draws the outline.
  - FC hatched is not native: Power BI has no pattern fill. Use an SVG measure, or a certified IBCS visual
    (**designed, not run**).
- **Change**: Both. Solid fills are visual-only. Outlines and hatching by SVG need measures. Each scenario must be a
  separate measure or a scenario column the visual can split on.

### 16. Label scenarios AC, PY, PL, FC and keep their order `[UN 4.1]`

- **Rule**: label a comparison of scenarios with the scenario codes (AC and PY), not with the years (2026 and 2025). The
  title or a header states the years. Order scenarios of different years in time order (PY before AC). Order scenarios
  of the same year by when they were made (PL, then FC, then AC).
- **Why it matters**: "AC and PY" says which value is measured now and which is the reference. "2026 and 2025" makes the
  reader work it out.
- **How to build**: the scenario names and their order come from the model: calculation-item names and ordinals in the
  comparison calculation group, and a sort-order column on the scenario table. This model has `Scenario Comparison`
  (Actual, Plan, Variance, Variance %, Favourable/Adverse) and a `Scenario` table with `Scenario Sort Order`. Moving to
  the codes means renaming the items, or relabelling the fields in each visual.
- **Change**: Model change (calculation-item names and ordinals, scenario sort order). Relabelling per visual is a
  visual-only fallback.

### 17. Variance notation: ΔPL, ΔPY, ΔPL%, an explicit "+", pp for ratios `[UN 4.1]`

- **Rule**: name an absolute variance by its reference, with a delta prefix: ΔPL is AC less PL, ΔPY is AC less PY. The
  relative variance is ΔPL%, the variance divided by PL. Positive variances always carry "+". A variance of a
  percentage is shown in percentage points (pp).
- **Why it matters**: "+13" can only be a variance, while "13" could be any value. A fixed name says what the variance
  is measured against.
- **How to build**: format strings with an explicit sign on variance measures and calculation items, for example
  `+#,0.0;-#,0.0;0.0` and `+0.0%;-0.0%;0.0%`. Name the measures or calculation items with Δ. For variances of ratios,
  give the measure a "pp" format string, for example `+0.0"pp";-0.0"pp"`, applied to the difference times 100.
- **Change**: Model change (format strings and names).

### 18. Colour variances by business impact, not by sign `[UN 4.1, UN 5.1]`

- **Rule**: a favourable variance is green, an adverse one red, a neutral or ambiguous one blue. Favourable depends on
  the line: spending below plan is favourable, and income below plan is adverse. Keep the brightness distinct (bright
  favourable, dark adverse) and prefer a blue-green, so that the colours still work for readers with colour-vision
  deficiency. The same colours apply to variance figures in tables.
- **Why it matters**: colouring by sign alone paints an underspend red. On a cost statement that is the wrong message.
- **How to build**: a sentiment measure that returns 1, -1 or 0 per line from the variance and the line's direction, and
  conditional-formatting rules on it for bar fill and font colour (**tested**: rules, row 9b; colour by measure, row
  9e). This model has the `Favourable/Adverse` item in `Scenario Comparison`, which returns 1, -1 or 0 under the
  spending-positive sign convention.
- **Change**: Model change (a sentiment measure; formatting then refers to it).

### 19. Show relative variances as pins, and N/A where a percentage means nothing `[UN 4.1, EX 1.1]`

- **Rule**: draw ΔPL% as thin bars ("pins") with a head in the scenario's fill, coloured by sentiment, on an axis that
  shows the reference scenario. Show "N/A" where the reference is zero or has the opposite sign to the actual, because
  that percentage cannot be read.
- **Why it matters**: pins keep percentage variances visually apart from amounts, and the N/A rule stops a -200% from a
  sign flip leading the page.
- **How to build**: native bars made thin (a large gap between categories) and coloured by the sentiment measure come
  close (**designed**). Native visuals cannot draw the pin head, so use a certified IBCS visual or an SVG measure for the
  full form (**designed, not run**). The N/A rule goes in the measure: return BLANK when the reference is zero or of the
  opposite sign, and show "N/A" through the format string or a text column in tables.
- **Change**: Both (a guarded percentage measure, plus visual settings).

### 20. Time runs horizontally, structure runs vertically `[UN 3.3, UN 3.4]`

- **Rule**: show periods on a horizontal axis, left to right (columns or lines). Show departments, regions and other
  structures on a vertical axis (bars). Do not draw lines across structure categories: a line suggests a trend that does
  not exist.
- **Why it matters**: if every chart keeps this, the reader knows from the orientation alone whether a chart is a trend
  or a comparison. Labels on a vertical axis also stay horizontal and readable.
- **How to build**: column or line charts for time series, sorted by the fiscal period's sort column (the axis needs an
  explicit ascending sort; **tested** with a caveat, row 1d). Bar charts for structure comparisons.
- **Change**: Visual-only.

### 21. Legends inside the chart; labels horizontal and placed by sign `[UN 2.3]`

- **Rule**: no separate legend box. A single series takes its name from the title. Multiple lines are named at the line
  end. Stacked columns are named beside the outer column. All labels are horizontal. Labels of positive values go above
  (columns) or to the right (bars), and labels of negative values below or to the left.
- **Why it matters**: an external legend makes the eye travel back and forth to decode colours.
- **How to build**: legend off. Series labels at the line end on line charts. For stacked columns, a text box beside the
  last column, or the series name in the title. Data label position set to outside end, so that labels follow the sign.
- **Change**: Visual-only.

### 22. Mark year-to-date, rolling and fiscal periods consistently `[UN 4.2, UN 3.3]`

- **Rule**: mark year-to-date figures the same way everywhere. IBCS suggests a leading underscore, "_Jun 2026", or the
  span written in full, "Apr..Jun 2026". Mark rolling 12 months with a leading tilde. Write spans with two dots
  ("2018-19..2025-26"). State where the fiscal year starts: April for UK central government.
- **Why it matters**: an executive has to see at once whether a figure covers three months or twelve. A year-to-date
  outturn beside an annual plan is a classic misreading.
- **How to build**: a period-label measure that builds the text from the selected fiscal period and the time
  calculation, used in titles and headers. This model has a `Fiscal Period` table (period 1 is April) and a
  `Time Intelligence` calculation group with MTD, QTD, YTD, PY, YoY, YoY % and Rolling 12 months items.
- **Change**: Model change (a period-label measure).

## CHECK: visual integrity

### 23. Start value axes at zero; no truncated, broken or log axes `[CH 1, CH 2.1]`

- **Rule**: the value axis of every bar, column and area chart starts at zero. Do not break or clip columns, and do not
  use logarithmic scales. Equal classes need equal widths.
- **Why it matters**: a cut axis makes a 2% variance look like a doubling. The picture then disagrees with the number
  beside it.
- **How to build**: set the axis start to 0 explicitly. Line charts default to an automatic start that is often not
  zero. Keep the axis type linear.
- **Change**: Visual-only.

### 24. Same unit, same scale `[CH 4.1, CH 4.2, UN 4.1, CO 5.1]`

- **Rule**: charts of the same unit on one page use the same scale. This applies to small multiples, and to a variance
  tier and its base chart, where variance bars also take the same width. Where values differ by orders of magnitude,
  size the charts to the data rather than rescaling them, or use scale bands.
- **Why it matters**: if each chart picks its own scale, equal-looking bars stand for different amounts and the reader
  compares the wrong things.
- **How to build**: small multiples share an axis by default (**tested**, row 10m). For separate visuals, bind the axis
  maximum and minimum (fx) to one measure that returns the largest value across all the charts, so they share a range
  (**designed**).
- **Change**: Both (a shared axis-range measure for separate visuals; settings for small multiples).

### 25. Mark outliers instead of scaling the chart to them `[CH 4.4, UN 5.3]`

- **Rule**: when one relative variance is extreme and unimportant (a large percentage on a tiny base), cap its bar at
  the edge of the visible scale and mark it as cut off (IBCS: an outlier triangle in place of the pin head). Do not let
  it set the scale for everything else.
- **Why it matters**: one +400% on a negligible line flattens every material variance to nothing.
- **How to build**: a capped measure (the value limited to a threshold) for the bar, an "is outlier" flag measure, and a
  data label that shows the true value. Use the flag in conditional formatting or as a marker series (**designed**).
- **Change**: Model change (a capped measure and an outlier flag).

### 26. Show the effect of inflation on long series `[CH 5.1, UN 4.4]`

- **Rule**: a multi-year series of money should show real terms beside nominal, or say which it is, and state the price
  base.
- **Why it matters**: across eight years, inflation alone can look like growth in spending.
- **How to build**: a deflated measure from a deflator table, shown as a second line or column series with the price
  year in the title ("in 2025-26 prices"). This model has the measure `Outturn (real terms)`, which uses the `Deflator` table.
- **Change**: Model change (a deflator table and a real-terms measure).

## EXPRESS: choose the right visual

### 27. Replace pies, donuts, gauges, traffic lights, funnels and filled maps `[EX 2, CH 3.3]`

- **Rule**: show shares with bars or stacked columns, not pies or rings. Show a figure against its target as a bar
  beside a reference, not as a gauge. Use traffic lights only for a true yes/no status. Do not use radar or funnel charts.
  Do not shade map areas for figures that are not area-based.
- **Why it matters**: these forms are hard to compare accurately, take a lot of space for one number, and stress design
  over information.
- **How to build**: bar, column and waterfall visuals. A card with a reference label in place of a gauge (see rule 28).
  Q&A, Bing map and filled map visuals stay off in this project in any case.
- **Change**: Visual-only.

### 28. Show every headline figure with its comparison and variance `[EX 4.1, EX 4.2]`

- **Rule**: an actual figure is shown beside its plan or prior year and the variance, in the notation of rules 15 to 18.
- **Why it matters**: an outturn figure on its own does not tell an executive whether it is good or bad. The comparison is what
  turns a number into a judgement.
- **How to build**: a card row (AC, PL, ΔPL, ΔPL%), or the new card visual with reference labels (**designed**), or a
  small table. The comparison measures come from the model. This model's `Scenario Comparison` calculation group gives
  Actual, Plan, Variance and Variance % over `Comparison Amount`, so one visual per item, or a matrix with the group on
  its columns (**tested**, row 1h), covers it.
- **Change**: Both (comparison measures or a calculation group, plus the visuals).

### 29. Use waterfalls for bridges and calculation schemes `[EX 1.1]`

- **Rule**: explain the move from PL to AC (or PY to AC) with a variance waterfall by driver, sorted by impact and
  coloured by sentiment. Use a vertical calculation waterfall for a P&L-style scheme with subtotals.
- **Why it matters**: a waterfall shows the reader both the size of each driver and how the drivers add up to the
  total variance.
- **How to build**: the native waterfall with Scenario as the category and the driver as the breakdown (**tested**,
  row 2). It needs a measure that returns the plan for the PL category and the actual for the AC category. A calculation
  waterfall with intermediate subtotals needs a statement-line table with sort order, because the native waterfall shows
  only one total. Use a certified visual where vertical layout and subtotals are both required (**designed, not run**).
- **Change**: Both (a scenario-aware or statement-line measure, plus the visual).

## CONDENSE: increase information density

### 30. Condense onto one page `[CO 2, CO 4.2, CO 4.4, CO 5.1]`

- **Rule**: everything needed to understand the message sits on one page. Use narrow margins and little empty space.
  Use multi-tier charts (base values with their ΔPL and ΔPL% tiers on the same category axis), bars inside tables, and
  small multiples of the same type and scale. Do not use sparklines that are each scaled on their own.
- **Why it matters**: a reader who has to flip pages or open tooltips to compare loses the context. Sparklines scaled
  one by one make a small wobble look like a big swing.
- **How to build**: align charts that share a category axis into tiers. Add data bars to table columns through
  conditional formatting (**tested**, row 9c). Use small multiples (**tested**, row 10m). Use small but readable fonts, set in the
  theme (I use 9 to 10 points for labels; the standard asks only for the smallest size that stays legible). If sparklines are used, index them to a common base.
- **Change**: Visual-only.
