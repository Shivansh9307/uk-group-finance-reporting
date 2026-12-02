# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Compact a capture written by tools/xe_capture.ps1 into the form that is committed.

The Mashup Engine sends schema probes (columns, keys, foreign keys of the views it is about to read) before it reads
data. They say nothing about what a query sent to the source, so they are collapsed into one summary row per kind with a
count. Every other statement is kept in full, with its client, duration and row count. The script stops when a path of
this machine, a user profile folder or a machine name from the environment is left in the text.

Usage:
    uv run tools/compact_xe.py <raw.csv> <out.csv>
"""
from __future__ import annotations

import csv
import os
import re
import sys
from pathlib import Path

PROBES = [
    ("schema probe: columns of the views to be read", re.compile(r"^select s\.name \[TABLE_SCHEMA\], o\.name \[TABLE_NAME\], c\.name \[COLUMN_NAME\]", re.I)),
    ("schema probe: unique keys of the views to be read", re.compile(r"^select s\.name \[TABLE_SCHEMA\], o\.name \[TABLE_NAME\], i\.name \[INDEX_NAME\]", re.I)),
    ("schema probe: foreign keys", re.compile(r"^select convert\(nvarchar, fk\.object_id\) \[FK_NAME\]", re.I)),
    ("schema probe: tables and views of the database", re.compile(r"^select t\.\[TABLE_CATALOG\]", re.I)),
    ("schema probe: routines of the database", re.compile(r"^select r\.\[ROUTINE_SCHEMA\]", re.I)),
    ("connection housekeeping: server version probe", re.compile(r"^SELECT @@version", re.I)),
    ("connection housekeeping: sp_reset_connection", re.compile(r"^exec sp_reset_connection", re.I)),
]


def _kind(statement: str) -> str | None:
    for name, pattern in PROBES:
        if pattern.search(statement.strip()):
            return name
    return None


def _forbidden() -> list[str]:
    out = [r"[A-Za-z]:\\Users\\", r"[A-Za-z]:/Users/"]
    for var in ("COMPUTERNAME", "USERNAME", "USERDOMAIN"):
        value = os.environ.get(var, "")
        if len(value) >= 3:
            out.append(re.escape(value))
    return out


def compact(raw: Path, out: Path) -> tuple[int, int]:
    with raw.open(encoding="utf-8", newline="") as fh:
        rows = list(csv.DictReader(fh))
    kept: list[list[str]] = []
    probes: dict[str, list[dict]] = {}
    for r in rows:
        kind = _kind(r["statement"])
        if kind:
            probes.setdefault(kind, []).append(r)
        else:
            kept.append([r["event"], r["client_app"], r["duration_ms"], r["row_count"], r["statement"]])
    summary = [
        [
            "summary",
            "Mashup Engine",
            "",
            "",
            f"{len(items)} x {kind} (the first took {items[0]['duration_ms']} ms)",
        ]
        for kind, items in sorted(probes.items())
    ]
    text_rows = summary + kept
    patterns = [re.compile(p, re.I) for p in _forbidden()]
    for row in text_rows:
        for cell in row:
            for p in patterns:
                if p.search(cell):
                    raise SystemExit(f"{raw.name}: a local path or machine name is left in the text: {cell[:80]}")
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(["event", "client_app", "duration_ms", "row_count", "statement"])
        w.writerows(text_rows)
    return len(rows), len(kept)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    total, data = compact(Path(sys.argv[1]), Path(sys.argv[2]))
    print(f"{total} statements, {data} kept in full, the rest summarised")
