#!/usr/bin/env bash
# Builds the pages of model/UKGroupFinance.Report with the pbir CLI, one function per page. It is the record of how the
# report was made: no report file is edited by hand. Run from Git Bash, from anywhere, with the theme already applied
# (pbir theme apply-template UKGroupFinance.Report ukfr-finance):
#
#   bash tools/build_report.sh exec          # build one page (the page must not exist yet)
#   bash tools/build_report.sh all           # every page, in order
#   bash tools/build_report.sh filters       # the report-level filter on the plan measure (see report_filters)
#
# Moving a visual next to another trips pbir's overlap check part-way, so the script runs with PBIR_ALLOW_OVERLAP=1;
# `pbir validate --qa` is run afterwards and decides.
set -u
cd "$(dirname "$0")/../model"
export PBIR_ALLOW_OVERLAP=1
R="UKGroupFinance.Report"
ERR="${TMPDIR:-/tmp}/build_report.err"
: >"$ERR"
P=""

# --------------------------------------------------------------------------------------------------- helpers
q() { pbir -q "$@" >/dev/null 2>>"$ERR" || echo "FAILED: pbir $*" >&2; }

# page_new NAME: a page of 1280 x 720 with its automatic title removed (header() builds the header)
page_new() {
  P="$R/$1.Page"
  q add page "$P" -n "$1" --width 1280 --height 720
  q rm "$P/*.Visual" -f
}

# header TITLE SUBTITLE [nav]: title, subtitle, latest release label and, unless nav is 'no', the page navigator
header() {
  q add title "$P" "$1" --width 780
  q add subtitle "$P" "$2" --width 1020
  q visuals rename "$P/Title.Visual" --to page_title -f
  q visuals rename "$P/Subtitle.Visual" --to page_subtitle -f
  # on the 8 px grid (LAY-01); tools/finish_report.sh header_grid moved the pages built before this to the same places
  q visuals position "$P/page_title.Visual" --x 24 --y 0 --width 776 --height 48
  q visuals position "$P/page_subtitle.Visual" --x 24 --y 48 --width 1016 --height 40
  q visuals general "$P/page_title.Visual" --altText "Page title: $1"
  q visuals general "$P/page_subtitle.Visual" --altText "Page basis: $2"
  card latest_release "Latest release" 1064 8 192 80 "Fact Outturn.Latest Release in View" \
    "The month of the latest OSCAR in-year release loaded into the model" 16
  if [ "${3:-nav}" != "no" ]; then
    q add visual pageNavigator "$P" -n page_nav -x 24 -y 92 -w 1232 -h 36
    q visuals general "$P/page_nav.Visual" --altText "Page navigation buttons, one for each page of the report"
  fi
}

# text NAME X Y W H TEXT: a static text box (pbir writes its text at 14 points, grey)
text() {
  q add subtitle "$P" "$6" --width "$4"
  q visuals rename "$P/Subtitle.Visual" --to "$1" -f
  q visuals position "$P/$1.Visual" --x "$2" --y "$3" --width "$4" --height "$5"
  q visuals general "$P/$1.Visual" --altText "$6"
}

# card NAME TITLE X Y W H FIELD ALT [SIZE] [wrap]: a new-card visual on one field (Table.Field). The value shows in the
# unit the Display Unit calculation group gives it (no card display units), at SIZE points; wrap lets a text value
# run over several lines.
card() {
  q add visual cardVisual "$P" -n "$1" -t "$2" -x "$3" -y "$4" -w "$5" -h "$6" -d "Data:$7"
  q visuals general "$P/$1.Visual" --altText "$8"
  q set "$P/$1.Visual.label.show" --value false
  q set "$P/$1.Visual.value.labelDisplayUnits" --value 1
  q set "$P/$1.Visual.value.fontSize" --value "${9:-20}"
  if [ "${10:-}" = "wrap" ]; then
    q set "$P/$1.Visual.value.textWrap" --value true
    q set "$P/$1.Visual.value.horizontalAlignment" --value left
  fi
}

# vf VISUAL TABLE FIELD VALUE...: a visual-level filter that fixes the values (never a slicer selection)
vf() {
  local v="$1" t="$2" f="$3"; shift 3
  q add filter "$t" "$f" -v "$P/$v.Visual" --values "$1"
  if [ "$#" -gt 1 ]; then
    local args=() x
    for x in "$@"; do args+=(--values "$x"); done
    q filters set "$P/$v.Visual/$t.$f.Filter" "${args[@]}"
  fi
}

# pf TABLE FIELD VALUE...: a page-level filter that fixes the values
pf() {
  local t="$1" f="$2"; shift 2
  pbir -q rm "$P/$t.$f.Filter" -f >/dev/null 2>&1
  q add filter "$t" "$f" -p "$P" --values "$1"
  if [ "$#" -gt 1 ]; then
    local args=() x
    for x in "$@"; do args+=(--values "$x"); done
    q filters set "$P/$t.$f.Filter" "${args[@]}"
  fi
}

# visual TYPE NAME TITLE X Y W H ALT DATA...: a chart or table with its data bindings (Role:Table.Field)
visual() {
  local type="$1" name="$2" title="$3" x="$4" y="$5" w="$6" h="$7" alt="$8"; shift 8
  local args=() d
  for d in "$@"; do args+=(-d "$d"); done
  q add visual "$type" "$P" -n "$name" -t "$title" -x "$x" -y "$y" -w "$w" -h "$h" "${args[@]}"
  q visuals general "$P/$name.Visual" --altText "$alt"
}

# badge NAME X Y W H ALT FY: the plan badge, a one-column table whose text wraps (a card clips a long text)
badge() {
  visual tableEx "$1" "" "$2" "$3" "$4" "$5" "$6" "Values:Fact Plan.Plan Source and Grain"
  q visuals title "$P/$1.Visual" --no-show
  q set "$P/$1.Visual.values.wordWrap" --value true
  q set "$P/$1.Visual.values.fontSize" --value "${8:-10}"
  q set "$P/$1.Visual.columnHeaders.fontSize" --value "${8:-10}"
  vf "$1" "Fiscal Year" "Financial Year" "$7"
}

# button NAME LABEL X Y W H TYPE [TARGET]: an action button (Back, PageNavigation or Drillthrough)
button() {
  q add visual actionButton "$P" -n "$1" -x "$3" -y "$4" -w "$5" -h "$6"
  q visuals action "$P/$1.Visual" --type "$7" ${8:+--target "$8"}
  q set "$P/$1.Visual.text.show" --value true
  q set "$P/$1.Visual.text.text" --value "$2"
  q visuals title "$P/$1.Visual" --no-show
  q visuals general "$P/$1.Visual" --altText "$2"
}

# ------------------------------------------------------------------------------------------------------ pages
BN='£bn'
MN='£m'
CMP="Fact Outturn.Comparison Amount"

# report_filters: one report-level filter that every page obeys. The plan measure is resource DEL excluding depreciation or
# capital DEL, the voted limits. Departmental AME is a forecast (PESA), and the in-year outturn of AME is a first look that
# lacks the year-end provisions, impairments and pension entries, so an AME variance is not an underspend and is
# reconciled on the Variance page instead of being added to the headline (docs/reconciliation.md).
report_filters() {
  pbir -q rm "$R/Fact Plan.Plan Measure.Filter" -f >/dev/null 2>&1
  q add filter "Fact Plan" "Plan Measure" -r "$R" --values RDEL_EX_DEPN
  q filters set "$R/Fact Plan.Plan Measure.Filter" --values RDEL_EX_DEPN --values CDEL
}

