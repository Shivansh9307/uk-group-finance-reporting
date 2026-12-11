"""Expected rows for tests/dax/779_exec_headline_and_panels_agree.dax, from the warehouse's base tables.

The position comes from dw.dim_release by a second route (the last full year is the newest year-end release's year). The
figures are those of test 788 for that year and year to date. The status rule (a tolerance of 0.5% of the plan either
side) and the risk threshold (more than 2% under plan) are the ones in standards/stakeholders.md, applied to the variance
share rounded to 0.1% as the page shows it, written here again on purpose: the texts, including the alt text of the second
panel's cards, are rebuilt in Python, with DAX's rounding (half away from zero), so a change of wording, rounding or rule
in the model fails the test."""

from __future__ import annotations

from datetime import date
from decimal import ROUND_HALF_UP, Decimal

COLUMNS = ["item", "value"]

TOLERANCE = Decimal("0.005")
RISK = Decimal("-0.02")
MINUS = "−"
RISK_SUFFIX = ", enough to flag as a forecasting risk"
DEL_MEASURES = "('RDEL_EX_DEPN', 'CDEL')"

POSITION = """
SELECT l.financial_year, l.highest_period,
       (SELECT TOP (1) e.financial_year FROM dw.dim_release AS e WHERE e.is_year_end_release = 1 ORDER BY e.release_seq DESC)
FROM dw.dim_release AS l WHERE l.is_latest_release = 1
"""
MONTH = "SELECT month_start_date, month_name FROM dw.dim_period WHERE financial_year = '{y}' AND period = {p}"
OUTTURN_YEAR = """
SELECT CAST(SUM(f.amount_delta) AS decimal(38, 4)) FROM dw.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key WHERE p.financial_year = '{y}'
"""
PLAN_YEAR = f"""
SELECT CAST(SUM(p.amount) AS decimal(38, 4)) FROM dw.fact_plan AS p
WHERE p.financial_year = '{{y}}' AND p.is_part_of_other_measure = 0 AND p.measure IN {DEL_MEASURES}
"""
BASIS_YEAR = f"""
SELECT CAST(SUM(b.amount) AS decimal(38, 4)) FROM dw.outturn_plan_basis_inyear AS b
WHERE b.financial_year = '{{y}}' AND b.measure IN {DEL_MEASURES}
  AND b.release_key = (SELECT MAX(r.release_key) FROM dw.dim_release AS r WHERE r.financial_year = '{{y}}')
"""
BASIS_YTD = f"""
SELECT CAST(SUM(b.amount) AS decimal(38, 4)) FROM dw.outturn_plan_basis_inyear AS b
WHERE b.financial_year = '{{y}}' AND b.period_no <= {{p}}
  AND b.release_key = (SELECT MAX(r.release_key) FROM dw.dim_release AS r WHERE r.financial_year = '{{y}}')
  AND b.measure IN (SELECT DISTINCT p.measure FROM dw.fact_plan AS p WHERE p.financial_year = '{{y}}' AND p.is_part_of_other_measure = 0)
  AND b.measure IN {DEL_MEASURES}
"""
PHASED_YTD = f"""
SELECT CAST(SUM(f.amount) AS decimal(38, 4)) FROM dw.fact_plan_phased AS f
WHERE f.financial_year = '{{y}}' AND f.period_no <= {{p}} AND f.is_part_of_other_measure = 0 AND f.measure IN {DEL_MEASURES}
"""
BADGE = f"""
SELECT STRING_AGG(CAST(x.label AS nvarchar(max)), N'; ') WITHIN GROUP (ORDER BY x.edition_label)
FROM (
    SELECT DISTINCT s.edition_label, s.edition_label + N' at ' + g.grain_name AS label
    FROM dw.fact_plan AS f
    JOIN dw.dim_plan_source AS s ON s.plan_source_key = f.plan_source_key
    JOIN dw.dim_plan_grain AS g ON g.grain_code = f.grain_code
    WHERE f.financial_year = '{{y}}' AND f.is_part_of_other_measure = 0 AND f.measure IN {DEL_MEASURES}
) AS x
"""


# the labels of the second panel's card alt text (Position.YearToDateAltText)
ALT_LABEL = {
    "variance": "Variance to phased plan, DEL",
    "status": "Status against the phased plan, DEL",
    "variance_pct": "Variance to phased plan as a percentage, DEL",
    "phased_plan": "Phased plan (derived), DEL",
    "outturn": "Outturn on the plan's basis, DEL",
}


def _one(db, sql):
    return db.columns(sql)[1][0]


def _round(x: Decimal, places: int) -> Decimal:
    return x.quantize(Decimal(1).scaleb(-places), rounding=ROUND_HALF_UP)


def status(pct: Decimal) -> int:
    shown = _round(pct, 3)
    if shown > TOLERANCE:
        return -1
    if shown < RISK:
        return 2
    return 1 if shown < -TOLERANCE else 0


def sign(code: int) -> int:
    return (code > 0) - (code < 0)


WORD = {2: "Under plan: forecasting risk", 1: "Under plan", 0: "On plan", -1: "Over plan"}


