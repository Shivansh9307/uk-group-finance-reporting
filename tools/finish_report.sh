#!/usr/bin/env bash
# The second pass over model/UKGroupFinance.Report, after tools/build_report.sh: the changes that finish the pages
# (page buttons instead of the page navigator, readable labels, colours that do not depend on hue alone, tooltip pages).
# Like the first script it only calls the pbir CLI; no report file is edited by hand. Each step works on the report as it
# stands, so a step can be run again. Run from Git Bash, from anywhere:
#
#   bash tools/finish_report.sh nav        # the page buttons on the eleven pages that have a header
#   bash tools/finish_report.sh <step>     # the other steps, see the case list at the end
#
# The theme changes (contrast, text box padding) were made with `pbir theme set-colors` and `pbir theme set-formatting`;
# they are listed under `theme` so that the commands are on record.
set -u
cd "$(dirname "$0")/../model"
export PBIR_ALLOW_OVERLAP=1
R="UKGroupFinance.Report"
ERR="${TMPDIR:-/tmp}/finish_report.err"
: >"$ERR"

q() { pbir -q "$@" >/dev/null 2>>"$ERR" || echo "FAILED: pbir $*" >&2; }

# ------------------------------------------------------------------------------------------------------------ theme
theme() {
  # the data colours and the good, neutral and bad colours that failed tools/check_contrast.py (see evidence/report/contrast.csv)
  q theme set-colors "$R" --data-colors '["#0072B2","#B37400","#8E5EA2","#009E73","#D55E00","#CC79A7","#8C7B00","#555555"]' \
    --good "#00508A" --neutral "#5F6673" --bad "#D55E00" --maximum "#00508A" --null "#7B8494"
  # a text box has 2 points of padding above and below, so that a 24 point title fits its 52 point box without a scroll bar
  q theme set-formatting "$R" "textbox.*.padding.top" --value 2
  q theme set-formatting "$R" "textbox.*.padding.bottom" --value 2
  # the waterfall: its total bars no longer share the blue of the increase bars
  q theme set-formatting "$R" "waterfallChart.*.sentimentColors.totalFill" --json '{"solid":{"color":"#8E5EA2"}}'
  # a button has no padding, so that its label fits a 32 point button
  for side in top bottom left right; do q theme set-formatting "$R" "actionButton.*.padding.$side" --value 0; done
  theme_redesign
}

# theme_redesign: the changes from the design-rule audit of 2026-12-07 (docs/audits/), on every page.
# LAY-02: a white canvas and no border or background behind any visual. The new card draws three frames: the container
# border (the wildcard entry), its own `border` object and the `outline` round each callout (both cardVisual entries). The
# `outline` one was found by turning it off on one card and comparing captures (2026-12-08).
# CHT-04: no value-axis gridlines. Data labels and legends are set per visual, not here: on in the theme they would label
# every point of the monthly lines and hide the series names of the multi-series charts on other pages.
# COL-01, VAR-01: the first two data colours are the actual (#404040, 10.37:1 on white) and the prior year or second
# series (#8C8C8C, 3.36:1); the colour-blind-safe hues stay behind them for the multi-series charts on other pages.
theme_redesign() {
  q theme set-colors "$R" --data-colors '["#404040","#8C8C8C","#0072B2","#B37400","#009E73","#CC79A7","#8C7B00","#555555"]'
  q theme set-formatting "$R" "page.*.background.color" --json '{"solid":{"color":"#FFFFFF"}}'
  q theme set-formatting "$R" "page.*.outspace.color" --json '{"solid":{"color":"#FFFFFF"}}'
  q theme set-formatting "$R" "*.*.border.show" --value false
  q theme set-formatting "$R" "*.*.background.show" --value false
  q theme set-formatting "$R" "cardVisual.*.border.show" --value false
  q theme set-formatting "$R" "cardVisual.*.outline.show" --value false
  q theme set-formatting "$R" "*.*.valueAxis.gridlineShow" --value false
  # LAY-02 and LAY-04: the page buttons are text-only, with no outline. Their label identifies them, so WCAG 1.4.11 asks
  # nothing of a frame (conflict log C15, withdrawn 2026-12-10); the current page is marked by a bar (nav_mark). Desktop
  # applies a button entry only under the state id "default" (a flat entry was ignored, seen on the canvas 2026-12-10).
  # The outline weight and colour set earlier stay in the theme, because pbir cannot delete a theme entry. Desktop did not
  # apply this "off" entry (the outline stayed on the canvas, 2026-12-10), so nav_style also turns it off on each button
  q theme set-formatting "$R" "actionButton.default.outline.show" --value false
}