# exec_page: the executive summary, redesigned after the design-rule audit of 2026-12-07 (docs/audits/). Three panels
# instead of eleven cards (KPI-01): the full year against plan, the year to date against the phased plan, and total
# spend. Each panel is a callout card (the one number to read) above three small tiles (its supporting values). Everything
# sits on the 8 px grid (LAY-01). Each variance callout has its status word beside it, from the status measures (VAR-04,
# VAR-06, model item B2); status colour waits for B3.
#
# Why tiles and not reference labels: a new card written through pbir carries one reference label (a second one under
# another id is not drawn), and a card with several fields shares one set of filters. A filter Comparison = Variance %
# turns the Display Unit scaling off for every measure in the visual, and the Rows role on Control Budget drew one empty
# header. One card per tile gives each value its own filter, from the measures that exist (tested 2026-12-08).
#
# Panel geometry (review of 2026-12-10): each panel is a heading at y 184 (72 high, room for a title and two subtitle
# lines), a callout without a title at y 256 (56 high) and three tiles at y 320 (56 high), all from the same left edge and
# with no inner padding. The heading has a fixed height, so the three callout values sit on one baseline however many lines
# a subtitle takes (LAY-01). The panels are not grouped in the Selection pane: Desktop stores a group member's position
# relative to the group's corner, and pbir validate reads it as a page position and reports overlaps that are not on the
# canvas (tested 2026-12-10, docs/spikes/pbir_group_offsets.md).
#
# panel_head NAME X TITLE_MEASURE SUBTITLE: the panel heading, a new card with no value and no label whose container title
# and subtitle carry the text. The title is a measure (Table.Measure), so the year and period move with the latest
# release (model item B4); the subtitle is a measure when it starts with "m:", otherwise a fixed text. A shape has no
# query, so a measure on its title showed nothing new (2026-12-10); a card has one. The card is bound to its title
# measure only so that it has a query; the value is not shown
panel_head() {
  q add visual cardVisual "$P" -n "$1" -x "$2" -y 184 -w 400 -h 72 -d "Data:$3"
  q set "$P/$1.Visual.value.show" --value false
  q set "$P/$1.Visual.label.show" --value false
  nopad "$1"
  q visuals title "$P/$1.Visual" --show --fontSize 12 --bold
  q visuals cf "$P/$1.Visual" --measure "title.text $3"
  case "$4" in
    m:*) q visuals subtitle "$P/$1.Visual" --show --fontSize 10
         q visuals cf "$P/$1.Visual" --measure "subTitle.text ${4#m:}" ;;
    *) q visuals subtitle "$P/$1.Visual" --show --text "$4" --fontSize 10 ;;
  esac
  q set "$P/$1.Visual.subTitle.titleWrap" --value true
  q visuals general "$P/$1.Visual" --altText "$5"
}
# nopad VISUAL: no inner padding on a new card. Uniform padding 0 still left the value about 12 px in from the visual's
# edge; individual margins of 0 put it about 9 px in, level with the container title of a heading card, which the card's
# padding does not move (`visuals padding` on a new card writes the card's own padding, not the container's). Measured on
# the capture with tools/check_exec_alignment.ps1, 2026-12-11
nopad() {
  q set "$P/$1.Visual.padding.paddingSelection" --value Custom
  q set "$P/$1.Visual.padding.paddingUniform" --value 0
  q visuals padding "$P/$1.Visual" --left 0 --top 0 --bottom 0 --right 0
}
# callout NAME X FIELD ALT [PRECISION] [WIDTH]: the callout of a panel, 400 x 56 at y 256 (168 wide where a status word
# stands beside it: "-£99.9bn" is 157 px at 28 pt, measured with GDI+ on 2026-12-11; a variance of £100bn or more would not
# fit, and the DEL plan makes that implausible), no title (the heading names it). The
# alt text carries the heading's title, period and plan source, because the heading is left out of the tab order (ACC-01,
# KPI-03); it holds no figure, which would go out of date at the next release
callout() {
  q add visual cardVisual "$P" -n "$1" -x "$2" -y 256 -w "${6:-400}" -h 56 -d "Data:$3"
  q visuals title "$P/$1.Visual" --no-show
  q visuals general "$P/$1.Visual" --altText "$4"
  q set "$P/$1.Visual.label.show" --value false
  q set "$P/$1.Visual.value.labelDisplayUnits" --value 1
  q set "$P/$1.Visual.value.fontSize" --value 28
  # TXT-01: one decimal place on panels 1 and 2, whole billions on panel 3 (precision over the Display Unit format string,
  # seen on the canvas 2026-12-08)
  q set "$P/$1.Visual.value.labelPrecision" --value "${5:-1}"
  q set "$P/$1.Visual.value.horizontalAlignment" --value left
  nopad "$1"
}
# status NAME X FIELD ALT: the status word of a panel (Under plan: forecasting risk, Under plan, On plan, Over plan), 232 x
# 56 at y 256 beside a 168-wide callout, ending at the panel's right edge, from a status measure (model item B2), never a
# typed word (GOV-01). The longest word is 225 px at 14 pt (GDI+, 2026-12-11); a new card does not wrap its value
status() {
  q add visual cardVisual "$P" -n "$1" -x "$2" -y 256 -w 232 -h 56 -d "Data:$3"
  q visuals title "$P/$1.Visual" --no-show
  q visuals general "$P/$1.Visual" --altText "$4"
  q set "$P/$1.Visual.label.show" --value false
  q set "$P/$1.Visual.value.fontSize" --value 14
  q set "$P/$1.Visual.value.horizontalAlignment" --value left
  nopad "$1"
}
# tile NAME X FIELD LABEL ALT [PRECISION]: one supporting value under a callout, 128 x 56 at y 320, its label above its
# value. A label holds about 17 characters at 10 points (text wrap is not applied), hence the short labels
tile() {
  q add visual cardVisual "$P" -n "$1" -x "$2" -y 320 -w 128 -h 56 -d "Data:$3"
  q visuals title "$P/$1.Visual" --no-show
  q visuals general "$P/$1.Visual" --altText "$5"
  q set "$P/$1.Visual.value.labelDisplayUnits" --value 1
  q set "$P/$1.Visual.value.fontSize" --value 14
  q set "$P/$1.Visual.value.labelPrecision" --value "${6:-1}"
  q set "$P/$1.Visual.value.horizontalAlignment" --value left
  nopad "$1"
  q set "$P/$1.Visual.label.show" --value true
  q set "$P/$1.Visual.label.fontSize" --value 10
  q set "$P/$1.Visual.label.position" --value aboveValue
  q set "$P/$1.Visual.label.textWrap" --value true
  q set "$P/$1.Visual.label.horizontalAlignment" --value left
  q set "$P/$1.Visual.label.field($3).text" --value "$4"
}
exec_page() {
  # the first page is the page the project started with ("Home"); it keeps its folder (5393f0f5d397e4d8, which every page
  # button targets) and takes the new name
  P="$R/Executive summary.Page"
  pbir ls "$R" 2>/dev/null | grep -q "Home.Page" && q set "$R/Home.Page.displayName" --value "Executive summary"
  # a glob such as "$P/*.Visual" matches nothing on a page name with spaces, so every visual is removed by name; the page
  # filters are replaced one by one by pf
  local v
  for v in $(pbir -q --output-format json ls "$P" 2>/dev/null | jq -r '.visuals[].id' | tr -d '\r'); do
    q rm "$P/$v.Visual" -f
  done
  header "UK Group Finance: executive summary" \
    "GBP billions, nominal unless a chart title gives a price base; departments on the current structure; plan is DEL" no
  pf "Display Unit" Unit "$BN"

  # the headline sentence (MSG-02, model item B7) in the band kept for it, y 136 to 176: one line of 12 point regular text
  # from the measure Headline Message. Its longest form is 153 characters, 1,101 px wide at 12 points against 1,216 px
  # usable; 14 points would need 1,284 px (measured with GDI+, tests 802 and stress_exec_summary)
  q add visual cardVisual "$P" -n headline -x 24 -y 136 -w 1232 -h 40 -d "Data:Fact Outturn.Headline Message"
  q visuals title "$P/headline.Visual" --no-show
  q set "$P/headline.Visual.label.show" --value false
  q set "$P/headline.Visual.value.fontSize" --value 12
  q set "$P/headline.Visual.value.fontFamily" --value "Segoe UI"
  q set "$P/headline.Visual.value.bold" --value false
  q set "$P/headline.Visual.value.horizontalAlignment" --value left
  nopad headline
  q visuals general "$P/headline.Visual" --altText "Headline: the last full year against plan and the year to date against the phased plan, with the status of each"

  # every panel and chart filters on the reporting position of the latest release (model item B4: Is Last Full Year, Is
  # Year To Date, Is Closed Year, set in SQL from the latest release), not on a fixed year, so the page moves with the next
  # release and cannot disagree with its headline (test 779)

  # panel 1: the latest full year against the published plan (DEL). Supporting values in the order variance %, plan,
  # outturn (VAR-02)
  panel_head p1_head 24 "Fact Outturn.Full Year Panel Title" "m:Fact Outturn.Full Year Panel Subtitle" \
    "Panel heading: variance to plan, last full year, DEL, with the plan source"
  callout p1_variance 24 "$CMP" \
    "Variance to plan, DEL, last full year, against that year's plan; below zero is under plan; the value is shown on the card" 1 168
  vf p1_variance "Scenario Comparison" Comparison Variance
  status p1_status 192 "Fact Plan.Plan Status Word" "Status of the last full year against plan: under plan, under plan with a forecasting risk, on plan or over plan"
  tile p1_pct 24 "$CMP" "Variance %" "Variance to plan as a percentage of the plan, DEL, last full year"
  vf p1_pct "Scenario Comparison" Comparison "Variance %"
  tile p1_plan 160 "Fact Plan.Plan" "Plan (DEL)" "Plan, DEL, last full year"
  tile p1_basis 296 "Fact Outturn.Outturn (plan basis)" "Outturn (DEL)" \
    "Outturn on the basis the plan is published on, DEL, last full year"
  for v in p1_variance p1_status p1_pct p1_plan p1_basis; do vf "$v" "Fiscal Year" "Is Last Full Year" true; done

  # panel 2: the year to date against the derived phased plan (DEL), filtered on Is Year To Date (periods 0 to the latest
  # period of the current year) with no YTD calculation item. The subtitle reads Plan Source and Grain at the current
  # year, so the month filter that made it say the plan is blank (model item B12) does not reach it. After a year-end
  # release no period is in the year to date: the title says so, the subtitle says where the closed year is, and the
  # cards show a dash
  panel_head p2_head 440 "Fact Outturn.Year to Date Panel Title" "m:Fact Outturn.Year to Date Panel Subtitle" \
    "Panel heading: variance to the derived phased plan, year to date of the latest release, DEL, with the plan source"
  callout p2_variance 440 "Fact Plan Phased (derived).Variance to Phased Plan" \
    "Variance to phased plan, DEL, year to date of the latest release, against the current year's plan with derived monthly phasing; below zero is under plan; the value is shown on the card" 1 168
  status p2_status 608 "Fact Plan Phased (derived).Phased Plan Status Word" "Status of the year to date against the phased plan: under plan, under plan with a forecasting risk, on plan or over plan"
  q set "$P/p2_variance.Visual.visualHeaderTooltip.text" --value "The phased plan is derived, not published: each month gets the share of the year's plan that the same month had of the previous year's outturn, or one twelfth where there is no positive prior-year outturn (sql/dw/555_plan_phasing_profile.sql)."
  tile p2_pct 440 "Fact Plan Phased (derived).Variance to Phased Plan %" "Variance %" \
    "Variance to the derived phased plan as a percentage, DEL, year to date of the latest release"
  tile p2_phased 576 "Fact Plan Phased (derived).Plan (phased)" "Phased plan" \
    "Derived phased plan, DEL, year to date of the latest release"
  tile p2_basis 712 "Fact Outturn.Outturn (plan basis)" "Outturn (DEL)" \
    "Outturn on the basis the plan is published on, DEL, year to date of the latest release"
  for v in p2_variance p2_status p2_pct p2_phased p2_basis; do
    vf "$v" "Fiscal Period" "Is Year To Date" true
    q set "$P/$v.Visual.value.showBlankAs" --value "–"
  done

  # panel 3: total spend of all budgets and its split by control budget (each tile the same measure, its own filter), in
  # whole billions so that the parts add to the total as printed (TXT-01). The split is a breakdown, which KPI-01 wants as
  # a chart: model item B16 replaces it with the prior-year comparison
  panel_head p3_head 856 "Fact Outturn.Outturn Panel Title" "All budgets; not comparable with the DEL plan" \
    "Panel heading: outturn of all budgets, last full year"
  callout p3_outturn 856 "Fact Outturn.Outturn" \
    "Outturn of all budgets (DEL, AME and non-budget), last full year, not comparable with the DEL plan; the value is shown on the card" 0
  tile p3_del 856 "Fact Outturn.Outturn" "DEL (all budgets)" "Outturn in departmental expenditure limits, all DEL budgets, last full year" 0
  vf p3_del "Control Budget" "Control Budget" DEL
  tile p3_ame 992 "Fact Outturn.Outturn" "AME" "Outturn in annually managed expenditure, last full year" 0
  vf p3_ame "Control Budget" "Control Budget" AME
  tile p3_nonbudget 1128 "Fact Outturn.Outturn" "Non-budget" "Outturn outside the control budgets, last full year" 0
  vf p3_nonbudget "Control Budget" "Control Budget" Non-budget
  for v in p3_outturn p3_del p3_ame p3_nonbudget; do vf "$v" "Fiscal Year" "Is Last Full Year" true; done

  # the charts (y 392, h 288)
  # outturn by year in real terms only, as labelled columns (review of 2026-12-10): eight periods are columns (CHT-01), the
  # labels replace the value axis, gridlines, axis title and legend (CHT-04), one series on one axis from zero (CHT-05), and
  # the title states the price base (CHT-10). The columns take the first data colour of the theme, the actual grey (VAR-01,
  # COL-01). Labels in whole billions: four digits where a value needs one to stay in billions (TXT-01). The default tooltip
  # shows the year and the value: the report-page tooltip with the nominal figure is no longer linked here, because no other
  # page shows nominal outturn by year and a figure must not be on hover only (ACC-04)
  visual clusteredColumnChart chart_year "Outturn by year, all budgets, in real terms" 24 392 520 288 \
    "Column chart of outturn of all budgets by financial year, every closed year, in real terms at the price base the title names, in billions of pounds; each column is labelled with its value" \
    "Category:Fiscal Year.Financial Year" "Y:Fact Outturn.Outturn (real terms)"
  vf chart_year "Fiscal Year" "Is Closed Year" true
  # the title names the price base from the Deflator table ([Price Base Year], review of 2026-12-11), never a typed year
  q visuals cf "$P/chart_year.Visual" --measure "title.text Fact Outturn.Trend Chart Title"
  q visuals sort "$P/chart_year.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  q visuals labels "$P/chart_year.Visual" --show
  q set "$P/chart_year.Visual.labels.labelDisplayUnits" --value 1
  q set "$P/chart_year.Visual.labels.labelPrecision" --value 0
  q set "$P/chart_year.Visual.valueAxis.show" --value false
  q set "$P/chart_year.Visual.valueAxis.start" --value 0
  q set "$P/chart_year.Visual.valueAxis.showAxisTitle" --value false
  q set "$P/chart_year.Visual.valueAxis.gridlineShow" --value false
  q set "$P/chart_year.Visual.categoryAxis.showAxisTitle" --value false
  q set "$P/chart_year.Visual.categoryAxis.fontSize" --value 10
  q set "$P/chart_year.Visual.legend.show" --value false
  visual clusteredBarChart chart_dept "Ten largest departments" 560 392 696 288 \
    "Bar chart of the ten departments of the current structure with the largest outturn in the last full year, in billions of pounds, largest first" \
    "Category:Department (current structure).Department" "Y:Fact Outturn.Outturn (current structure)"
  q visuals cf "$P/chart_dept.Visual" --measure "title.text Fact Outturn.Department Chart Title"
  vf chart_dept "Fiscal Year" "Is Last Full Year" true
  q add filter "Department (current structure)" Department -v "$P/chart_dept.Visual" --type TopN --n 10 --by-table "Fact Outturn" --by-field "Outturn (current structure)"
  q visuals labels "$P/chart_dept.Visual" --show
  q set "$P/chart_dept.Visual.labels.labelDisplayUnits" --value 1
  # TXT-01: at most three significant digits in a chart, so whole billions on the bars
  q set "$P/chart_dept.Visual.labels.labelPrecision" --value 0
  q set "$P/chart_dept.Visual.valueAxis.show" --value false
  q set "$P/chart_dept.Visual.categoryAxis.maxMarginFactor" --value 45
  # a click on a chart must not change the headline numbers or the release in the header, and the charts do not filter
  # each other (the departments chart is fixed to the last full year, so a click on another year would empty it). --disable-from
  # fails on this page (pbir cannot find the text boxes whose internal name differs from their folder), so the pairs are
  # named
  q pages interactions "$P" --source chart_year,chart_dept --target latest_release,headline,p1_head,p2_head,p3_head,p1_variance,p1_status,p1_pct,p1_basis,p1_plan,p2_variance,p2_status,p2_pct,p2_basis,p2_phased,p3_outturn,p3_del,p3_ame,p3_nonbudget --type NoFilter
  q pages interactions "$P" --source chart_year --target chart_dept --type NoFilter
  q pages interactions "$P" --source chart_dept --target chart_year --type NoFilter

  # sources and definitions (TXT-05), at 10 points. A text box keeps the 14 points pbir writes into its text runs and the
  # shape's own text was not drawn, so the footnote is the title of an empty shape (tested 2026-12-08)
  local foot="Source: HM Treasury OSCAR II and GDP deflators. Years run April to March; phased plan derived. DEL: departmental expenditure limits; AME: annually managed expenditure."
  q add visual shape "$P" -n footnote -x 24 -y 688 -w 1232 -h 24
  q set "$P/footnote.Visual.fill.show" --value false
  q set "$P/footnote.Visual.outline.show" --value false
  q visuals title "$P/footnote.Visual" --show --text "$foot" --fontSize 10 --fontColor "#4B5563"
  q visuals general "$P/footnote.Visual" --altText "$foot"
}

