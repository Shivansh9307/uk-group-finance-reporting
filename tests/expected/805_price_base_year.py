"""Expected rows for tests/dax/805_price_base_year.dax, from the pinned deflator workbook of the default vintage: the year
whose published index is 100 (model_expected.price_base_year), and the trend chart's title written here again."""

from __future__ import annotations

from ukfr import model_expected

COLUMNS = ["item", "value"]


def generate(root):
    base_year = model_expected.price_base_year(root)
    return COLUMNS, [
        ["price_base_year", base_year],
        ["trend_chart_title", f"Outturn by year, all budgets, in {base_year} prices"],
    ]