# ------------------------------------------------------------------------------------------------------------- nav
# The page navigator lists the two drill-through pages and truncates its labels, and `pbir` cannot set
# showHiddenPages. Eleven page buttons replace it: one for every page that is reached by navigation, the button of the
# page itself filled dark.
NAV_PAGES=("Executive summary|Summary" "P&L statement|P&L" "Variance|Variance" "Restatements|Restatements" \
  "Data controls|Controls" "NHS balance sheet|NHS balance" "NHS cash flow|NHS cash flow" \
  "NHS elimination control|NHS control" "Pay bridge|Pay bridge" "Forecast accuracy|Forecast" "Allocation and what-if|Allocation")

# nav_style PAGE I current|plain: the look of button I (1 to 11) of a page. Every button is text-only, regular weight, no
# fill (LAY-02); bold on the current page widened "NHS cash flow" past its 96 px button. The current page differs by the bar
# under it (nav_bar, LAY-04) and by its alt text
nav_style() {
  local P="$R/$1.Page" name target
  name=$(printf 'nav_%02d' "$2"); target="${NAV_PAGES[$(($2 - 1))]%%|*}"
  q set "$P/$name.Visual.fill.show" --value false
  q set "$P/$name.Visual.text.bold" --value false
  # the theme entry with the outline off was not applied on the canvas (2026-12-10); the switch on the button is
  q set "$P/$name.Visual.outline.show" --value false
  if [ "$3" = "current" ]; then
    q visuals general "$P/$name.Visual" --altText "$target: this page"
  else
    q visuals general "$P/$name.Visual" --altText "Go to the page $target"
  fi
}

# nav_bar PAGE I: the current-page bar under button I, a line shape in an 8 px box at y 128 (the button runs from 96 to
# 128, so the two touch without overlapping and both keep their edges on the 8 px grid, LAY-01). The line is the first
# data colour through a theme reference (#404040, 10.37:1 on white; COL-03 asks 3:1), not a hex value (COL-04)
nav_bar() {
  local P="$R/$1.Page" x
  x=$(nav_x "$2")
  pbir -q rm "$P/nav_bar.Visual" -f >/dev/null 2>&1
  q add visual shape "$P" -n nav_bar -x "$x" -y 128 -w 96 -h 8
  q set "$P/nav_bar.Visual.shape.tileShape" --value line
  q set "$P/nav_bar.Visual.fill.show" --value false
  q set "$P/nav_bar.Visual.outline.show" --value true
  q set "$P/nav_bar.Visual.outline.weight" --value 3
  q set "$P/nav_bar.Visual.outline.lineColor" --json '{"solid":{"color":{"expr":{"ThemeDataColor":{"ColorId":2,"Percent":0}}}}}'
  q visuals title "$P/nav_bar.Visual" --no-show
  # with the container's default padding an 8 px shape draws nothing; with none the line shows (seen on the canvas)
  q visuals padding "$P/nav_bar.Visual" --top 0 --bottom 0 --left 0 --right 0
  q visuals general "$P/nav_bar.Visual" --altText "Marks the current page"
}

# nav_x I: the left edge of button I (1 to 11). Three groups by subject (LAY-04, grouped after the 2026-12-07 audit):
# group finance (Summary to Controls), NHS providers (three pages), workforce and forecasts (three pages). Buttons are
# 96 wide, 8 apart within a group and 56 apart between groups, so every edge falls on the 8 px grid (LAY-01) and the row
# runs from 24 to 1256. The header has no free row for group labels; the gaps carry the grouping.
nav_x() {
  local i="$1"
  if [ "$i" -le 5 ]; then echo $((24 + (i - 1) * 104))
  elif [ "$i" -le 8 ]; then echo $((592 + (i - 6) * 104))
  else echo $((952 + (i - 9) * 104)); fi
}