pnl_page() {
  page_new "P&L statement"
  header "UK Group Finance: P&L statement" \
    "GBP millions, nominal; 2025-26 against 2024-25; the plan comparison is on the Variance page"
  pf "Fiscal Year" "Financial Year" 2025-26
  pf "Display Unit" Unit "$MN"
  # the 39 lines do not fit one matrix at a readable size, so the statement is two matrices that split at line 200
  # (net resource expenditure). Both show the amount and the prior year. The plan columns were dropped: the plan is
  # published for the net lines and the total only, and the total adds DEL limits to an AME forecast, so a variance on
  # it is a mismatch of bases, not an underspend. The comparison by group, reconciled, is on the Variance page.
  local m x w title op
  for m in pnl_left pnl_right; do
    if [ "$m" = "pnl_left" ]; then
      visual pivotTable "$m" "Income and resource expenditure" 24 136 480 444 \
        "Matrix of the income and resource expenditure lines of the group statement for 2025-26, with the amount and the amount a year earlier" \
        "Rows:Statement Line.Line" "Values:Fact Outturn.Statement Amount" "Values:Fact Outturn.Statement Amount PY (OFFSET)"
      op=LessThanOrEqual
    else
      visual pivotTable "$m" "Capital, other items and net expenditure" 520 136 736 444 \
        "Matrix of the capital, other and total lines of the group statement for 2025-26, with the amount and the amount a year earlier" \
        "Rows:Statement Line.Line" "Values:Fact Outturn.Statement Amount" "Values:Fact Outturn.Statement Amount PY (OFFSET)"
      op=GreaterThan
    fi
    q add filter "Statement Line" "Sort Order" -v "$P/$m.Visual" --type Advanced --operator "$op" --values 200
    q visuals sort "$P/$m.Visual" -f "Statement Line.Line" -d Ascending
    q visuals show-all "$P/$m.Visual" --role Rows
    q set "$P/$m.Visual.subTotals.rowSubtotals" --value false
    for o in values rowHeaders columnHeaders; do q set "$P/$m.Visual.$o.fontSize" --value 9; done
    q set "$P/$m.Visual.values.fontSize" --value 8
    q set "$P/$m.Visual.rowHeaders.wordWrap" --value true
  done
  # short column headings (the measures keep their model names; only this report's headings change)
  q fields rename "$R" "Fact Outturn.Statement Amount" "Outturn"
  q fields rename "$R" "Fact Outturn.Statement Amount PY (OFFSET)" "Prior year"
  text pnl_note 24 588 1232 108 "No plan columns here. The plan is published for the net lines and the total only, and the total adds DEL limits to an AME forecast, so a variance on it is a mismatch of bases. The comparison by Spending Review group, with its reconciliation, is on the Variance page."
}

