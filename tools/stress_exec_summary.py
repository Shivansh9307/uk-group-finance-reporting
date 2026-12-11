"""Stress test of the executive summary's status wording (design rule GOV-03, states S1 to S3 of the standard).

A query-scoped override of [Outturn (plan basis)] is seen only by expressions defined in the same query, not by model
measures that read it. So this script copies the committed expressions of the status measures, the status words and the
headline from the TMDL files into each query, under their own names: the queries run the model's text, not a second copy
of the rule. The override sets the actual to the plan times a factor, one factor for the full year and one for the year to
date, so the expected status of each state follows from the factor, [Plan Tolerance] and [Underspend Risk Threshold]
alone, with the variance rounded to 0.1% as PlanStatus.FromVariance rounds it.

  python tools/stress_exec_summary.py write <query dir>     write one query per state
  powershell.exe -NoProfile -File tools/run_dax.ps1 -QueryDir <query dir> -OutDir <result dir>
  python tools/stress_exec_summary.py check <result dir>    compare with the expected states; write the evidence CSV
"""

from __future__ import annotations

import csv
import re
import sys
from decimal import ROUND_HALF_UP, Decimal
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TABLES = ROOT / "model" / "UKGroupFinance.SemanticModel" / "definition" / "tables"
EVIDENCE = ROOT / "evidence" / "report" / "stress_exec_summary.csv"

# The measures that read [Outturn (plan basis)], directly or through another measure of this list, and so must be
# defined in the query for the override to reach them.
COPIED = [
    ("Fact Plan", "Plan Status"),
    ("Fact Plan", "Plan Status Word"),
    ("Fact Plan Phased (derived)", "Phased Plan Status"),
    ("Fact Plan Phased (derived)", "Phased Plan Status Word"),
    ("Fact Outturn", "Full Year Message"),
    ("Fact Outturn", "Year to Date Message"),
    ("Fact Outturn", "Headline Message"),
]

# state: (full-year factor, year-to-date factor). S1 to S3 as in standards/design-rules.md; S4 puts both clauses beyond
# the forecasting-risk threshold, the longest wording.
STATES = {
    "s0_now": None,
    "s1": ("1.012", "0.985"),
    "s2": ("0.99", "0.97"),
    "s3": ("1.002", "0.997"),
    "s4_both_risk": ("0.97", "0.97"),
}

RISK_WORD = "Under plan: forecasting risk"
# the direction of each status word: the sign of its status code
DIRECTION = {RISK_WORD: 1, "Under plan": 1, "On plan": 0, "Over plan": -1}


def measure_expression(table: str, name: str) -> str:
    """The DAX of a measure as the TMDL file holds it, without the TMDL indentation."""
    lines = (TABLES / f"{table}.tmdl").read_text(encoding="utf-8").replace("\r\n", "\n").split("\n")
    head = re.compile(r"^\tmeasure (?:'" + re.escape(name) + r"'|" + re.escape(name) + r") =(.*)$")
    for i, line in enumerate(lines):
        m = head.match(line)
        if not m:
            continue
        if m.group(1).strip():
            return m.group(1).strip()
        body = []
        for nxt in lines[i + 1:]:
            if nxt.startswith("\t\t\t") or nxt == "":
                body.append(nxt[3:])
            else:
                break
        return "\n".join(body).strip()
    raise SystemExit(f"measure {table}[{name}] not found")


def tolerance() -> Decimal:
    return Decimal(measure_expression("Fact Plan", "Plan Tolerance"))


def risk_threshold() -> Decimal:
    return Decimal(measure_expression("Fact Plan", "Underspend Risk Threshold"))


def query(state: str) -> str:
    out = [f"// {state}: written by tools/stress_exec_summary.py from the TMDL files", "DEFINE"]
    for table, name in COPIED:
        body = measure_expression(table, name).replace("\n", "\n        ")
        out.append(f"    MEASURE '{table}'[{name}] =\n        {body}")
    factors = STATES[state]
    if factors:
        fy, ytd = factors
        out.append(
            "    MEASURE 'Fact Outturn'[Outturn (plan basis)] =\n"
            f"        IF ( ISFILTERED ( 'Fiscal Period' ), [Plan (phased)] * {ytd}, [Plan] * {fy} )"
        )
    out.append(
        """EVALUATE
CALCULATETABLE (
    ROW (
        "headline", [Headline Message],
        "full_year_card", CALCULATE ( [Plan Status Word], 'Fiscal Year'[Is Last Full Year] = TRUE () ),
        "year_to_date_card", CALCULATE ( [Phased Plan Status Word], 'Fiscal Period'[Is Year To Date] = TRUE () ),
        "full_year_clause", [Full Year Message],
        "year_to_date_clause", [Year to Date Message]
    ),
    TREATAS ( { "RDEL_EX_DEPN", "CDEL" }, 'Fact Plan'[Plan Measure] )
)
"""
    )
    return "\n".join(out)