# nav_build PAGE: the eleven buttons built from nothing, all plain (done once, on the executive summary)
nav_build() {
  local page="$1" P="$R/$1.Page" i=0 entry target label name x
  pbir -q rm "$P/page_nav.Visual" -f >/dev/null 2>&1
  for i in 1 2 3 4 5 6 7 8 9 10 11; do pbir -q rm "$P/$(printf 'nav_%02d' "$i").Visual" -f >/dev/null 2>&1; done
  i=0
  for entry in "${NAV_PAGES[@]}"; do
    target="${entry%%|*}"; label="${entry##*|}"
    i=$((i + 1)); name=$(printf 'nav_%02d' "$i"); x=$(nav_x "$i")
    q add visual actionButton "$P" -n "$name" -x "$x" -y 96 -w 96 -h 32
    q visuals action "$P/$name.Visual" --type PageNavigation --target "$(page_id "$target")"
    q set "$P/$name.Visual.text.show" --value true
    q set "$P/$name.Visual.text.text" --value "$label"
    q set "$P/$name.Visual.text.fontSize" --value 10
    q set "$P/$name.Visual.text.horizontalAlignment" --value center
    q set "$P/$name.Visual.text.verticalAlignment" --value middle
    q visuals title "$P/$name.Visual" --no-show
    nav_style "$page" "$i" plain
  done
}

# nav_copy PAGE: the same buttons on another page, copied from the executive summary (a copy is much faster than a build),
# then the button of the page itself marked
nav_copy() {
  local page="$1" P="$R/$1.Page" i name
  pbir -q rm "$P/page_nav.Visual" -f >/dev/null 2>&1
  for i in 1 2 3 4 5 6 7 8 9 10 11; do
    name=$(printf 'nav_%02d' "$i")
    q cp "$R/Executive summary.Page/$name.Visual" "$P/$name.Visual" -f
  done
}

nav_mark() {
  local entry i=0
  for entry in "${NAV_PAGES[@]}"; do
    i=$((i + 1))
    if [ "${entry%%|*}" = "$1" ]; then nav_style "$1" "$i" current; nav_bar "$1" "$i"; fi
  done
}

# header_grid: the header of every page with one on the 8 px grid (LAY-01, LAY-03): title 24,0 776x48, basis line
# 24,48 1016x40, latest release card 1064,8 192x80, and on the drill-through pages the Back button 24,96 120x32 in the row
# the page buttons take elsewhere. The title and basis text boxes have different names on each page, so they are found by
# their position (y 0 and y 52 in the first build).
header_grid() {
  local entry page P v pos y t
  for page in "${NAV_PAGES[@]%%|*}" "Department detail" "Group detail"; do
    P="$R/$page.Page"
    q visuals position "$P/latest_release.Visual" --x 1064 --y 8 --width 192 --height 80
    # jq on Windows ends its lines with CR, which would stay on the names: strip it
    for v in $(pbir -q --output-format json ls "$P" 2>/dev/null | jq -r '.visuals[] | select(.type=="textbox") | .id' | tr -d '\r'); do
      pos=$(pbir -q visuals json "$P/$v.Visual" 2>/dev/null | jq -r '"\(.position.y) \(.position.x)"' | tr -d '\r')
      y="${pos%% *}"
      case "$y" in
        0) q visuals position "$P/$v.Visual" --x 24 --y 0 --width 776 --height 48 ;;
        52|48) q visuals position "$P/$v.Visual" --x 24 --y 48 --width 1016 --height 40 ;;
      esac
    done
    t=$(pbir -q --output-format json ls "$P" 2>/dev/null | jq -r '.visuals[] | select(.id=="btn_back") | .id' | tr -d '\r')
    [ -n "$t" ] && q visuals position "$P/btn_back.Visual" --x 24 --y 96 --width 120 --height 32
  done
}