variance_page() {
  page_new "Variance"
  header "UK Group Finance: outturn against plan" \
    "GBP billions, 2024-25; DEL; variance is outturn on the plan basis less plan"
  pf "Fiscal Year" "Financial Year" 2024-25
  pf "Display Unit" Unit "$BN"
  visual waterfallChart wf_plan_outturn "From outturn to plan: the gap by Spending Review group (DEL)" 24 140 612 264 \
    "Waterfall chart with Plan and Outturn as the two categories and the Spending Review groups as the breakdown, in billions of pounds, for the DEL plan of 2024-25" \
    "Category:Scenario.Scenario" "Breakdown:Spending Review Group.Spending Review Group" "Y:Fact Plan.Plan and Outturn by Scenario"
  vf wf_plan_outturn "Scenario" Scenario Plan Outturn
  q set "$P/wf_plan_outturn.Visual.valueAxis.labelDisplayUnits" --value 1
  q visuals sort "$P/wf_plan_outturn.Visual" -f "Scenario.Scenario" -d Ascending
  visual clusteredBarChart bar_variance_pct "DEL variance % by Spending Review group (blue favourable, orange adverse)" 652 140 604 264 \
    "Bar chart of the DEL variance as a percentage of plan for each Spending Review group in 2024-25, blue where below plan and orange where above" \
    "Category:Spending Review Group.Spending Review Group" "Y:Fact Outturn.Comparison Amount"
  vf bar_variance_pct "Scenario Comparison" Comparison "Variance %"
  q visuals sort "$P/bar_variance_pct.Visual" -f "Fact Outturn.Comparison Amount" -d Ascending
  q visuals cf "$P/bar_variance_pct.Visual" --rules --field "Fact Outturn.Comparison Amount" --rule "gt 0 bad" --rule "lte 0 good" --on dataPoint.fill
  # the reconciliation: every variance of 2024-25 that is not simply ok, with the cause the audit names (GBP thousands)
  visual tableEx plan_check "Plan variances of 2024-25 that need a reason, and the reason (GBP thousands; DEL and AME)" 24 412 832 284 \
    "Table of the 2024-25 plan variances that are explained, fixed or unexplained, by Spending Review group and plan measure, with the variance, its percentage and the verdict with its reason" \
    "Values:Plan Variance Check.Spending Review Group" "Values:Plan Variance Check.Plan Measure" "Values:Plan Variance Check.Variance Amount" \
    "Values:Plan Variance Check.Variance Share" "Values:Plan Variance Check.Verdict"
  vf plan_check "Plan Variance Check" "Financial Year" 2024-25
  vf plan_check "Plan Variance Check" "Verdict Class" explained fixed unexplained
  q set "$P/plan_check.Visual.total.totals" --value false
  q set "$P/plan_check.Visual.values.fontSize" --value 8
  q set "$P/plan_check.Visual.values.wordWrap" --value true
  q set "$P/plan_check.Visual.columnHeaders.fontSize" --value 8
  q visuals sort "$P/plan_check.Visual" -f "Plan Variance Check.Variance Amount" -d Ascending
  badge var_badge 872 412 384 76 "The plan source and the grain it is published at for 2024-25, DEL" 2024-25
  text var_note 872 496 384 140 "DEL only. AME is a forecast, so it is reconciled in the table, not added to the headline. SIA: plan, no outturn. Home Office: fee income missing in-year."
  button btn_dept "Department detail" 872 648 184 40 Drillthrough "Department detail"
  button btn_group "Group detail" 1072 648 184 40 Drillthrough "Group detail"
}

dept_page() {
  page_new "Department detail"
  header "Department detail" "GBP millions, 2025-26; current structure; opens by drill-through (capture shows all)" no
  q pages drillthrough "$P" --table "Department (current structure)" --field Department
  q pages hide "$P"
  pf "Fiscal Year" "Financial Year" 2025-26
  pf "Display Unit" Unit "$MN"
  button btn_back "Back" 24 92 120 36 Back
  visual clusteredColumnChart dept_months "Outturn by month (period 0 is not allocated to a month)" 24 140 744 280 \
    "Column chart of outturn by month of 2025-26 on the current department structure, in millions of pounds" \
    "Category:Fiscal Period.Period" "Y:Fact Outturn.Outturn (current structure)"
  q visuals sort "$P/dept_months.Visual" -f "Fiscal Period.Period" -d Ascending
  q set "$P/dept_months.Visual.valueAxis.labelDisplayUnits" --value 1
  card dept_ytd "Year to date (period 12)" 784 140 232 84 "Fact Outturn.Outturn (current structure)" "Outturn of 2025-26 year to date at period 12 in millions of pounds"
  vf dept_ytd "Fiscal Period" "Period Number" 12
  vf dept_ytd "Time Intelligence" "Time Calculation" YTD
  card dept_first "As first reported" 1024 140 232 84 "Fact Outturn.Outturn as First Reported" "Outturn of 2025-26 as first reported in millions of pounds"
  card dept_revision "Revision since first reported" 784 232 232 84 "Fact Outturn.Revision since First Reported" "Change in 2025-26 outturn since it was first reported in millions of pounds"
  card dept_revision_pct "Revision %" 1024 232 232 84 "Fact Outturn.Revision %" "Revision since first reported as a percentage of the amount first reported"
  text dept_note 784 324 472 96 "No plan below Spending Review group. Group detail sets outturn beside the derived phased plan."
  visual tableEx dept_orgs "Ten largest organisations by outturn, 2025-26" 24 432 1232 264 \
    "Table of the ten organisations with the largest outturn in 2025-26, in millions of pounds" \
    "Values:Organisation (as reported).Organisation" "Values:Fact Outturn.Outturn"
  q set "$P/dept_orgs.Visual.total.totals" --value false
  q add filter "Organisation (as reported)" Organisation -v "$P/dept_orgs.Visual" --type TopN --n 10 --by-table "Fact Outturn" --by-field Outturn
}

group_page() {
  page_new "Group detail"
  header "Group detail: outturn and phased plan" "GBP millions, 2025-26; DEL; the monthly plan is derived, not published; opens by drill-through" no
  q pages drillthrough "$P" --table "Spending Review Group" --field "Spending Review Group"
  q pages hide "$P"
  pf "Fiscal Year" "Financial Year" 2025-26
  pf "Display Unit" Unit "$MN"
  button btn_back "Back" 24 92 120 36 Back
  visual lineChart group_months "Outturn on the plan's basis and phased plan (derived), by month" 24 140 744 300 \
    "Line chart of outturn on the plan's basis and the derived phased plan by month of 2025-26, in millions of pounds" \
    "Category:Fiscal Period.Period" "Y:Fact Outturn.Outturn (plan basis)" "Y:Fact Plan Phased (derived).Plan (phased)"
  q visuals sort "$P/group_months.Visual" -f "Fiscal Period.Period" -d Ascending
  q set "$P/group_months.Visual.valueAxis.labelDisplayUnits" --value 1
  q add filter "Fiscal Period" "Period Number" -v "$P/group_months.Visual" --type Advanced --operator GreaterThanOrEqual --values 1
  card grp_basis "Plan basis, to date" 784 140 232 84 "Fact Outturn.Outturn (plan basis)" "Outturn on the plan's basis for 2025-26 to period 12 in millions of pounds"
  card grp_phased "Phased plan (derived)" 1024 140 232 84 "Fact Plan Phased (derived).Plan (phased)" "Derived phased plan for 2025-26 to period 12 in millions of pounds"
  card grp_variance "Variance to phased plan" 784 232 232 84 "Fact Plan Phased (derived).Variance to Phased Plan" "Outturn less the derived phased plan for 2025-26 in millions of pounds"
  card grp_variance_pct "Variance %" 1024 232 232 84 "Fact Plan Phased (derived).Variance to Phased Plan %" "Variance to the derived phased plan as a percentage"
  for v in grp_basis grp_phased grp_variance grp_variance_pct; do
    vf "$v" "Fiscal Period" "Period Number" 12
    vf "$v" "Time Intelligence" "Time Calculation" YTD
  done
  badge grp_badge 784 324 472 116 "The plan source and the grain it is published at for 2025-26" 2025-26
  visual tableEx grp_table "Outturn on the plan's basis, phased plan (derived) and variance, by month" 24 452 1232 244 \
    "Table of outturn on the plan's basis, the derived phased plan and the variance to it for each month of 2025-26, in millions of pounds" \
    "Values:Fiscal Period.Period" "Values:Fact Outturn.Outturn (plan basis)" "Values:Fact Plan Phased (derived).Plan (phased)" "Values:Fact Plan Phased (derived).Variance to Phased Plan"
  q set "$P/grp_table.Visual.total.totals" --value false
  q visuals sort "$P/grp_table.Visual" -f "Fiscal Period.Period" -d Ascending
  q add filter "Fiscal Period" "Period Number" -v "$P/grp_table.Visual" --type Advanced --operator GreaterThanOrEqual --values 1
}

restate_page() {
  page_new "Restatements"
  header "UK Group Finance: restatements" \
    "GBP billions; what each release said the outturn was, and how later releases changed it"
  pf "Display Unit" Unit "$BN"
  visual clusteredColumnChart rs_net "Change each release made to the year-to-date outturn (net)" 24 140 612 224 \
    "Column chart of the net change each of the 31 releases made to the year-to-date outturn, in billions of pounds" \
    "Category:Release.Release" "Y:Fact Outturn.Revision in Release"
  q visuals sort "$P/rs_net.Visual" -f "Release.Release" -d Ascending
  visual clusteredColumnChart rs_restated "Part of it that restated earlier figures (net)" 644 140 612 224 \
    "Column chart of the net part of each release's change that restated amounts already reported, in billions of pounds" \
    "Category:Release.Release" "Y:Fact Outturn.Restatement in Release"
  q visuals sort "$P/rs_restated.Visual" -f "Release.Release" -d Ascending
  visual clusteredColumnChart rs_gross "Gross restatement, with and without flagged rows" 24 380 612 224 \
    "Column chart of the gross restatement of each release, with and without the rows flagged as a unit error, in billions of pounds" \
    "Category:Release.Release" "Y:Fact Outturn.Gross Restatement in Release" "Y:Fact Outturn.Gross Restatement in Release (excl. flagged)"
  q visuals sort "$P/rs_gross.Visual" -f "Release.Release" -d Ascending
  visual tableEx rs_dq "Data-quality findings" 644 380 612 224 \
    "Table of the data-quality findings: type, releases, line, amounts before and after, and rows affected" \
    "Values:Data Quality Issue.Issue Type" "Values:Data Quality Issue.Release From" "Values:Data Quality Issue.Release To" "Values:Data Quality Issue.Sub-Segment Code" "Values:Data Quality Issue.Amount Before" "Values:Data Quality Issue.Amount After"
  for v in rs_net rs_restated rs_gross; do q set "$P/$v.Visual.valueAxis.labelDisplayUnits" --value 1; done
  vf rs_dq "Data Quality Issue" "Issue Rule" a b c d
  card rs_as_at "As at March 2026 release" 24 620 240 76 "Fact Outturn.Outturn as at Release" "Outturn of 2025-26 as the March 2026 release stated it, in billions of pounds"
  card rs_first "As first reported" 280 620 240 76 "Fact Outturn.Outturn as First Reported" "Outturn of 2025-26 as first reported up to the March 2026 release, in billions of pounds"
  card rs_revision "Revision since first reported" 536 620 240 76 "Fact Outturn.Revision since First Reported" "Change in 2025-26 outturn between first report and the March 2026 release, in billions of pounds"
  for v in rs_as_at rs_first rs_revision; do
    vf "$v" "Release" "Release Label" 2026-03
    vf "$v" "Fiscal Year" "Financial Year" 2025-26
  done
  text rs_note 792 620 464 76 "Gross figures add up every change. Flagged rows (two NHS Pension Scheme lines, 1,000 times too large) are left out of the excl. variant."
}

