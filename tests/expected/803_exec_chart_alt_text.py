"""Expected rows for tests/dax/803_exec_chart_alt_text.dax, from the warehouse and the pinned deflator workbook.

The years come from dw.dim_release by a second route (the last full year is the newest year-end release's year); the
real-terms outturn is test 789's; the departments are test 790's, on the current structure, named by their current form.
The sentences are written here again in Python."""

from __future__ import annotations

from decimal import ROUND_HALF_UP, Decimal

from ukfr import model_expected

COLUMNS = ["item", "value"]

FULL_YEAR = """
SELECT TOP (1) financial_year FROM dw.dim_release WHERE is_year_end_release = 1 ORDER BY release_seq DESC
"""
OUTTURN_BY_YEAR = """
SELECT p.financial_year, CAST(SUM(f.amount_delta) AS decimal(38, 4))
FROM dw.fact_outturn AS f JOIN dw.dim_period AS p ON p.period_key = f.period_key
WHERE p.financial_year <= '{y}'
GROUP BY p.financial_year
"""
DEPARTMENTS = """
SELECT nm.department_name, CAST(SUM(f.amount_delta) AS decimal(38, 4))
FROM dw.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key
JOIN dw.current_structure_department AS d ON d.department_key = f.current_department_key
JOIN dw.dim_department AS nm ON nm.department_key = d.current_form_key
WHERE p.financial_year = '{y}'
GROUP BY nm.department_name
"""


def _bn(x: Decimal) -> str:
    return f"{(x / Decimal(1000000)).quantize(Decimal(1), rounding=ROUND_HALF_UP):,}"


def _pct(x: Decimal) -> str:
    return f"{(x * 100).quantize(Decimal(1), rounding=ROUND_HALF_UP)}%"


def generate(root, db):
    full_year = db.columns(FULL_YEAR)[1][0][0]
    factor = model_expected.real_terms_factors(root)
    base_year = model_expected.price_base_year(root)
    _, rows = db.columns(OUTTURN_BY_YEAR.format(y=full_year))
    real = {y: a * factor[y] for y, a in rows if a is not None}
    years = sorted(real)
    first, last = years[0], years[-1]
    peak = max(years, key=lambda y: real[y])
    change = (real[last] - real[first]) / real[first]
    trend = (
        f"Column chart of outturn of all budgets by financial year, {first} to {last}, in {base_year} prices. "
        f"{last} was £{_bn(real[last])}bn, {_pct(abs(change))} {'above' if change >= 0 else 'below'} {first}; "
        f"the highest year was {peak} at £{_bn(real[peak])}bn."
    )
    _, deps = db.columns(DEPARTMENTS.format(y=full_year))
    deps = sorted(((n, a) for n, a in deps if a is not None), key=lambda t: t[1], reverse=True)
    total = sum(a for _, a in deps)
    top_ten = sum(a for _, a in deps[:10])
    department = (
        f"Bar chart of the ten departments with the largest outturn in {full_year}, current structure. "
        f"{deps[0][0]} is the largest at £{_bn(deps[0][1])}bn; the ten together are {_pct(top_ten / total)} of all "
        "departmental outturn."
    )
    return COLUMNS, [["department_chart_alt_text", department], ["trend_chart_alt_text", trend]]
