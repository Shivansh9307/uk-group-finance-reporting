"""Expected rows for tests/dax/804_plan_status_boundaries.dax.

The status rule is written here again in Python, on decimals: the variance as a share of a 1,000bn plan (amounts in
GBP thousands), rounded to three decimals (0.1%, as the page shows it) half away from zero, as DAX's ROUND does; then
the bands of standards/stakeholders.md: over plan above the 0.5% tolerance, a forecasting risk below -2%, under plan
below -0.5%, on plan within the band, ends included. It reads no table: the inputs are the literals of the query."""

from __future__ import annotations

from decimal import ROUND_HALF_UP, Decimal

COLUMNS = ["case", "shown", "code", "word"]

PLAN = Decimal("1000000000")
TOLERANCE = Decimal("0.005")
RISK_THRESHOLD = Decimal("-0.02")

CASES = [
    ("a_plus_0_49", "4900000"), ("b_plus_0_50", "5000000"), ("c_plus_0_51", "5100000"), ("d_plus_0_56", "5600000"),
    ("e_minus_0_49", "-4900000"), ("f_minus_0_50", "-5000000"), ("g_minus_0_51", "-5100000"),
    ("h_minus_0_56", "-5600000"), ("i_minus_2_00", "-20000000"), ("j_minus_2_01", "-20100000"),
    ("k_minus_2_06", "-20600000"), ("l_blank", None),
]

WORDS = {2: "Under plan: forecasting risk", 1: "Under plan", 0: "On plan", -1: "Over plan"}


def code_of(shown: Decimal) -> int:
    if shown > TOLERANCE:
        return -1
    if shown < RISK_THRESHOLD:
        return 2
    if shown < -TOLERANCE:
        return 1
    return 0


def generate(root):
    rows = []
    for case, amount in CASES:
        if amount is None:
            rows.append([case, None, None, None])
            continue
        shown = (Decimal(amount) / PLAN).quantize(Decimal("0.001"), rounding=ROUND_HALF_UP)
        code = code_of(shown)
        rows.append([case, f"{shown * 100:.1f}%", code, WORDS[code]])
    return COLUMNS, rows