controls_page() {
  page_new "Data controls"
  header "UK Group Finance: data controls" \
    "GBP thousands; file totals, annual and PSS controls, plan coverage and quarantined rows"
  visual tableEx ctl_files "File controls: each release file against the model (GBP thousands)" 24 136 1232 252 \
    "Table with one row for each of the 31 release files: rows read, loaded and quarantined, the exact file sum, the four-decimal file total, the model's as-at outturn and their difference" \
    "Values:File Control.Release Label" "Values:File Control.Rows Read" "Values:File Control.Rows Loaded" "Values:File Control.Rows Quarantined" "Values:File Control.File Sum (exact)" "Values:File Control.File Total (4 decimals)" "Values:File Control.Outturn as at Release (own year)" "Values:File Control.Difference to File Total" "Values:File Control.Status"
  q visuals sort "$P/ctl_files.Visual" -f "File Control.Release Label" -d Ascending
  visual tableEx ctl_annual "In-year outturn against the restated annual files, DEL (GBP thousands)" 24 400 604 150 \
    "Table of the in-year outturn against the restated annual file for DEL by financial year and vintage, with the gap, its share and the status" \
    "Values:Annual Control.Financial Year" "Values:Annual Control.Vintage" "Values:Annual Control.In-Year Amount" "Values:Annual Control.Annual Amount" "Values:Annual Control.Gap" "Values:Annual Control.Gap Share" "Values:Annual Control.Status"
  vf ctl_annual "Annual Control" Level DEL
  visual tableEx ctl_pss "PSS against OSCAR, annual-file basis, total excl. Scotland (GBP thousands)" 644 400 612 150 \
    "Table of the Public Spending Statistics against OSCAR for the total excluding Scotland by year and measure, with the gap, its share, the tolerance and the status; the capital DEL gaps of 2023-24 and 2024-25 are shown" \
    "Values:PSS Control.Comparison" "Values:PSS Control.Financial Year" "Values:PSS Control.Measure" "Values:PSS Control.Gap" "Values:PSS Control.Gap Share" "Values:PSS Control.Tolerance" "Values:PSS Control.Status"
  vf ctl_pss "PSS Control" Level "TOTAL EXCL SCOTLAND"
  vf ctl_pss "PSS Control" Comparison BUD
  q visuals sort "$P/ctl_pss.Visual" -f "PSS Control.Status" -d Ascending
  visual tableEx ctl_plan "Plan coverage: what the plan fact holds (GBP thousands)" 24 562 560 134 \
    "Table of plan coverage by plan source, financial year, measure and grain, with the fact rows, source lines and total" \
    "Values:Plan Coverage.Plan Source Code" "Values:Plan Coverage.Financial Year" "Values:Plan Coverage.Plan Measure" "Values:Plan Coverage.Grain Code" "Values:Plan Coverage.Fact Rows" "Values:Plan Coverage.Source Lines" "Values:Plan Coverage.Plan Coverage Total"
  visual pivotTable ctl_load "" 600 562 656 70 \
    "Table of rows read, loaded and quarantined for the in-year release files and the annual restated files" \
    "Rows:Load Control.Source Family" "Values:Load Control.Rows Read" "Values:Load Control.Rows Loaded" "Values:Load Control.Rows Quarantined"
  card ctl_web "Web rows quarantined (deflators and CPI)" 600 640 656 56 "Load Control.Web Rows Quarantined" "Rows of the deflator workbooks and the CPI series that did not parse" 9
  q visuals title "$P/ctl_load.Visual" --no-show
  local v
  for v in ctl_files ctl_annual ctl_pss ctl_plan; do
    q set "$P/$v.Visual.total.totals" --value false
  done
  for v in ctl_files ctl_annual ctl_pss ctl_plan ctl_load; do
    q visuals table-density "$P/$v.Visual" --preset dense
    q set "$P/$v.Visual.values.fontSize" --value 8
    q set "$P/$v.Visual.columnHeaders.fontSize" --value 8
  done
}

# ------------------------------------------------------------------------------------------ NHS trust accounts pages
tac_balance_page() {
  page_new "NHS balance sheet"
  header "NHS providers: balance sheet" \
    "GBP millions, TAC sign; the sum of the provider accounts, not the consolidated accounts; 2024-25 unless marked"
  pf "Display Unit" Unit "$MN"
  local y=2024-25 v
  card bs_nca "Non-current assets" 24 136 192 84 "Fact TAC.TAC Closing Balance" "Closing balance of non-current assets of the NHS providers at the end of 2024-25, in millions of pounds" 17
  card bs_ca "Current assets" 232 136 192 84 "Fact TAC.TAC Closing Balance" "Closing balance of current assets of the NHS providers at the end of 2024-25, in millions of pounds" 17
  card bs_cl "Current liabilities" 440 136 192 84 "Fact TAC.TAC Closing Balance" "Closing balance of current liabilities of the NHS providers at the end of 2024-25, in millions of pounds, negative" 17
  card bs_ncl "Non-current liabilities" 648 136 192 84 "Fact TAC.TAC Closing Balance" "Closing balance of non-current liabilities of the NHS providers at the end of 2024-25, in millions of pounds, negative" 17
  card bs_net "Total assets employed" 856 136 192 84 "Fact TAC.TAC Closing Balance" "Total assets employed of the NHS providers at the end of 2024-25 as published, in millions of pounds" 17
  card bs_providers "Providers reporting" 1064 136 192 84 "Fact TAC.TAC Providers Reporting" "Number of NHS providers with statements for 2024-25"
  vf bs_nca "TAC Statement Line" Section "Non-current assets"
  vf bs_ca "TAC Statement Line" Section "Current assets"
  vf bs_cl "TAC Statement Line" Section "Current liabilities"
  vf bs_ncl "TAC Statement Line" Section "Non-current liabilities"
  vf bs_net "TAC Statement Line" Section "Net assets"
  for v in bs_nca bs_ca bs_cl bs_ncl bs_net bs_providers; do vf "$v" "Fiscal Year" "Financial Year" "$y"; done

  visual pivotTable bs_blocks "Balance sheet by block, 2024-25: closing, opening, last year's closing and the restatement (GBP millions)" 24 232 744 232 \
    "Matrix of the balance sheet blocks of the NHS providers for 2024-25 with the closing balance, the opening balance as restated, the closing balance of the year before, their difference and the restatement of values both files hold, in millions of pounds" \
    "Rows:TAC Statement Line.Section" "Values:Fact TAC.TAC Closing Balance" "Values:Fact TAC.TAC Opening Balance" "Values:Fact TAC.TAC Prior Year Closing Balance" \
    "Values:Fact TAC.TAC Opening less Prior Year Closing" "Values:Fact TAC.TAC Restatement"
  vf bs_blocks "TAC Statement Line" "Statement Code" SoFP
  vf bs_blocks "Fiscal Year" "Financial Year" "$y"
  q visuals sort "$P/bs_blocks.Visual" -f "TAC Statement Line.Section" -d Ascending
  q set "$P/bs_blocks.Visual.subTotals.rowSubtotals" --value false
  q set "$P/bs_blocks.Visual.values.fontSize" --value 8
  q set "$P/bs_blocks.Visual.columnHeaders.fontSize" --value 8
  q set "$P/bs_blocks.Visual.rowHeaders.fontSize" --value 9
  q fields rename "$R" "Fact TAC.TAC Closing Balance" "Closing"
  q fields rename "$R" "Fact TAC.TAC Opening Balance" "Opening"
  q fields rename "$R" "Fact TAC.TAC Prior Year Closing Balance" "Last year's closing"
  q fields rename "$R" "Fact TAC.TAC Opening less Prior Year Closing" "Opening less last year's closing"
  q fields rename "$R" "Fact TAC.TAC Restatement" "Restatement (both files)"

  visual clusteredColumnChart bs_restatement "Restatement of the opening net assets, by year (GBP millions)" 784 232 472 232 \
    "Column chart of the net restatement of the opening total assets employed of the NHS providers by financial year, for the values that the file of the year and the file of the year before both hold, in millions of pounds" \
    "Category:Fiscal Year.Financial Year" "Y:Fact TAC.TAC Restatement"
  vf bs_restatement "TAC Statement Line" "Sub Code" BAL1400
  vf bs_restatement "Fiscal Year" "Financial Year" 2020-21 2021-22 2022-23 2023-24 2024-25
  q visuals sort "$P/bs_restatement.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  q set "$P/bs_restatement.Visual.valueAxis.labelDisplayUnits" --value 1

  visual clusteredColumnChart bs_assets "Total assets at the end of the year (GBP millions)" 24 476 372 220 \
    "Column chart of the total assets of the NHS providers at the end of each financial year from 2019-20 to 2024-25, in millions of pounds" \
    "Category:Fiscal Year.Financial Year" "Y:Fact TAC.TAC Closing Balance"
  vf bs_assets "TAC Statement Line" Section "Non-current assets" "Current assets"
  vf bs_assets "Fiscal Year" "Financial Year" 2019-20 2020-21 2021-22 2022-23 2023-24 2024-25
  q visuals sort "$P/bs_assets.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  q set "$P/bs_assets.Visual.valueAxis.labelDisplayUnits" --value 1

  visual lineChart bs_providers_year "Providers with statements, by year" 412 476 356 220 \
    "Line chart of the number of NHS providers with statements in each financial year from 2019-20 to 2024-25; a provider acquired or merged stops being counted after its last year" \
    "Category:Fiscal Year.Financial Year" "Y:Fact TAC.TAC Providers Reporting"
  vf bs_providers_year "Fiscal Year" "Financial Year" 2019-20 2020-21 2021-22 2022-23 2023-24 2024-25
  q visuals sort "$P/bs_providers_year.Visual" -f "Fiscal Year.Financial Year" -d Ascending

  visual tableEx bs_gone "Providers that stop reporting: last year and successor" 784 476 472 220 \
    "Table of the NHS providers that were acquired, merged or dissolved, with the last year they have statements, the successor and the kind of change; they contribute nothing to a balance after their last year" \
    "Values:TAC Provider.Provider" "Values:TAC Provider.Last Year With Statements" "Values:TAC Provider.Successor" "Values:TAC Provider.Successor Kind"
  vf bs_gone "TAC Provider" "Successor Kind" acquired merged demised new_code
  q visuals sort "$P/bs_gone.Visual" -f "TAC Provider.Last Year With Statements" -d Ascending
  q set "$P/bs_gone.Visual.values.fontSize" --value 8
  q set "$P/bs_gone.Visual.columnHeaders.fontSize" --value 8
}