def expected_word(factor: str) -> str:
    pct = (Decimal(factor) - 1).quantize(Decimal("0.001"), rounding=ROUND_HALF_UP)
    tol = tolerance()
    if pct > tol:
        return "Over plan"
    if pct < risk_threshold():
        return RISK_WORD
    return "Under plan" if pct < -tol else "On plan"


def clause_word(clause: str) -> str:
    if " closed on plan" in clause or " is on its phased plan" in clause:
        return "On plan"
    if " under " in clause:
        return RISK_WORD if clause.endswith(", enough to flag as a forecasting risk") else "Under plan"
    if " over " in clause:
        return "Over plan"
    return "none"


def joining_word_as_expected(r: dict) -> bool:
    """"and" when both statuses point the same way, "but" when they differ; one risk wording when both are risks."""
    if not r["year_to_date_clause"]:
        return r["headline"] == r["full_year_clause"] + "."
    if r["full_year_card"] == RISK_WORD and r["year_to_date_card"] == RISK_WORD:
        return r["headline"].endswith(", both enough to flag as forecasting risks.") and ", and " in r["headline"]
    same = DIRECTION.get(r["full_year_card"]) == DIRECTION.get(r["year_to_date_card"])
    return (", and " if same else ", but ") in r["headline"]


def write(qdir: Path) -> None:
    qdir.mkdir(parents=True, exist_ok=True)
    for state in STATES:
        (qdir / f"{state}.dax").write_text(query(state), encoding="utf-8", newline="\n")
    print(f"wrote {len(STATES)} queries to {qdir}")


def check(rdir: Path) -> int:
    rows, failures = [], 0
    for state, factors in STATES.items():
        r = next(csv.DictReader((rdir / f"{state}.csv").open(encoding="utf-8")))
        exp_fy = expected_word(factors[0]) if factors else ""
        exp_ytd = expected_word(factors[1]) if factors else ""
        checks = {
            "full_year_card_as_expected": not factors or r["full_year_card"] == exp_fy,
            "year_to_date_card_as_expected": not factors or r["year_to_date_card"] == exp_ytd,
            "full_year_clause_matches_card": clause_word(r["full_year_clause"]) == r["full_year_card"],
            "year_to_date_clause_matches_card": clause_word(r["year_to_date_clause"]) == r["year_to_date_card"],
            "headline_holds_both_clauses": r["headline"].replace(", both enough to flag as forecasting risks", "").startswith(
                r["full_year_clause"].replace(", enough to flag as a forecasting risk", "")
            ),
            "joining_word_by_direction": joining_word_as_expected(r),
            "no_derived_in_headline": "(derived)" not in r["headline"],
        }
        ok = all(checks.values())
        failures += not ok
        rows.append({
            "state": state,
            "full_year_factor": factors[0] if factors else "",
            "year_to_date_factor": factors[1] if factors else "",
            "expected_full_year": exp_fy,
            "full_year_card": r["full_year_card"],
            "expected_year_to_date": exp_ytd,
            "year_to_date_card": r["year_to_date_card"],
            "headline": r["headline"],
            "headline_length": len(r["headline"]),
            "result": "pass" if ok else "fail: " + ", ".join(k for k, v in checks.items() if not v),
        })
    EVIDENCE.parent.mkdir(parents=True, exist_ok=True)
    with EVIDENCE.open("w", encoding="utf-8", newline="\n") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    for row in rows:
        print(f"{row['state']}: {row['full_year_card']} / {row['year_to_date_card']}: {row['result']}")
    return 1 if failures else 0


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("write", "check"):
        raise SystemExit(__doc__)
    if sys.argv[1] == "write":
        write(Path(sys.argv[2]))
    else:
        sys.exit(check(Path(sys.argv[2])))