# back_style: the Back button of the two drill-through pages is text-only like the page buttons (LAY-02, C15 withdrawn:
# its label identifies it). The label carries a left arrow (U+2190) so that it reads as a control without an outline; the
# alt text stays "Back", which a screen reader says without the arrow.
back_style() {
  local page
  for page in "Department detail" "Group detail"; do
    q set "$R/$page.Page/btn_back.Visual.outline.show" --value false
    q set "$R/$page.Page/btn_back.Visual.fill.show" --value false
    q set "$R/$page.Page/btn_back.Visual.text.text" --value "← Back"
  done
}

nav() {
  local entry
  nav_build "Executive summary"
  for entry in "${NAV_PAGES[@]}"; do
    [ "${entry%%|*}" = "Executive summary" ] || nav_copy "${entry%%|*}"
  done
  for entry in "${NAV_PAGES[@]}"; do nav_mark "${entry%%|*}"; done
  back_style
}

# ------------------------------------------------------------------------------------------------------- tooltips
# Report-page tooltips. A tooltip page is a small page of the type Tooltip; a visual points at it with
# visualTooltip.type = ReportPage and visualTooltip.section = the page's folder name, and Desktop filters the page to
# the point that is hovered. The figures on a tooltip page are measures that a DAX test covers (789 and 793).
P=""
card() { # NAME TITLE X Y W H FIELD ALT
  q add visual cardVisual "$P" -n "$1" -t "$2" -x "$3" -y "$4" -w "$5" -h "$6" -d "Data:$7"
  q visuals general "$P/$1.Visual" --altText "$8"
  q set "$P/$1.Visual.label.show" --value false
  q set "$P/$1.Visual.value.labelDisplayUnits" --value 1
  q set "$P/$1.Visual.value.fontSize" --value 16
}
tooltip_page() { # NAME
  P="$R/$1.Page"
  q add page "$P" -n "$1" --width 400 --height 300
  q rm "$P/Title.Visual" -f
  q pages set-tooltip "$P" --width 400 --height 300
}
page_filter() { # TABLE FIELD VALUE
  q add filter "$1" "$2" -p "$P" --values "$3"
}
visual_filter() { # VISUAL TABLE FIELD VALUE
  q add filter "$2" "$3" -v "$P/$1.Visual" --values "$4"
}
tooltips() {
  # the executive summary line: the year hovered, outturn and outturn in 2025-26 prices (test 789)
  tooltip_page "Tooltip outturn by year"
  page_filter "Display Unit" Unit '£bn'
  card year "Financial year" 8 8 384 60 "Fiscal Year.Financial Year" "The financial year under the pointer"
  card nominal "Outturn, all budgets" 8 76 188 100 "Fact Outturn.Outturn" "Outturn of the year under the pointer, in billions of pounds"
  card real "In 2025-26 prices" 204 76 188 100 "Fact Outturn.Outturn (real terms)" "Outturn of the year under the pointer in 2025-26 prices, in billions of pounds"
  q add subtitle "$P" "All budgets, in billions of pounds." --width 384
  q visuals rename "$P/Subtitle.Visual" --to tip_note -f
  q visuals position "$P/tip_note.Visual" --x 8 --y 188 --width 384 --height 60
  q visuals general "$P/tip_note.Visual" --altText "All budgets, in billions of pounds"
  # the variance bars: the group hovered, plan, outturn on the plan's basis, variance and variance % of 2024-25 (test 793)
  tooltip_page "Tooltip variance by group"
  page_filter "Fiscal Year" "Financial Year" 2024-25
  page_filter "Display Unit" Unit '£bn'
  card group "Spending Review group" 8 8 384 60 "Spending Review Group.Spending Review Group" "The Spending Review group under the pointer"
  card plan "Plan (DEL)" 8 76 188 100 "Fact Plan.Plan" "Plan of the group for 2024-25, in billions of pounds"
  card outturn "Outturn (plan basis)" 204 76 188 100 "Fact Outturn.Outturn (plan basis)" "Outturn of the group for 2024-25 on the basis of the plan, in billions of pounds"
  card variance "Variance" 8 184 188 100 "Fact Outturn.Comparison Amount" "Outturn on the plan basis less plan, in billions of pounds; below zero is below plan"
  card variance_pct "Variance %" 204 184 188 100 "Fact Outturn.Comparison Amount" "Variance as a percentage of plan"
  visual_filter variance "Scenario Comparison" Comparison Variance
  visual_filter variance_pct "Scenario Comparison" Comparison "Variance %"
}
# tooltip_fix: the first version of the two tooltip pages (320 x 240 with a stray title text box) corrected in place
tooltip_fix() {
  local P
  for n in "Tooltip outturn by year" "Tooltip variance by group"; do
    P="$R/$n.Page"
    q rm "$P/Title.Visual" -f
    q pages set-tooltip "$P" --width 400 --height 300
  done
  P="$R/Tooltip outturn by year.Page"
  q visuals position "$P/year.Visual" --x 8 --y 8 --width 384 --height 60
  q visuals position "$P/nominal.Visual" --x 8 --y 76 --width 188 --height 100
  q visuals position "$P/real.Visual" --x 204 --y 76 --width 188 --height 100
  q visuals position "$P/tip_note.Visual" --x 8 --y 188 --width 384 --height 60
  P="$R/Tooltip variance by group.Page"
  q visuals position "$P/group.Visual" --x 8 --y 8 --width 384 --height 60
  q visuals position "$P/plan.Visual" --x 8 --y 76 --width 188 --height 100
  q visuals position "$P/outturn.Visual" --x 204 --y 76 --width 188 --height 100
  q visuals position "$P/variance.Visual" --x 8 --y 184 --width 188 --height 100
  q visuals position "$P/variance_pct.Visual" --x 204 --y 184 --width 188 --height 100
}
# nav_ids: a page-navigation or drill-through button refers to a page by its name (the folder id), not by its display name.
# `pbir visuals action --target` writes whatever it is given, and it accepts the id, so every button is set again with the id.
page_id() { pbir pages json "$R/$1.Page" 2>/dev/null | jq -r .name | tr -d '\r'; }
nav_ids() {
  local entry page i target tid
  for entry in "${NAV_PAGES[@]}"; do
    page="${entry%%|*}"; i=0
    for e2 in "${NAV_PAGES[@]}"; do
      i=$((i + 1)); target="${e2%%|*}"; tid=$(page_id "$target")
      q visuals action "$R/$page.Page/$(printf 'nav_%02d' "$i").Visual" --type PageNavigation --target "$tid"
    done
  done
  q visuals action "$R/Variance.Page/btn_dept.Visual" --type Drillthrough --target "$(page_id "Department detail")"
  q visuals action "$R/Variance.Page/btn_group.Visual" --type Drillthrough --target "$(page_id "Group detail")"
}
tooltip_link() { # PAGE VISUAL TOOLTIP_PAGE
  local id
  id=$(pbir pages json "$R/$3.Page" 2>/dev/null | jq -r .name | tr -d '\r')
  q visuals tooltip "$R/$1.Page/$2.Visual" --type Canvas
  q set "$R/$1.Page/$2.Visual.visualTooltip.section" --value "$id"
}
tooltip_links() {
  # the executive summary's chart_year keeps its default tooltip since 2026-12-10 (it shows real terms only and no other page
  # shows the nominal series, so the nominal figure would be on hover only, ACC-04); the tooltip page stays for reuse
  tooltip_link "Variance" bar_variance_pct "Tooltip variance by group"
}