tac_cash_page() {
  page_new "NHS cash flow"
  header "NHS providers: cash flow" \
    "GBP millions, TAC sign; derived by the indirect method against the published cash flow; the residual is not forced to zero"
  pf "Display Unit" Unit "$MN"
  visual tableEx cf_lines "Derived against published cash flow by line, 2024-25 (GBP millions)" 24 136 744 560 \
    "Table of the 22 lines of the derived cash flow of the NHS providers for 2024-25 with the derived amount, the published lines they are compared with and the residual, in millions of pounds, and the total" \
    "Values:TAC Cash Flow Line.Cash Flow Section" "Values:TAC Cash Flow Line.Cash Flow Line" "Values:Fact TAC Cash Flow (derived).TAC Cash Flow (derived)" \
    "Values:Fact TAC.TAC Cash Flow (published)" "Values:Fact TAC Cash Flow (derived).TAC Cash Flow Residual"
  vf cf_lines "Fiscal Year" "Financial Year" 2024-25
  q visuals sort "$P/cf_lines.Visual" -f "TAC Cash Flow Line.Cash Flow Line" -d Ascending
  q set "$P/cf_lines.Visual.values.fontSize" --value 8
  q set "$P/cf_lines.Visual.columnHeaders.fontSize" --value 8
  q set "$P/cf_lines.Visual.values.wordWrap" --value true
  q fields rename "$R" "Fact TAC Cash Flow (derived).TAC Cash Flow (derived)" "Derived"
  q fields rename "$R" "Fact TAC.TAC Cash Flow (published)" "Published"
  q fields rename "$R" "Fact TAC Cash Flow (derived).TAC Cash Flow Residual" "Residual"

  visual clusteredColumnChart cf_residual "Residual by section and year: derived less published (GBP millions)" 784 136 472 270 \
    "Clustered column chart of the residual of the derived cash flow against the published cash flow for each financial year from 2019-20 to 2024-25, one series for each of operating, investing, financing and reserve movements, in millions of pounds" \
    "Category:Fiscal Year.Financial Year" "Series:TAC Cash Flow Line.Cash Flow Section" "Y:Fact TAC Cash Flow (derived).TAC Cash Flow Residual"
  vf cf_residual "Fiscal Year" "Financial Year" 2019-20 2020-21 2021-22 2022-23 2023-24 2024-25
  q visuals sort "$P/cf_residual.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  q set "$P/cf_residual.Visual.valueAxis.labelDisplayUnits" --value 1

  visual tableEx cf_net "Net change in cash by year (GBP millions)" 784 418 472 190 \
    "Table of the net change in cash of the NHS providers for each financial year: the derived figure, the published figure, the balance sheet cash movement and the derived less published residual, in millions of pounds" \
    "Values:Fiscal Year.Financial Year" "Values:Fact TAC Cash Flow (derived).TAC Cash Flow (derived)" "Values:Fact TAC.TAC Net Change in Cash (published)" "Values:Fact TAC.TAC Cash Movement (balance sheet)" "Values:Fact TAC Cash Flow (derived).TAC Cash Flow Residual"
  vf cf_net "Fiscal Year" "Financial Year" 2019-20 2020-21 2021-22 2022-23 2023-24 2024-25
  q set "$P/cf_net.Visual.total.totals" --value false
  q visuals sort "$P/cf_net.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  q set "$P/cf_net.Visual.values.fontSize" --value 8
  q set "$P/cf_net.Visual.columnHeaders.fontSize" --value 8
  q fields rename "$R" "Fact TAC.TAC Net Change in Cash (published)" "Published"
  q fields rename "$R" "Fact TAC.TAC Cash Movement (balance sheet)" "Balance sheet"
  q visuals table-density "$P/cf_lines.Visual" --preset dense
  text cf_note 784 616 472 80 "Non-cash items sit in published operating and in derived investing. Nothing is forced to tie."
}

tac_elimination_page() {
  page_new "NHS elimination control"
  header "NHS providers: elimination control" \
    "GBP millions, TAC sign; consolidated figures are hand-keyed (authored); gap = provider sum less consolidated"
  pf "Display Unit" Unit "$MN"
  local y=2024-25 v
  card el_income "Gap: operating income, 2024-25" 24 136 304 84 "TAC Consolidated Accounts.TAC Elimination Gap" "Sum of the provider operating income less the consolidated operating income for 2024-25, in millions of pounds"
  card el_expenses "Gap: operating expenses, 2024-25" 344 136 304 84 "TAC Consolidated Accounts.TAC Elimination Gap" "Sum of the provider operating expenses less the consolidated operating expenses for 2024-25, in millions of pounds, negative"
  card el_assets "Gap: total assets, 2024-25" 664 136 304 84 "TAC Consolidated Accounts.TAC Elimination Gap" "Sum of the provider total assets less the consolidated total assets for 2024-25, in millions of pounds"
  card el_cash "Gap: cash, 2024-25" 984 136 272 84 "TAC Consolidated Accounts.TAC Elimination Gap" "Sum of the provider cash less the consolidated cash for 2024-25, in millions of pounds, negative"
  vf el_income "TAC Control Line" "Control Code" OPERATING_INCOME
  vf el_expenses "TAC Control Line" "Control Code" OPERATING_EXPENSES
  vf el_assets "TAC Control Line" "Control Code" TOTAL_ASSETS
  vf el_cash "TAC Control Line" "Control Code" CASH
  for v in el_income el_expenses el_assets el_cash; do vf "$v" "Fiscal Year" "Financial Year" "$y"; done

  visual tableEx el_gap "The gap by year and line (GBP millions)" 24 232 744 464 \
    "Table of the six control lines for each financial year from 2019-20 to 2024-25: the sum of the provider accounts, the consolidated figure, the gap and the gap as a share of the consolidated figure, in millions of pounds" \
    "Values:Fiscal Year.Financial Year" "Values:TAC Control Line.Control Line" "Values:Fact TAC.TAC Provider Sum (control)" "Values:TAC Consolidated Accounts.TAC Consolidated Total" \
    "Values:TAC Consolidated Accounts.TAC Elimination Gap" "Values:TAC Consolidated Accounts.TAC Elimination Gap %"
  vf el_gap "Fiscal Year" "Financial Year" 2019-20 2020-21 2021-22 2022-23 2023-24 2024-25
  q set "$P/el_gap.Visual.total.totals" --value false
  q visuals sort "$P/el_gap.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  q set "$P/el_gap.Visual.values.fontSize" --value 8
  q set "$P/el_gap.Visual.columnHeaders.fontSize" --value 8
  q fields rename "$R" "Fact TAC.TAC Provider Sum (control)" "Provider sum"
  q fields rename "$R" "TAC Consolidated Accounts.TAC Consolidated Total" "Consolidated"
  q fields rename "$R" "TAC Consolidated Accounts.TAC Elimination Gap" "Gap"
  q fields rename "$R" "TAC Consolidated Accounts.TAC Elimination Gap %" "Gap %"

  visual lineChart el_gap_pct "Gap as a share of the consolidated figure, by year" 784 232 472 224 \
    "Line chart of the elimination gap as a share of the consolidated figure for each financial year from 2019-20 to 2024-25, one line for each of operating income, operating expenses, total assets, total liabilities and cash" \
    "Category:Fiscal Year.Financial Year" "Series:TAC Control Line.Control Line" "Y:TAC Consolidated Accounts.TAC Elimination Gap %"
  vf el_gap_pct "Fiscal Year" "Financial Year" 2019-20 2020-21 2021-22 2022-23 2023-24 2024-25
  vf el_gap_pct "TAC Control Line" "Control Code" OPERATING_INCOME OPERATING_EXPENSES TOTAL_ASSETS TOTAL_LIABILITIES CASH
  q visuals sort "$P/el_gap_pct.Visual" -f "Fiscal Year.Financial Year" -d Ascending

  visual tableEx el_keyed "The hand-keyed values of 2024-25, with their pages (GBP millions)" 784 468 472 160 \
    "Table of the eight values keyed from the 2024-25 consolidated NHS provider accounts: the printed line, the value as printed, the printed page and the PDF page" \
    "Values:TAC Consolidated Accounts.Printed Line" "Values:TAC Consolidated Accounts.Printed Amount (GBP million)" "Values:TAC Consolidated Accounts.Printed Page" "Values:TAC Consolidated Accounts.PDF Page"
  vf el_keyed "Fiscal Year" "Financial Year" "$y"
  q set "$P/el_keyed.Visual.total.totals" --value false
  q set "$P/el_keyed.Visual.values.fontSize" --value 8
  q set "$P/el_keyed.Visual.columnHeaders.fontSize" --value 8
  q visuals table-density "$P/el_gap.Visual" --preset dense
  text el_note 784 636 472 60 "The TAC file leaves out 1, 5 and 3 providers in 2019-20, 2023-24 and 2024-25; the consolidated accounts include them."
}

