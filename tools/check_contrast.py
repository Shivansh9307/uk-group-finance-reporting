"""Contrast check of the report theme (WCAG 2.1 relative luminance).

Reads the theme the report registers, checks the text colours against the backgrounds they sit on (4.5:1) and the data
and semantic colours against the backgrounds the marks sit on (3:1), and writes a CSV. Exit status 1 if any pair fails.

    uv run --project pipeline python -I tools/check_contrast.py [--out evidence/report/contrast.csv]
"""

import argparse
import csv
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
THEME = ROOT / "model" / "UKGroupFinance.Report" / "StaticResources" / "RegisteredResources" / "ukfr-finance.json"

PAGES = ROOT / "model" / "UKGroupFinance.Report" / "definition" / "pages"

# inline colours that pbir writes on text boxes and that the theme cannot reach (found in the report files)
TEXTBOX_GREY = "#666666"


def lin(c: int) -> float:
    v = c / 255
    return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4


def luminance(hex_colour: str) -> float:
    h = hex_colour.lstrip("#")
    r, g, b = (int(h[i : i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def ratio(a: str, b: str) -> float:
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def pairs(theme: dict) -> list[tuple[str, str, str, str, float]]:
    """(kind, name, foreground, background, minimum ratio)"""
    white = theme["background"]  # the background of every visual
    page = theme["backgroundLight"]  # the page background, behind text boxes and buttons
    out = []
    for name, fg in (
        ("foreground", theme["foreground"]),
        ("secondLevelElements", theme["secondLevelElements"]),
        ("textClasses.label", theme["textClasses"]["label"]["color"]),
        ("neutral", theme["neutral"]),
        ("hyperlink", theme["hyperlink"]),
    ):
        out.append(("text", name, fg, white, 4.5))
        out.append(("text", name, fg, page, 4.5))
    out.append(("text", "text box grey (written by pbir)", TEXTBOX_GREY, page, 4.5))
    for i, c in enumerate(theme["dataColors"]):
        out.append(("mark", f"dataColors[{i}]", c, white, 3.0))
    for name in ("good", "bad", "null"):
        out.append(("mark", name, theme[name], white, 3.0))
    out.extend(series_pairs(white))
    out.extend(nav_pairs(theme))
    return out


def theme_colour(theme: dict, expr: dict) -> str:
    """A ThemeDataColor reference as Desktop draws it: ColorId 2 onwards are the data colours, and a positive Percent mixes
    the colour towards white (ColorId 2 at 0.8 drew #D9D9D9 from #404040, seen on the canvas 2026-12-10)."""
    ref = expr["ThemeDataColor"]
    assert ref["ColorId"] >= 2, ref
    base = theme["dataColors"][ref["ColorId"] - 2].lstrip("#")
    pct = float(ref.get("Percent", 0))
    rgb = [int(base[i : i + 2], 16) for i in (0, 2, 4)]
    rgb = [round(c + (255 - c) * pct) if pct >= 0 else round(c * (1 + pct)) for c in rgb]
    return "#" + "".join(f"{c:02X}" for c in rgb)


def nav_pairs(theme: dict) -> list[tuple[str, str, str, str, float]]:
    """The page buttons (LAY-02, WCAG 1.4.11): the outline from the theme's button style against the page and against the
    current-page fill, which is read from the executive summary's first button; and the button text on that fill."""
    outline = next(
        e["lineColor"]["solid"]["color"]
        for e in theme["visualStyles"]["actionButton"]["*"]["outline"]
        if e.get("$id") == "default"
    )
    page = theme["visualStyles"]["page"]["*"]["background"][0]["color"]["solid"]["color"]
    fill = None
    for f in sorted(PAGES.glob("*/page.json")):
        if json.loads(f.read_text(encoding="utf-8")).get("displayName") != "Executive summary":
            continue
        objects = json.loads((f.parent / "visuals" / "nav_01" / "visual.json").read_text(encoding="utf-8"))["visual"]["objects"]
        for entry in objects["fill"]:
            colour = entry["properties"].get("fillColor")
            if colour:
                fill = theme_colour(theme, colour["solid"]["color"]["expr"])
    assert fill, "no current-page fill on the executive summary's first button"
    return [
        ("control", "button outline against the page", outline, page, 3.0),
        ("control", "button outline against the current-page fill", outline, fill, 3.0),
        ("text", "button text (secondLevelElements) on the current-page fill", theme["secondLevelElements"], fill, 4.5),
    ]


def series_pairs(white: str) -> list[tuple[str, str, str, str, float]]:
    """The per-method colours set on the forecast accuracy charts (one pair for each method and colour, de-duplicated)."""
    found: dict[tuple[str, str], None] = {}
    for f in sorted(PAGES.glob("*/page.json")):
        if json.loads(f.read_text(encoding="utf-8")).get("displayName") != "Forecast accuracy":
            continue
        for vf in sorted(f.parent.glob("visuals/*/visual.json")):
            objects = json.loads(vf.read_text(encoding="utf-8")).get("visual", {}).get("objects", {})
            for dp in objects.get("dataPoint", []):
                try:
                    colour = dp["properties"]["fill"]["solid"]["color"]["expr"]["Literal"]["Value"].strip("'")
                    method = dp["selector"]["data"][0]["scopeId"]["Comparison"]["Right"]["Literal"]["Value"].strip("'")
                except (KeyError, IndexError):
                    continue
                found[(method, colour)] = None
    return [("series", f"forecast accuracy: {m}", c, white, 3.0) for m, c in sorted(found)]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="evidence/report/contrast.csv")
    args = ap.parse_args()
    theme = json.loads(THEME.read_text(encoding="utf-8"))
    rows = []
    for kind, name, fg, bg, need in pairs(theme):
        r = ratio(fg, bg)
        rows.append([kind, name, fg, bg, f"{r:.2f}", f"{need:.1f}", "pass" if r >= need else "FAIL"])
    # favourable and adverse differ by luminance as well as by hue (a colour-vision check, no threshold in WCAG for it)
    r = ratio(theme["good"], theme["bad"])
    rows.append(["pair", "good against bad", theme["good"], theme["bad"], f"{r:.2f}", "2.0", "pass" if r >= 2.0 else "FAIL"])
    out = Path(args.out)
    if not out.is_absolute():
        out = ROOT / out
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["kind", "name", "colour", "against", "ratio", "minimum", "result"])
        w.writerows(rows)
    bad = [r for r in rows if r[-1] == "FAIL"]
    print(f"{len(rows)} pairs, {len(bad)} fail")
    for r in bad:
        print("  ", *r)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