# -------------------------------------------------------------------------------------------------- page edits
# exec_labels was folded into build_report.sh exec_page when the page was redesigned (2026-12-08): the cards it
# relabelled were removed and the margin of the departments chart is set where the chart is built.

variance_finish() {
  local P="$R/Variance.Page" V="$R/Variance.Page/plan_check.Visual"
  # the reconciliation table: the measure in words (Plan Variance Check[Plan Measure Label]) instead of RAME, CAME, RDEL_EX_DEPN
  # (rebinding in the order of the columns), fixed column widths so that the verdict wraps instead of being cut off
  for f in "Plan Measure" "Variance Amount" "Variance Share" Verdict; do pbir -q visuals bind "$V" --remove "Values:Plan Variance Check.$f" >/dev/null 2>&1; done
  for f in "Plan Measure Label" "Variance Amount" "Variance Share" Verdict; do q visuals bind "$V" --add "Values:Plan Variance Check.$f"; done
  q set "$V.columnHeaders.columnAdjustment" --value fixedWidth
  q set "$V.columnWidth.field(Plan Variance Check.Spending Review Group).value" --value 130
  q set "$V.columnWidth.field(Plan Variance Check.Plan Measure Label).value" --value 140
  q set "$V.columnWidth.field(Plan Variance Check.Variance Amount).value" --value 75
  q set "$V.columnWidth.field(Plan Variance Check.Variance Share).value" --value 60
  q set "$V.columnWidth.field(Plan Variance Check.Verdict).value" --value 390
  # favourable and adverse are not told by colour alone: the bars carry their values (the sign is the direction)
  q visuals title "$P/bar_variance_pct.Visual" --text "DEL variance % by Spending Review group (below plan is favourable: blue; above plan is adverse: orange)"
  q visuals labels "$P/bar_variance_pct.Visual" --show
  q set "$P/bar_variance_pct.Visual.categoryAxis.maxMarginFactor" --value 40
  q visuals labels "$P/wf_plan_outturn.Visual" --show
  q visuals general "$P/bar_variance_pct.Visual" --altText "Bar chart of the DEL variance as a percentage of plan for each Spending Review group in 2024-25. Each bar carries its value; a negative value is below plan (favourable, blue) and a positive value is above plan (adverse, orange)"
}

