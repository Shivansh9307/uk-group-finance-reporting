"""Every count in README.md and every insight figure in README.md and docs/insights.md equals the file it comes from.

Each case pairs a display string with the source it is computed from. The test fails if the README or the insights page
does not contain that string (white space is collapsed, so a line break inside a sentence does not matter).

Rounding rules: an amount shown in billions or millions is the file's value divided by 1e6 (thousands to billions, or
pounds to millions), rounded to the places shown, halves away from zero. A per cent is the ratio times 100, rounded to
one place the same way. A figure that a screenshot-figures row already holds is compared as that row displays it,
without the pound sign and without the sign.
"""

from __future__ import annotations

import csv
import json
import re
from decimal import ROUND_HALF_UP, Decimal

import pytest


def _rows(root, rel):
    with (root / rel).open(encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def _text(root, rel):
    return re.sub(r"\s+", " ", (root / rel).read_text(encoding="utf-8"))


def _q(value, places):
    return Decimal(value).quantize(Decimal(1).scaleb(-places), rounding=ROUND_HALF_UP)


def _bn(thousands, places=2):
    """GBP thousand to billions."""
    return f"{_q(Decimal(thousands) / 1_000_000, places):,}"


def _pct(num, den, places=1):
    return f"{_q(Decimal(num) / Decimal(den) * 100, places)}"


def _fig(root, page, label):
    for r in _rows(root, "evidence/report/screenshot_figures.csv"):
        if r["page"] == page and r["label"] == label:
            return r["displayed"].replace("£", "").lstrip("-")
    raise AssertionError(f"no figure {page} / {label}")


def _fig_pounds(root, page, label):
    return Decimal(_fig(root, page, label).replace(",", ""))


def _cases(root):
    """(name, document, expected display string)."""
    c = []
    fc = [r for r in _rows(root, "evidence/build/file_control.csv") if r["primary_for_release"] == "Y"]
    n = len(fc)
    assert n == sum(r["overall_status"] == "pass" for r in fc)
    c.append(("releases tie", "README.md", f"{n} of {n}"))
    dax = _rows(root, "evidence/model/dax_tests.csv")
    assert all(r["status"] == "pass" for r in dax)
    c.append(("dax tests", "README.md", f"{len(dax)} of {len(dax)}"))
    rls = _rows(root, "evidence/model/rls_tests.csv")
    assert all(r["status"] == "pass" for r in rls)
    c.append(("role cases", "README.md", f"{len(rls)} of {len(rls)}"))
    c.append(("role cases in the table", "README.md", f"{len(rls)} role cases"))
    ledger = json.loads((root / "evidence/ledger.json").read_text(encoding="utf-8"))
    c.append(("ledger files", "README.md", f"ledger of {len(ledger['files'])} files"))
    pytest_rows = {r["metric"]: r["value"] for r in _rows(root, "evidence/full/pytest_summary.csv")}
    c.append(("pytest passed", "docs/evidence.md", f"{pytest_rows['passed']} passed, {pytest_rows['failed']} failed"))
    plan = _rows(root, "evidence/full/plan_variance_reconciliation.csv")
    c.append(("plan cells", "README.md", f"| {len(plan)} |"))
    c.append(("plan cells (insights)", "docs/insights.md", f"covers {len(plan)} cells"))
    counts = {}
    for r in plan:
        counts[r["verdict_class"]] = counts.get(r["verdict_class"], 0) + 1
    c.append((
        "plan verdicts", "docs/insights.md",
        f"{counts['ok']} ok, {counts['fixed']} fixed, {counts['explained']} explained "
        f"and {counts['unexplained']} unexplained",
    ))
    cases = json.loads((root / "evidence/aggregations/aggregation_cases.json").read_text(encoding="utf-8"))["cases"]
    hits = [x for x in cases if x["case"].startswith("hit_")]
    assert hits and all(x["statements_that_reached_sql_server"] == 0 for x in hits)
    c.append(("aggregation hit", "README.md", "0 statements sent to SQL Server"))
    click = _rows(root, "evidence/report/click_test.csv")
    p = sum(r["result"] == "pass" for r in click)
    c.append(("click test", "README.md", f"{len(click)} steps of a click test"))
    c.append(("click test pass", "README.md", f"{p} pass and {len(click) - p} is observed, not verified"))
    figs = _rows(root, "evidence/report/screenshot_figures.csv")
    c.append(("figures read off screenshots", "README.md", f"The {len(figs)} figures"))
    bpa = _rows(root, "evidence/bpa/bpa_counts.csv")
    mine = len(re.findall(r'"ID":\s*"UKFR_', (root / "te/bpa/rules.json").read_text(encoding="utf-8")))
    c.append(("bpa rules", "README.md", f"{len(bpa)} Best Practice Analyzer rules, {mine} of them mine"))
    c.append(("excel cells", "README.md", f"{len(_rows(root, 'evidence/excel/pivot_cells.csv'))} cells"))

    # insight 1 and 2: the plan variance, summed from the reconciliation cells
    def tot(year, measures, col):
        return sum(Decimal(r[col]) for r in plan if r["financial_year"] == year and r["measure"] in measures)

    del_m, all_m, ame_m = ("RDEL_EX_DEPN", "CDEL"), ("RDEL_EX_DEPN", "CDEL", "RAME", "CAME"), ("RAME", "CAME")
    dv, dp = tot("2025-26", del_m, "variance"), tot("2025-26", del_m, "plan_amount")
    av, ap = tot("2025-26", all_m, "variance"), tot("2025-26", all_m, "plan_amount")
    for doc in ("README.md", "docs/insights.md"):
        c.append(("del variance pct", doc, f"-{_pct(-dv, dp)}%"))
        c.append(("all-measure variance pct", doc, f"-{_pct(-av, ap)}%"))
        c.append(("del plan", doc, f"{_bn(dp)}bn"))
    c.append(("del variance", "README.md", f"{_bn(dv)}bn"))
    c.append(("all-measure variance", "README.md", f"{_bn(av)}bn"))
    ame = [abs(tot(y, ame_m, "variance")) for y in ("2022-23", "2023-24", "2024-25", "2025-26")]
    c.append(("ame variance low", "README.md", f"{_bn(min(ame), 1)}bn to {_bn(max(ame), 1)}bn"))
    rame = [r for r in plan if r["financial_year"] == "2024-25" and r["measure"] == "RAME"]
    for name, col in (("in-year", "outturn"), ("annual", "outturn_annual"), ("pesa", "outturn_pesa")):
        c.append((f"ame 2024-25 {name}", "README.md", f"{_bn(sum(Decimal(r[col] or 0) for r in rame), 1)}bn"))
    # insight 3: Defence capital DEL
    d = next(
        r for r in plan
        if r["financial_year"] == "2025-26" and r["sr_group_name"] == "Defence" and r["measure"] == "CDEL"
    )
    c.append(("defence under plan", "README.md", f"{_pct(-Decimal(d['variance_share']), 1)}% under plan"))
    gap = abs(Decimal(d["outturn"]) - Decimal(d["outturn_pss"])) / Decimal(d["outturn_pss"])
    c.append(("defence pss gap", "README.md", f"within {_pct(gap, 1)}% of the outturn"))
    # insight 4: pay bridge
    c.append(("paybill change", "README.md", f"{_fig(root, '11_pay_bridge', 'Change in paybill')}"))
    for label, key in (("Total row: rate", "rate"), ("Total row: volume", "volume")):
        m = _q(_fig_pounds(root, "11_pay_bridge", label) / 1_000_000, 1)
        c.append((f"pay {key}", "README.md", f"£{m:,}m"))
    c.append(("paybill mapped", "README.md", _fig(root, "11_pay_bridge", "Total row: paybill mapped")))
    # insight 5: forecasts
    for label in ("Dept WAPE, all returns", "Dept WAPE, excl. flagged", "Flagged return cells"):
        c.append((label, "README.md", _fig(root, "12_forecast_accuracy", label)))
    fr = (root / "docs/data-dictionary/forecast-returns.md").read_text(encoding="utf-8")
    line = re.search(r"FY2021-22 ([\d.]+%) / ([\d.]+%) / ([\d.]+%)", fr)
    assert line
    a, b, m = line.groups()
    c.append(("fy2021-22 methods", "README.md", f"{a} against {b} and {m} in FY2021-22"))
    # items 6 to 10 and 12 of the insights page
    model = _text(root, "docs/model.md")
    for s in ("8,645,154,822", "13,885,737"):
        assert s in model
        c.append((f"unit error {s}", "docs/insights.md", s))
    for label, page in (("As at March 2026 release", "04_restatements"), ("As first reported", "04_restatements"),
                        ("Revision since first reported", "04_restatements")):
        c.append((label, "docs/insights.md", _fig(root, page, label)))
    c.append(("dept revision", "docs/insights.md", _fig(root, "06_department_detail", "Revision since first reported")))
    c.append(("dept revision pct", "docs/insights.md", _fig(root, "06_department_detail", "Revision %")))
    for label in ("Gap: operating income, 2024-25", "Gap: operating expenses, 2024-25", "Gap: total assets, 2024-25",
                  "Gap: cash, 2024-25", "2019-20 operating income: gap", "2019-20 operating income: provider sum",
                  "2019-20 operating income: consolidated"):
        c.append((label, "docs/insights.md", _fig(root, "10_nhs_elimination_control", label)))
    for label in ("2024-25 net change: derived", "2024-25 net change: published"):
        c.append((label, "docs/insights.md", _fig(root, "09_nhs_cash_flow", label)))
    years = _rows(root, "evidence/full/allocation_year_summary.csv")
    alloc = next(r for r in years if r["financial_year"] == "2025-26")
    c.append(("pool", "docs/insights.md", f"{int(alloc['pool_amount']):,} thousand"))
    c.append(("participants", "docs/insights.md", f"the {alloc['participants']} departments"))
    c.append(("no workforce", "docs/insights.md", f"{alloc['no_workforce_departments']} live departments"))
    recon = _text(root, "docs/reconciliation.md")
    for s in ("-0.46%", "-0.36%", "-8.66bn", "-10.53bn", "1.11bn", "6.18bn"):
        assert s in recon
        c.append((f"honesty {s}", "docs/insights.md", s))
    return c


def test_every_readme_and_insight_figure_equals_its_source(repo_root):
    texts = {}
    missing = []
    cases = _cases(repo_root)
    assert len(cases) > 60
    for name, doc, expected in cases:
        texts.setdefault(doc, _text(repo_root, doc))
        if expected not in texts[doc]:
            missing.append(f"{name}: '{expected}' not in {doc}")
    assert not missing, "\n".join(missing)


def test_the_department_is_the_most_accurate_method_in_all_five_years_as_the_readme_says(repo_root):
    doc = (repo_root / "docs/data-dictionary/forecast-returns.md").read_text(encoding="utf-8")
    triples = re.findall(r"(FY20\d\d-\d\d) ([\d.]+)% / ([\d.]+)% / ([\d.]+)%", doc)
    years = {t[0]: [float(v) for v in t[1:]] for t in triples if t[0] >= "FY2018-19"}
    assert len(years) == 5, years
    for year, (dept, run_rate, seasonal) in years.items():
        assert dept < run_rate and dept < seasonal, year
    assert "all five years" in _text(repo_root, "README.md")


@pytest.mark.parametrize("doc", ["README.md", "docs/insights.md"])
def test_no_hype_words_and_no_backticked_numbers(repo_root, doc):
    text = (repo_root / doc).read_text(encoding="utf-8")
    for word in ("enterprise-grade", "cutting-edge", "seamless", "robust", "leveraged"):
        assert word not in text.lower(), word
    assert not re.search(r"`[-£]?[\d,.]+(bn|m|%)?`", text), "a number is wrapped in backticks"