def phrase(code: int, amount: Decimal, reference: Decimal, noun: str) -> str:
    bn = _round(amount / Decimal(1000000), 1)
    pct = _round(amount / abs(reference), 3)
    size = f"£{abs(bn):,.1f}bn ({abs(pct) * 100:.1f}%)"
    if code in (1, 2):
        return f"{size} under {noun}" + (RISK_SUFFIX if code == 2 else "")
    if code == -1:
        return f"{size} over {noun}"
    sign_bn = "+" if bn > 0 else MINUS if bn < 0 else ""
    sign_pct = "+" if pct > 0 else MINUS if pct < 0 else ""
    return f"on {noun} ({sign_bn}£{abs(bn):,.1f}bn, {sign_pct}{abs(pct) * 100:.1f}%)"


def generate(root, db):
    current, latest_period, full_year = _one(db, POSITION)
    month_start, month_name = _one(db, MONTH.format(y=current, p=latest_period))
    if isinstance(month_start, str):
        month_start = date.fromisoformat(month_start[:10])

    p1_basis = _one(db, BASIS_YEAR.format(y=full_year))[0]
    p1_plan = _one(db, PLAN_YEAR.format(y=full_year))[0]
    p1_var = p1_basis - p1_plan
    p1_pct = p1_var / abs(p1_plan)
    p1_code = status(p1_pct)
    full_clause = f"{full_year} closed " + phrase(p1_code, p1_var, p1_plan, "plan")

    rows = []
    has_ytd = latest_period < 12
    if has_ytd:
        p2_basis = _one(db, BASIS_YTD.format(y=current, p=latest_period))[0]
        p2_plan = _one(db, PHASED_YTD.format(y=current, p=latest_period))[0]
        p2_var = p2_basis - p2_plan
        p2_pct = p2_var / abs(p2_plan)
        p2_code = status(p2_pct)
        ytd_clause = f"{current} is " + phrase(p2_code, p2_var, p2_plan, f"its phased plan to {month_name}")
        if p1_code == 2 and p2_code == 2:
            headline = (full_clause.replace(RISK_SUFFIX, "") + ", and " + ytd_clause.replace(RISK_SUFFIX, "")
                        + ", both enough to flag as forecasting risks.")
        else:
            headline = full_clause + (", and " if sign(p1_code) == sign(p2_code) else ", but ") + ytd_clause + "."
        ytd_title = f"Variance to phased plan, YTD to {month_start:%b %Y} (DEL)"
        ytd_subtitle = _one(db, BADGE.format(y=current))[0] + "; derived monthly phasing"
        rows += [
            ["year_to_date_clause", ytd_clause],
            ["p2_outturn_plan_basis", p2_basis],
            ["p2_phased_plan", p2_plan],
            ["p2_variance", p2_var],
            ["p2_variance_ppm", _round(p2_pct * Decimal(1000000), 0)],
            ["p2_status_word", WORD[p2_code]],
        ]
        period = f"year to date to {month_start:%B %Y}"
        shown = _round(p2_pct, 3)
        pct_words = (f"{abs(shown) * 100:.1f}% under the phased plan" if shown < 0
                     else f"{shown * 100:.1f}% over the phased plan" if shown > 0 else "0.0%, on the phased plan")
        alt = {
            "variance": phrase(p2_code, p2_var, p2_plan, "the phased plan"),
            "status": WORD[p2_code],
            "variance_pct": pct_words,
            "phased_plan": f"£{_round(p2_plan / Decimal(1000000), 1):,.1f}bn",
            "outturn": f"£{_round(p2_basis / Decimal(1000000), 1):,.1f}bn",
        }
        rows += [[f"p2_alt_{k}", f"{ALT_LABEL[k]}, {period}: {v}"] for k, v in alt.items()]
    else:
        headline = full_clause + "."
        following = f"{int(current[:4]) + 1}-{str(int(current[:4]) + 2)[2:]}"
        ytd_title = "Variance to phased plan, no year to date yet (DEL)"
        ytd_subtitle = f"No {following} data released yet. Full-year {current} is in the first panel."
        rows += [["year_to_date_clause", ""]] + [[k, ""] for k in (
            "p2_outturn_plan_basis", "p2_phased_plan", "p2_variance", "p2_variance_ppm", "p2_status_word")]
        rows += [[f"p2_alt_{k}", f"{label}, year to date: not yet available, because the latest release closes {current}"]
                 for k, label in ALT_LABEL.items()]

    rows += [
        ["headline", headline],
        ["full_year_clause", full_clause],
        ["full_year_title", f"Variance to plan, {full_year} full year (DEL)"],
        ["full_year_subtitle", _one(db, BADGE.format(y=full_year))[0]],
        ["year_to_date_title", ytd_title],
        ["year_to_date_subtitle", ytd_subtitle],
        ["outturn_title", f"Outturn, all budgets, {full_year}"],
        ["department_chart_title", f"Ten largest departments, {full_year} outturn (current structure)"],
        ["p1_outturn_plan_basis", p1_basis],
        ["p1_plan", p1_plan],
        ["p1_variance", p1_var],
        ["p1_variance_ppm", _round(p1_pct * Decimal(1000000), 0)],
        ["p1_status_word", WORD[p1_code]],
        ["p3_outturn", _one(db, OUTTURN_YEAR.format(y=full_year))[0]],
    ]
    return COLUMNS, rows