pay_page() {
  page_new "Pay bridge"
  header "Pay bridge: paybill, volume, rate and mix" \
    "Pounds; 2025-26 against 2024-25, month by month; payroll of the organisations in the workforce files"
  local f="Fact Pay Bridge (derived)" y=2025-26 v
  card pay_prior "Prior paybill" 24 136 240 76 "$f.Pay Bridge Prior Paybill" "Payroll paybill of the organisations in the bridge in 2024-25, the same months a year before, in pounds, shown in billions"
  card pay_current "Current paybill" 272 136 240 76 "$f.Pay Bridge Current Paybill" "Payroll paybill of the organisations in the bridge in 2025-26, in pounds, shown in billions"
  card pay_change "Change in paybill" 520 136 240 76 "$f.Pay Bridge Change" "Change in payroll paybill between the two years, in pounds, shown in billions"
  card pay_tie "Tie difference" 768 136 240 76 "$f.Pay Bridge Tie Difference" "Change in paybill less volume, rate, mix and entry and exit, in pounds; it is zero"
  card pay_left_out "Rows left out of the bridge" 1016 136 240 76 "$f.Pay Bridge Rows Not Bridged" "Number of department, organisation and month rows left out of the bridge because the other month's cell is not valid or the department has no valid cell in one of the two months"
  for v in pay_prior pay_current pay_change pay_tie pay_left_out; do vf "$v" "Fiscal Year" "Financial Year" "$y"; done
  for v in pay_prior pay_current pay_change; do
    q set "$P/$v.Visual.value.labelDisplayUnits" --value 0
    q set "$P/$v.Visual.value.labelPrecision" --value 2
  done
  q set "$P/pay_tie.Visual.value.labelDisplayUnits" --value 1

  visual waterfallChart pay_waterfall "From last year's paybill to this year's (pounds, millions)" 24 220 340 228 \
    "Waterfall chart of the payroll paybill of the group in 2025-26 against 2024-25: the prior paybill, then the effect of volume, of rate, of organisation mix and of organisations that entered or left, and a total bar that is the current paybill, in millions of pounds" \
    "Category:Pay Bridge Step.Step" "Y:$f.Pay Bridge Step Amount"
  vf pay_waterfall "Fiscal Year" "Financial Year" "$y"
  q visuals sort "$P/pay_waterfall.Visual" -f "Pay Bridge Step.Step" -d Ascending
  q set "$P/pay_waterfall.Visual.valueAxis.labelDisplayUnits" --value 1000000
  q set "$P/pay_waterfall.Visual.labels.show" --value true
  q set "$P/pay_waterfall.Visual.labels.labelDisplayUnits" --value 1000000
  q set "$P/pay_waterfall.Visual.labels.fontSize" --value 9

  visual tableEx pay_dept "The bridge by department, 2025-26 (pounds)" 376 220 880 228 \
    "Table of the payroll paybill bridge of 2025-26 for each department of the current structure that has workforce data: prior paybill, volume, rate, mix, entry and exit, current paybill and the tie difference, in pounds, with the group total" \
    "Values:Department (current structure).Department" "Values:$f.Pay Bridge Prior Paybill" "Values:$f.Pay Bridge Volume" "Values:$f.Pay Bridge Rate" \
    "Values:$f.Pay Bridge Mix" "Values:$f.Pay Bridge Entry and Exit" "Values:$f.Pay Bridge Current Paybill" "Values:$f.Pay Bridge Tie Difference"
  vf pay_dept "Fiscal Year" "Financial Year" "$y"
  q set "$P/pay_dept.Visual.values.fontSize" --value 8
  q set "$P/pay_dept.Visual.columnHeaders.fontSize" --value 8
  q visuals table-density "$P/pay_dept.Visual" --preset dense
  q fields rename "$R" "$f.Pay Bridge Prior Paybill" "Prior"
  q fields rename "$R" "$f.Pay Bridge Volume" "Volume"
  q fields rename "$R" "$f.Pay Bridge Rate" "Rate"
  q fields rename "$R" "$f.Pay Bridge Mix" "Mix"
  q fields rename "$R" "$f.Pay Bridge Entry and Exit" "Entry, exit"
  q fields rename "$R" "$f.Pay Bridge Current Paybill" "Current"
  q fields rename "$R" "$f.Pay Bridge Tie Difference" "Tie"

  visual lineChart pay_fte "Payroll full-time equivalent, by month" 24 456 290 240 \
    "Line chart of the payroll full-time equivalent of the organisations the workforce files cover, for each month from April 2018" \
    "Category:Fiscal Period.Month Start Date" "Y:$f.Pay FTE"
  q visuals sort "$P/pay_fte.Visual" -f "Fiscal Period.Month Start Date" -d Ascending
  visual lineChart pay_cost "Average monthly paybill per full-time equivalent (pounds)" 322 456 290 240 \
    "Line chart of the average monthly payroll paybill per full-time equivalent, in pounds, for each month from April 2018" \
    "Category:Fiscal Period.Month Start Date" "Y:$f.Pay Average Cost"
  q visuals sort "$P/pay_cost.Visual" -f "Fiscal Period.Month Start Date" -d Ascending

  visual tableEx pay_cover "Coverage of the workforce files, all months" 624 456 632 168 \
    "Table of the share of published payroll full-time equivalent and paybill that the organisation map places on an organisation, for each department series, all months, with the total" \
    "Values:Pay Coverage.Series" "Values:Pay Coverage.Pay Coverage Months" "Values:Pay Coverage.Pay FTE Coverage" "Values:Pay Coverage.Pay Paybill Coverage"
  q set "$P/pay_cover.Visual.values.fontSize" --value 8
  q set "$P/pay_cover.Visual.columnHeaders.fontSize" --value 8
  q visuals table-density "$P/pay_cover.Visual" --preset dense
  q fields rename "$R" "Pay Coverage.Pay Coverage Months" "Months"
  q fields rename "$R" "Pay Coverage.Pay FTE Coverage" "FTE mapped"
  q fields rename "$R" "Pay Coverage.Pay Paybill Coverage" "Paybill mapped"
  text pay_note 624 628 632 68 "No Home Office, MoJ, Cabinet Office or ONS in the files; MHCLG core not mapped; MOD paybill 45.5% covered; no grade mix."
}

forecast_page() {
  page_new "Forecast accuracy"
  header "Forecast accuracy by method" \
    "Returns scored against the final outturn (R13); WAPE and bias are ratios of sums"
  local f="Fact Forecast Accuracy (derived)" line="Budget measure total" payl="Pay line (A101, resource DEL)" v
  card fc_wape "Dept WAPE, all returns" 24 136 240 76 "$f.Forecast WAPE" "Weighted absolute percentage error of the department's own full-year forecast on the budget measure totals, over every return and year, with the flagged returns kept in" 20
  card fc_wape_x "Dept WAPE, excl. flagged" 272 136 240 76 "$f.Forecast WAPE (excl. flagged returns)" "The same error without the flagged returns, all the department group returns flagged for a units error, a scale outlier or a missing body, of which FCDO R0 of FY2020-21 and Health R1 of FY2018-19 have the largest effect" 20
  card fc_bad "Flagged return cells" 520 136 240 76 "$f.Flagged Return Cells" "Number of scored department group, budget measure, year and return cells that belong to a flagged return" 20
  card fc_cov "FTE x cost cells covered" 768 136 240 76 "$f.FTE x Cost Cell Coverage" "Share of the pay line cells of returns R1 to R11 in FY2018-19 to FY2022-23 that have an FTE x cost forecast; the rest have no published workforce for the month" 20
  card fc_cover "FTE x cost pay seen" 1016 136 240 76 "$f.FTE x Cost Pay Cover" "Workforce paybill of the last actual month as a share of the pay line of the return for that month, over the cells that have the method" 20
  for v in fc_wape fc_wape_x fc_bad; do
    vf "$v" "$f" "Forecast Line" "$line"
    q add filter "Forecast Method" "Method" -v "$P/$v.Visual" --values Department
  done
  for v in fc_cov fc_cover; do
    vf "$v" "Fiscal Year" "Financial Year" 2018-19 2019-20 2020-21 2021-22 2022-23
  done

  visual clusteredColumnChart fc_chart_all "WAPE by year, all returns (budget measure totals, cells every method scored)" 24 220 410 228 \
    "Clustered column chart of the full-year weighted absolute percentage error for each financial year from 2017-18 to 2022-23, one column for each of the three methods: the department's own forecast, my run rate and my seasonal method, on the cells that all three scored, with the flagged returns kept in" \
    "Category:Fiscal Year.Financial Year" "Series:Forecast Method.Method" "Y:$f.Forecast WAPE"
  visual clusteredColumnChart fc_chart_excl "WAPE by year, without the flagged returns" 442 220 410 228 \
    "Clustered column chart of the same full-year weighted absolute percentage error for each financial year and method, on the same cells, with the flagged returns left out; the two largest flagged returns, FCDO R0 and Health R1, are in 2020-21 and 2018-19" \
    "Category:Fiscal Year.Financial Year" "Series:Forecast Method.Method" "Y:$f.Forecast WAPE (excl. flagged returns)"
  visual clusteredColumnChart fc_chart_bias "Bias by year, without the flagged returns" 860 220 396 228 \
    "Clustered column chart of the signed full-year bias for each financial year and method, on the cells all three methods scored, without the flagged returns; above zero is a forecast that was too high" \
    "Category:Fiscal Year.Financial Year" "Series:Forecast Method.Method" "Y:$f.Forecast Bias (excl. flagged returns)"
  for v in fc_chart_all fc_chart_excl fc_chart_bias; do
    vf "$v" "$f" "Forecast Line" "$line"
    q add filter "$f" "Scored By Every Method" -v "$P/$v.Visual" --values true
    q visuals sort "$P/$v.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  done

  visual clusteredColumnChart fc_chart_pay "Pay line: WAPE by year without the flagged returns, four methods" 24 456 330 240 \
    "Clustered column chart of the full-year weighted absolute percentage error of the pay line for each financial year from 2018-19, one column for each of four methods: the department, run rate, seasonal and FTE x cost, on the cells that all four scored and without the flagged returns; FTE x cost is far higher because the workforce files cover part of each department group's pay" \
    "Category:Fiscal Year.Financial Year" "Series:Forecast Method.Method" "Y:$f.Forecast WAPE (excl. flagged returns)"
  vf fc_chart_pay "$f" "Forecast Line" "$payl"
  q add filter "$f" "Scored By Every Method" -v "$P/fc_chart_pay.Visual" --values true
  q visuals sort "$P/fc_chart_pay.Visual" -f "Fiscal Year.Financial Year" -d Ascending

  visual tableEx fc_dept "The department's own forecast, by department" 362 456 520 240 \
    "Table with one row for each department of the current structure that has a department group in the returns: WAPE with and without the flagged returns, the share of pay-line cells with an FTE x cost forecast and the share of the pay line the workforce paybill is, with a total row" \
    "Values:Department (current structure).Department" "Values:$f.Forecast WAPE" "Values:$f.Forecast WAPE (excl. flagged returns)" \
    "Values:$f.FTE x Cost Cell Coverage" "Values:$f.FTE x Cost Pay Cover"
  vf fc_dept "$f" "Forecast Line" "$line"
  q add filter "Forecast Method" "Method" -v "$P/fc_dept.Visual" --values Department
  q set "$P/fc_dept.Visual.values.fontSize" --value 8
  q set "$P/fc_dept.Visual.columnHeaders.fontSize" --value 8
  q visuals table-density "$P/fc_dept.Visual" --preset dense
  q fields rename "$R" "$f.Forecast WAPE" "WAPE"
  q fields rename "$R" "$f.Forecast WAPE (excl. flagged returns)" "WAPE no flagged"
  q fields rename "$R" "$f.FTE x Cost Cell Coverage" "FTE cells"
  q fields rename "$R" "$f.FTE x Cost Pay Cover" "Pay seen"

  text fc_note_bad 890 456 366 118 "All 268 flagged returns are left out of the middle and right charts; largest: FCDO R0 2020-21, Health R1 2018-19."
  text fc_note_fte 890 580 366 116 "FTE x cost misses mostly because workforce paybill is only about 13% of the pay line; no Home Office, MoJ, Cabinet Office, ONS."
}

