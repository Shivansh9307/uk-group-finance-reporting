# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Summarise aggregation traces and Extended Events captures into one small JSON file that can be committed.

For each case the file holds what decides a hit or a miss:
  - the rewrite events of the engine (`AggregateTableRewriteQuery`): match found with the table it was mapped to, or
    attempt failed with the reason and the column;
  - how many storage-engine queries and DirectQuery events the query made, the rows returned and the total time;
  - the SQL the DirectQuery event carried, with white space collapsed;
  - the statements SQL Server itself saw for that run (an Extended Events capture of tools/xe_capture.ps1): how many,
    and for each the client, the duration, the row count and the first 160 characters of the text. Connection
    housekeeping and schema probes are counted out by tools/compact_xe.py.

Input names are matched on the case: `<trace folder>/<anything>_<case>.json` ends with the case of `<xe folder>/xe_<case>.csv`.
The script stops if a drive path, a user profile folder or this machine's name is left in the text.

Usage:
    uv run tools/summarise_aggregations.py <trace folder> <xe folder> <out.json>
"""
from __future__ import annotations

import csv
import json
import os
import re
import socket
import sys
from pathlib import Path


def _forbidden() -> list[re.Pattern]:
    out = [r"[A-Za-z]:\\\\?Users", r"[A-Za-z]:/Users"]
    for value in (socket.gethostname(), os.environ.get("USERNAME", ""), os.environ.get("COMPUTERNAME", "")):
        if len(value) >= 3:
            out.append(re.escape(value))
    return [re.compile(p, re.I) for p in out]


def _clean(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def summarise(trace_dir: Path, xe_dir: Path) -> dict:
    cases = []
    for path in sorted(trace_dir.glob("*.json")):
        trace = json.loads(path.read_text(encoding="utf-8-sig"))
        xe_path = next(
            (
                x
                for x in sorted(xe_dir.glob("xe_*.csv"), key=lambda f: -len(f.stem))  # the longest case name wins
                if path.stem.endswith("_" + x.stem[len("xe_") :])
            ),
            None,
        )
        case = xe_path.stem[len("xe_"):] if xe_path else path.stem
        statements = []
        if xe_path:
            with xe_path.open(encoding="utf-8", newline="") as fh:
                for r in csv.DictReader(fh):
                    if r["event"] == "summary":
                        continue
                    statements.append(
                        {
                            "client": r["client_app"],
                            "duration_ms": float(r["duration_ms"] or 0),
                            "row_count": int(r["row_count"] or 0),
                            "statement": _clean(r["statement"])[:160],
                        }
                    )
        cases.append(
            {
                "case": case,
                "query_file": Path(trace["query_file"]).name,
                "cold_cache": trace.get("cold"),
                "rows_returned": trace["rows_returned"],
                "total_ms": trace["total_ms"],
                "storage_engine_queries": trace["se_query_count"],
                "direct_query_events": len(trace["direct_query"]),
                "rewrite_events": trace["aggregation_rewrites"],
                "direct_query_sql": [_clean(q.get("sql") or "") for q in trace["direct_query"]],
                "statements_that_reached_sql_server": len(statements) if xe_path else None,
                "statements": statements,
            }
        )
    return {"cases": cases}


if __name__ == "__main__":
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    result = summarise(Path(sys.argv[1]), Path(sys.argv[2]))
    text = json.dumps(result, indent=2) + "\n"
    for p in _forbidden():
        if p.search(text):
            raise SystemExit(f"a local path or machine name is left in the summary ({p.pattern})")
    out = Path(sys.argv[3])
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(text, encoding="utf-8", newline="\n")
    print(f"{len(result['cases'])} case(s) -> {out.as_posix()}")