nhs_finish() {
  # clearer column headings (display names of the fields only)
  q fields rename "$R" "Fact TAC.TAC Opening less Prior Year Closing" "Opening minus last year's close"
  q fields rename "$R" "Fact TAC.TAC Restatement" "Restated, lines in both files"
  # the note on the elimination page was cut off: the keyed-values table gives it 24 points
  local P="$R/NHS elimination control.Page"
  q visuals position "$P/el_keyed.Visual" --x 784 --y 468 --width 472 --height 136
  q visuals position "$P/el_note.Visual" --x 784 --y 612 --width 472 --height 84
}

forecast_colours() {
  # Desktop drew the method series of the forecast accuracy page in its own pastel palette. One colour per method, the
  # theme's own data colours (all pass 3:1 against white in evidence/report/contrast.csv)
  local P="$R/Forecast accuracy.Page" v m c
  for v in fc_chart_all fc_chart_excl fc_chart_bias fc_chart_pay; do
    for mc in "Department=#0072B2" "Run rate=#D55E00" "Seasonal=#009E73" "FTE x cost=#8E5EA2"; do
      m="${mc%%=*}"; c="${mc#*=}"
      if [ "$v" != fc_chart_pay ] && [ "$m" = "FTE x cost" ]; then continue; fi
      q set "$P/$v.Visual.dataPoint.series(Forecast Method.Method=$m).fill" --value "$c"
    done
  done
}

case "${1:-}" in
  forecast_colours) forecast_colours ;;
  theme) theme ;;
  theme_redesign) theme_redesign ;;
  nav) nav ;;
  header_grid) header_grid ;;
  variance_finish) variance_finish ;;
  nhs_finish) nhs_finish ;;
  tooltips) tooltips ;;
  tooltip_fix) tooltip_fix ;;
  nav_ids) nav_ids ;;
  tooltip_links) tooltip_links ;;
  nav_build) nav_build "$2" ;;
  nav_copy) nav_copy "$2" ;;
  nav_mark) nav_mark "$2" ;;
  nav_style) nav_style "$2" "$3" "$4" ;;
  nav_bar) nav_bar "$2" "$3" ;;
  back_style) back_style ;;
  *) echo "usage: finish_report.sh theme|theme_redesign|nav|header_grid|variance_finish|nhs_finish|tooltips|tooltip_links|nav_build|nav_copy|nav_mark|nav_style|nav_bar|back_style" >&2; exit 2 ;;
esac
cat "$ERR" 2>/dev/null | head -20