allocation_page() {
  page_new "Allocation and what-if"
  header "Allocation and what-if"     "GBP thousands. My own allocation of a real pool, 2025-26 unless a visual says otherwise"
  local b="Allocation Bridge (derived)" c="Allocation Coverage (derived)" w="What-if Setting (synthetic)" v
  card al_pool "Pool 2025-26" 24 136 240 76 "$b.Allocation Pool" "The pool of 2025-26 in GBP thousands: the real outturn of the Cabinet Office in the administration budget of departmental expenditure limits" 20
  card al_alloc "Allocated 2025-26" 272 136 240 76 "$b.Allocated Amount" "The pool of 2025-26 allocated to the 20 departments that take part, in GBP thousands: my own allocation by payroll full-time equivalent" 20
  card al_gap "Allocated less pool" 520 136 240 76 "$b.Allocation Gap to Pool" "Allocated amount less the pool for 2025-26, in GBP thousands to four decimals: zero, because the rounding remainder is put on the department with the largest weight" 20
  card al_in "Departments taking part" 768 136 240 76 "$c.Departments Taking Part" "Number of departments with a weight in 2025-26: those with at least nine months of workforce data in the year" 20
  card al_out "No workforce data" 1016 136 240 76 "$c.Departments Without Workforce Data" "Number of live departments of the current structure with no workforce data in 2025-26, which are therefore left out of the weights; the Home Office and the Ministry of Justice are two of them" 20
  for v in al_pool al_alloc al_gap al_in al_out; do
    vf "$v" "Fiscal Year" "Financial Year" 2025-26
  done

  visual clusteredBarChart al_chart "Allocated amount by department, 2025-26" 24 220 330 252     "Bar chart of the 2025-26 allocated amount in GBP thousands for each of the 20 departments that take part, largest first: Work and Pensions, HM Revenue and Customs and Defence carry the most because they employ the most people"     "Category:Department (current structure).Department" "Y:$b.Allocated Amount"
  vf al_chart "Fiscal Year" "Financial Year" 2025-26
  q visuals sort "$P/al_chart.Visual" -f "$b.Allocated Amount" -d Descending
  q set "$P/al_chart.Visual.valueAxis.labelDisplayUnits" --value 1

  visual tableEx al_dept "Weight and allocation by department, 2025-26" 362 220 520 252     "Table with one row for each department that takes part in 2025-26: the months of workforce data the weight rests on, the weight (its payroll full-time equivalent over the sum of the participants) and the allocated amount in GBP thousands, with a total row"     "Values:Department (current structure).Department" "Values:$b.Months With Data" "Values:$b.Allocation Weight" "Values:$b.Allocated Amount"
  vf al_dept "Fiscal Year" "Financial Year" 2025-26
  q set "$P/al_dept.Visual.values.fontSize" --value 8
  q set "$P/al_dept.Visual.columnHeaders.fontSize" --value 8
  q visuals table-density "$P/al_dept.Visual" --preset dense
  q fields rename "$R" "$b.Months With Data" "Months"

  text al_note 890 220 366 252 "Authored rule (mine, not a government charge): Cabinet Office administration spend spread by payroll full-time equivalent. Weights are real; departments without workforce data or with under nine months carry none. What-if settings are synthetic: base pay award is ONS CPI 2025, the rest invented."

  visual tableEx al_year "Pool, allocation and who is left out, by year" 24 480 620 216     "Table with one row for each financial year from 2018-19 to 2025-26: the pool, the allocated amount, their difference, which is zero, the rounding adjustment, the number of departments that take part and the share of the full-time equivalent that the departments left out for too few months would have carried"     "Values:Fiscal Year.Financial Year" "Values:$b.Allocation Pool" "Values:$b.Allocated Amount" "Values:$b.Allocation Gap to Pool"     "Values:$b.Allocation Rounding Adjustment" "Values:$c.Departments Taking Part" "Values:$c.Left Out Weight Share"
  q visuals sort "$P/al_year.Visual" -f "Fiscal Year.Financial Year" -d Ascending
  q set "$P/al_year.Visual.values.fontSize" --value 8
  q set "$P/al_year.Visual.columnHeaders.fontSize" --value 8
  q visuals table-density "$P/al_year.Visual" --preset dense
  q fields rename "$R" "$b.Allocation Pool" "Pool"
  q fields rename "$R" "$b.Allocation Gap to Pool" "Gap"
  q fields rename "$R" "$b.Allocation Rounding Adjustment" "Rounding"
  q fields rename "$R" "$c.Departments Taking Part" "Taking part"
  q fields rename "$R" "$c.Left Out Weight Share" "Left out share"

  visual tableEx al_whatif "What-if (synthetic): five invented settings applied to 2025-26" 652 480 604 216     "Table with one row for each of the five invented what-if settings: the pay award and the headcount change in per cent, the 2025-26 allocated amount if the pool rose by the pay award, what that adds, and what the pay award and headcount change add to the annualised paybill, in GBP thousands"     "Values:$w.Setting" "Values:$w.What-if Pay Award" "Values:$w.What-if Headcount Change" "Values:$w.What-if Allocated Amount"     "Values:$w.What-if Effect on Allocated Amount" "Values:$w.What-if Effect on Paybill"
  vf al_whatif "Fiscal Year" "Financial Year" 2025-26
  q set "$P/al_whatif.Visual.total.totals" --value false
  q set "$P/al_whatif.Visual.values.fontSize" --value 8
  q set "$P/al_whatif.Visual.columnHeaders.fontSize" --value 8
  q visuals table-density "$P/al_whatif.Visual" --preset dense
  q fields rename "$R" "$w.What-if Pay Award" "Pay award"
  q fields rename "$R" "$w.What-if Headcount Change" "Headcount"
  q fields rename "$R" "$w.What-if Allocated Amount" "Allocated if award"
  q fields rename "$R" "$w.What-if Effect on Allocated Amount" "Adds to allocated"
  q fields rename "$R" "$w.What-if Effect on Paybill" "Adds to paybill"
}

# ----------------------------------------------------------------------------------------------------- driver
order() {
  q pages move "$R/Executive summary.Page" --to 1
  q pages move "$R/P&L statement.Page" --to 2
  q pages move "$R/Variance.Page" --to 3
  q pages move "$R/Restatements.Page" --to 4
  q pages move "$R/Data controls.Page" --to 5
  q pages move "$R/NHS balance sheet.Page" --to 6
  q pages move "$R/NHS cash flow.Page" --to 7
  q pages move "$R/NHS elimination control.Page" --to 8
  q pages move "$R/Pay bridge.Page" --to 9
  q pages move "$R/Forecast accuracy.Page" --to 10
  q pages move "$R/Allocation and what-if.Page" --to 11
}

case "${1:-}" in
  exec) exec_page ;;
  pnl) pnl_page ;;
  variance) variance_page ;;
  filters) report_filters ;;
  dept) dept_page ;;
  group) group_page ;;
  restate) restate_page ;;
  controls) controls_page ;;
  tac_balance) tac_balance_page ;;
  tac_cash) tac_cash_page ;;
  tac_elimination) tac_elimination_page ;;
  pay) pay_page ;;
  forecast) forecast_page ;;
  allocation) allocation_page ;;
  order) order ;;
  all) report_filters; exec_page; pnl_page; variance_page; restate_page; controls_page; dept_page; group_page; tac_balance_page; tac_cash_page; tac_elimination_page; pay_page; forecast_page; allocation_page; order ;;
  *) echo "usage: build_report.sh exec|pnl|variance|dept|group|restate|controls|tac_balance|tac_cash|tac_elimination|pay|forecast|allocation|filters|order|all" >&2; exit 2 ;;
esac
cat "$ERR" 2>/dev/null | head -20
