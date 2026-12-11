"""Expected rows for tests/dax/802_exec_headline_wording_cases.dax.

The wording is written here again in Python, from the agreed examples ("£8.5bn (1.3%) under plan", "over plan", "on plan
(+£1.3bn, +0.2%)", ", enough to flag as a forecasting risk" for status code 2), with DAX's rounding (half away from
zero). The status code is an input, as in the query: the phrase reads no threshold. It reads no table: the inputs are the
literals of the query."""

from __future__ import annotations

from decimal import ROUND_HALF_UP, Decimal

COLUMNS = ["case", "text", "length"]

MINUS = "−"
RISK_SUFFIX = ", enough to flag as a forecasting risk"

CASES = [
    ("a_under", 1, "-8496888.2175", "645984170", "plan"),
    ("b_under_risk", 2, "-999900000", "1001000000", "its phased plan to September"),
    ("c_over", -1, "999900000", "1001000000", "its phased plan to September"),
    ("d_on_plan_positive", 0, "3000000", "600000000", "plan"),
    ("e_on_plan_negative", 0, "-3000000", "600000000", "its phased plan to September"),
    ("f_on_plan_zero", 0, "0", "600000000", "plan"),
    ("g_under_at_threshold", 1, "-12000000", "600000000", "plan"),
]


def _round(x: Decimal, places: int) -> Decimal:
    return x.quantize(Decimal(1).scaleb(-places), rounding=ROUND_HALF_UP)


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


def generate(root):
    rows = []
    for case, code, amount, reference, noun in CASES:
        text = phrase(code, Decimal(amount), Decimal(reference), noun)
        rows.append([case, text, len(text)])
    big, ref = Decimal("999900000"), Decimal("1001000000")
    longest = ("2025-26 closed " + phrase(2, -big, ref, "plan") + ", but 2026-27 is "
               + phrase(-1, big, ref, "its phased plan to September") + ".")
    both = ("2025-26 closed " + phrase(2, -big, ref, "plan").replace(RISK_SUFFIX, "") + ", and 2026-27 is "
            + phrase(2, -big, ref, "its phased plan to September").replace(RISK_SUFFIX, "")
            + ", both enough to flag as forecasting risks.")
    rows.append(["x_sentence_one_risk_one_over", longest, len(longest)])
    rows.append(["y_sentence_both_risks", both, len(both)])
    return COLUMNS, rows
