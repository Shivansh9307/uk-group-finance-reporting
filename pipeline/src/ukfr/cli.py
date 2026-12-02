"""Command line: fetch, build, scale, as-sidecar, build-summary, control, inventory, real-totals, negative-control,
expected, dax-compare, rls-expected, rls-compare, model-docs, ledger, profile, zip-head."""

from __future__ import annotations

import argparse
import sys
from collections import Counter
from pathlib import Path

from . import zipstream
from .config import find_repo_root, load_settings
from .fetch import run_fetch
from .http import Client
from .verify import verify


def _fetch(args) -> int:
    root = find_repo_root()
    settings = load_settings(root)
    if args.verify:
        res = verify(root, settings)
        for w in res.warnings:
            print("warning:", w)
        for f in res.failures:
            print("FAIL:", f)
        print(res.line())
        return 0 if res.ok else 1
    known = {s.id for s in settings.sources}
    bad = [s for s in args.source or [] if s not in known]
    if bad:
        print(f"unknown source id(s): {', '.join(bad)}; known: {', '.join(sorted(known))}", file=sys.stderr)
        return 2
    client = Client(settings.user_agent, min_interval=settings.min_interval)
    try:
        summary = run_fetch(
            root,
            settings,
            client,
            source_ids=args.source,
            catalogue_only=args.catalogue_only,
            accept_changes=args.accept_changes,
        )
    finally:
        client.close()
    for n in summary.notes:
        print("note:", n)
    for w in summary.warnings:
        print("warning:", w)
    for e in summary.errors:
        print("ERROR:", e)
    counts = Counter((r.source_id, r.fetched) for r in summary.rows)
    for (sid, fetched), n in sorted(counts.items()):
        print(f"  {sid:22} {fetched:5} {n}")
    print(
        f"fetch: {summary.downloaded} downloaded, {summary.skipped} already present, "
        f"{summary.catalogued} catalogue-only, {len(summary.dead)} dead links, "
        f"{len(summary.errors)} errors, {client.requests} requests"
    )
    return 0 if summary.ok else 1


def _zip_head(args) -> int:
    path = Path(args.zip)
    infos = zipstream.members(path)
    for i in infos:
        print(
            f"member {i.filename} method={zipstream.METHOD_NAMES.get(i.compress_type, i.compress_type)} "
            f"compressed={i.compress_size} uncompressed={i.file_size}"
        )
    name = args.member or infos[0].filename
    for line in zipstream.head_lines(path, name, args.lines, encoding=args.encoding):
        print(line)
    return 0


def _profile(args) -> int:
    from .config import data_dir
    from .profile import extract, mfo, plans

    root = find_repo_root()
    raw = data_dir(root)
    if args.what in ("extract", "mfo", "all"):
        scans = extract.run(root, raw, args.cache_dir)
        if args.what != "extract":
            mfo.run(root, raw, args.cache_dir, scans)
    if args.what in ("plans", "all"):
        plans.run(root, raw)
    if args.what == "tac":
        from .profile import tac

        tac.run(root)
    if args.what in ("inyear", "bud", "all"):
        from .profile import bud, inyear

        if args.what != "bud":
            inyear.run(root)
        if args.what != "inyear":
            bud.run(root)  # reads inyear's BEIS output, so it runs after it
    return 0


def _build(args) -> int:
    from . import build as buildmod
    from .db import DbSettings
    from .stages import all_stages

    if args.list_stages:
        for s in all_stages():
            print(f"{s.name:20} scope={s.scope:9} {s.description}")
        return 0
    root = find_repo_root()
    settings = DbSettings.from_env()
    if args.recreate and buildmod.is_main_database(settings) and not args.yes:
        print(
            f"--recreate would drop database {settings.database}; pass --yes or set UKFR_SQL_DATABASE",
            file=sys.stderr,
        )
        return 2
    try:
        buildmod.build(
            settings,
            root,
            scope=args.scope,
            stage_names=args.stage,
            recreate=args.recreate,
            skip_sql=args.skip_sql,
            audit_dir=args.audit_dir,
            wait_seconds=args.wait,
        )
    except (ValueError, RuntimeError) as exc:
        print(f"build failed: {exc}", file=sys.stderr)
        return 1
    return 0


def _scale(args) -> int:
    from . import scale as scalemod
    from .db import DbSettings

    root = find_repo_root()
    settings = DbSettings.from_env()
    if args.database:
        settings = settings.with_database(args.database)
    try:
        scalemod.build_scale(
            settings,
            root,
            factor=args.factor,
            target_rows=args.target_rows,
            out_dir=args.out_dir,
            allow_main_database=args.yes,
        )
    except (scalemod.ScaleError, ValueError, RuntimeError) as exc:
        print(f"scale build failed: {exc}", file=sys.stderr)
        return 1
    return 0


def _as_sidecar(args) -> int:
    import subprocess

    from . import as_sidecar as asc
    from .db import DbSettings

    root = find_repo_root()
    settings = DbSettings.from_env()
    try:
        if args.as_cmd == "create":
            asc.create_sidecar(
                settings,
                root,
                source=args.source,
                target=args.database,
                cutoff=args.cutoff,
                recreate=args.recreate,
                grant_read_to=args.grant_read_to,
            )
        elif args.as_cmd == "close-month":
            result = asc.close_month(settings, source=args.source, target=args.database, period_key=args.period)
            sys.stdout.flush()
            if args.as_database:
                script = root / "tools" / "as_partitions.ps1"
                cmd = [
                    "powershell.exe", "-NoProfile", "-File", str(script), "-Action", "AddMonth",
                    "-Server", args.as_server, "-Database", args.as_database, "-Period", str(result.period_key),
                    "-ExpectedRows", str(result.rows_moved),
                ]  # fmt: skip
                if subprocess.run(cmd, check=False).returncode != 0:
                    print("the rows are in the side-car but the Analysis Services step failed", file=sys.stderr)
                    return 1
        elif args.as_cmd == "tie":
            as_rows = asc.read_dax_csv(args.dax_csv)
            rows = asc.tie_rows(
                as_rows,
                asc.sql_by_year(settings, args.database),
                year_column=args.year_column,
                amount_column=args.amount_column,
                count_column=args.count_column,
            )
            asc.write_tie(rows, args.out)
            bad = [r for r in rows if r["ties"] != "yes"]
            print(f"as-sidecar tie: {len(rows) - len(bad)} of {len(rows)} fiscal years tie; wrote {args.out}")
            return 1 if bad or not rows else 0
    except (asc.AsSidecarError, ValueError, RuntimeError) as exc:
        print(f"as-sidecar {args.as_cmd} failed: {exc}", file=sys.stderr)
        return 1
    return 0


def _control(args) -> int:
    root = find_repo_root()
    if args.what == "inyear":
        from .controls import inyear_independent

        path = inyear_independent.run(root, args.out)
    elif args.what == "forecast":
        from .controls import forecast_independent

        path = forecast_independent.run(root, args.out)
    elif args.what == "tac":
        from .controls import tac_independent

        path = tac_independent.run(root, args.out)
    else:
        from .controls import bud_independent

        path = (bud_independent.run_bud if args.what == "bud" else bud_independent.run_pss)(root, args.out)
    print(f"wrote {path}")
    return 0


def _real_totals(args) -> int:
    from . import real_totals
    from .db import Db, DbSettings

    root = find_repo_root()
    path = root / real_totals.EXPECTED_CSV
    with Db(DbSettings.from_env()) as db:
        scope = real_totals.build_scope(db)
        measured = real_totals.measure(db, scope)
    for r in measured:
        print(f"{scope}: {r['fact']} {r['rows']} rows, sum {r['amount_sum']}")
    if args.write:
        real_totals.write_expected(path, scope, measured)
        print(f"wrote {path.relative_to(root).as_posix()} ({scope} rows)")
    return 0


def _negative_control(args) -> int:
    from . import negative_control

    return negative_control.run()


def _build_summary(args) -> int:
    from . import build_summary

    root = find_repo_root()
    try:
        written = build_summary.write_all(
            args.build_log,
            args.pytest_log,
            args.out_dir or root / "evidence" / "full",
            args.table_counts,
            require_clean=not args.allow_skips,
        )
    except build_summary.SummaryError as exc:
        print(f"build-summary: {exc}", file=sys.stderr)
        return 1
    for p in written:
        print(f"wrote {p}")
    return 0


def _inventory(args) -> int:
    from . import inventory

    root = find_repo_root()
    if args.write:
        path = inventory.write_doc(root)
        print(f"wrote the inventory block of {path.relative_to(root).as_posix()}")
    problems = inventory.problems(root)
    for p in problems:
        print("PROBLEM:", p, file=sys.stderr)
    print(inventory.render_text(root))
    return 1 if problems else 0


def _expected(args) -> int:
    from . import modeltests, real_totals
    from .db import Db, DbSettings

    root = find_repo_root()
    if (args.dax_dir is None) != (args.sql_dir is None):
        print(
            "expected: --dax-dir and --sql-dir (or --expected-dir) name one pair of folders; give both or neither",
            file=sys.stderr,
        )
        return 1
    skipped: list[tuple[str, str]] = []
    try:
        with Db(DbSettings.from_env()) as db:
            scope = real_totals.build_scope(db)
            done = modeltests.write_expected(
                root,
                db,
                scope,
                args.filter or "",
                args.out_dir,
                skip_unavailable=args.skip_unavailable,
                skipped=skipped,
                dax_dir=args.dax_dir,
                sql_dir=args.sql_dir,
            )
    except modeltests.ModelTestError as exc:
        print(f"expected: {exc}", file=sys.stderr)
        return 1
    for stem, n in done:
        print(f"{stem}: {n} rows")
    for stem, reason in sorted(skipped):
        print(f"{stem}: skipped ({reason})")
    print(f"expected: {len(done)} file(s) written, {len(skipped)} skipped, build scope {scope}")
    return 0 if done else 1


def _dax_compare(args) -> int:
    from . import modeltests

    root = find_repo_root()
    other_tests = args.dax_dir is not None and args.dax_dir.resolve() != (root / modeltests.DAX_DIR).resolve()
    if other_tests:
        # another folder of tests must name where its expected values, results and evidence are: the defaults are the
        # real model's, and the evidence file would be overwritten with the other tests' rows
        missing = [
            flag
            for flag, value in (
                ("--expected-dir", args.expected_dir),
                ("--results-dir", args.results_dir),
                ("--evidence", args.evidence),
            )
            if value is None
        ]
        if missing:
            print(
                f"dax-compare: --dax-dir names another folder of tests, so {', '.join(missing)} must be given too",
                file=sys.stderr,
            )
            return 1
    expected_dir = args.expected_dir or root / modeltests.EXPECTED_DIR
    try:
        problems = modeltests.check_pairs(root, args.dax_dir, expected_dir if other_tests else None)
        outcomes = modeltests.compare_all(root, expected_dir, args.results_dir, args.dax_dir)
    except modeltests.ModelTestError as exc:
        print(f"dax-compare: {exc}", file=sys.stderr)
        return 1
    evidence = args.evidence or root / modeltests.EVIDENCE_CSV
    scope = modeltests.read_scope(expected_dir)
    modeltests.write_evidence(evidence, outcomes, scope)
    for p in problems:
        print("PROBLEM:", p, file=sys.stderr)
    for o in outcomes:
        diff = f", max abs difference {o.max_abs_diff}" if o.max_abs_diff else ""
        print(f"{o.status.upper():16} {o.stem} ({o.expected_rows} expected rows, {o.result_rows} result rows{diff})")
        for d in o.details:
            print(f"                 {d}")
    failed = [o for o in outcomes if not o.ok]
    print(
        f"dax-compare: {len(outcomes) - len(failed)} of {len(outcomes)} pass, expected build scope {scope or 'unknown'}"
    )
    return 1 if failed or problems or not outcomes else 0


def _model_docs(args) -> int:
    from . import model_docs

    root = find_repo_root()
    try:
        path = model_docs.write(root, args.input_dir, args.output)
    except model_docs.ModelDocsError as exc:
        print(f"model-docs: {exc}", file=sys.stderr)
        return 1
    print(f"model-docs: wrote {path.relative_to(root).as_posix() if path.is_relative_to(root) else path.name}")
    return 0


def _rls_expected(args) -> int:
    from . import rlstests
    from .db import Db, DbSettings

    root = find_repo_root()
    try:
        with Db(DbSettings.from_env()) as db:
            done = rlstests.write_expected(root, db, args.filter or "")
    except rlstests.RlsTestError as exc:
        print(f"rls-expected: {exc}", file=sys.stderr)
        return 1
    for stem, n in done:
        print(f"{stem}: {n} rows")
    print(f"rls-expected: {len(done)} file(s) written")
    return 0 if done else 1


def _rls_compare(args) -> int:
    from . import rlstests

    root = find_repo_root()
    try:
        problems = rlstests.check_manifest(root)
        results = rlstests.compare_all(root)
    except rlstests.RlsTestError as exc:
        print(f"rls-compare: {exc}", file=sys.stderr)
        return 1
    rlstests.write_evidence(args.evidence or root / rlstests.EVIDENCE_CSV, results)
    for p in problems:
        print("PROBLEM:", p, file=sys.stderr)
    for r in results:
        print(f"{r.status.upper():16} {r.case.stem} [{r.case.mode}] as {r.case.role} / {r.case.user}")
        for d in r.details:
            print(f"                 {d}")
    failed = [r for r in results if not r.ok]
    print(f"rls-compare: {len(results) - len(failed)} of {len(results)} cases pass")
    return 1 if failed or problems or not results else 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(prog="ukfr")
    sub = ap.add_subparsers(dest="cmd", required=True)
    f = sub.add_parser("fetch", help="discover and download source files; write data/manifest/files.csv")
    f.add_argument("--source", action="append", metavar="ID", help="only this source (repeatable)")
    f.add_argument("--catalogue-only", action="store_true", help="discover and list files without downloading")
    f.add_argument("--verify", action="store_true", help="offline: recheck sha256 of every fetched file")
    f.add_argument("--accept-changes", action="store_true", help="take files whose content changed at source")
    f.set_defaults(func=_fetch)
    z = sub.add_parser("zip-head", help="print the first lines of a zip member without extracting it")
    z.add_argument("zip")
    z.add_argument("--member")
    z.add_argument("-n", "--lines", type=int, default=5)
    z.add_argument("--encoding", default="utf-8")
    z.set_defaults(func=_zip_head)
    p = sub.add_parser("profile", help="profile source files and write docs/profiling/data and data/audit CSVs")
    p.add_argument("what", choices=["extract", "mfo", "plans", "inyear", "bud", "tac", "all"])
    p.add_argument("--cache-dir", type=Path, help="keep full-stream scan results here and reuse them")
    p.set_defaults(func=_profile)
    b = sub.add_parser("build", help="create the database, load the sources, run the SQL, write the audit CSVs")
    b.add_argument("--scope", choices=["committed", "full"], default="committed", help="committed: files in git only")
    b.add_argument("--stage", action="append", metavar="NAME", help="run only this load stage (repeatable)")
    b.add_argument("--recreate", action="store_true", help="drop the database first")
    b.add_argument("--yes", action="store_true", help="allow --recreate on the default database name")
    b.add_argument("--skip-sql", action="store_true", help="run the pre SQL and the stages, not the post SQL or audit")
    b.add_argument("--audit-dir", type=Path, help="where the audit CSVs go (default evidence/build)")
    b.add_argument("--wait", type=float, default=0, metavar="SECONDS", help="retry the first login for this long")
    b.add_argument("--list-stages", action="store_true", help="print the load stages and exit")
    b.set_defaults(func=_build)
    sc = sub.add_parser("scale", help="the labelled scale replica of the outturn fact (outside the normal builds)")
    sc_sub = sc.add_subparsers(dest="scale_cmd", required=True)
    sb = sc_sub.add_parser("build", help="fill scale.fact_outturn with N exact copies of dw.fact_outturn")
    size = sb.add_mutually_exclusive_group(required=True)
    size.add_argument("--factor", type=int, help="number of copies N (replica 0 is the real one)")
    size.add_argument("--target-rows", type=int, help="the smallest factor that holds at least this many rows")
    sb.add_argument("--database", help="database to build in (default UKFR_SQL_DATABASE)")
    sb.add_argument("--out-dir", type=Path, help="where scale_build.csv goes (default evidence/scale)")
    sb.add_argument("--yes", action="store_true", help="allow the default database name")
    sb.set_defaults(func=_scale)
    asp = sub.add_parser("as-sidecar", help="the Analysis Services partition side-car (outside the normal builds)")
    as_sub = asp.add_subparsers(dest="as_cmd", required=True)
    for name, text in (
        ("create", "build the side-car database from the source database"),
        ("close-month", "copy one fiscal month into the side-car (and add its partition)"),
        ("tie", "compare Analysis Services outturn per financial year with SQL"),
    ):
        sp = as_sub.add_parser(name, help=text)
        sp.add_argument("--database", default="UKGroupFinance_t33", help="the side-car database")
        sp.set_defaults(func=_as_sidecar)
        if name != "tie":
            sp.add_argument("--source", default="UKGroupFinance", help="the database the rows are read from")
        if name == "create":
            sp.add_argument("--cutoff", type=int, required=True, help="last period key (yyyypp) loaded at the start")
            sp.add_argument("--recreate", action="store_true", help="drop the side-car database first")
            sp.add_argument("--grant-read-to", metavar="ACCOUNT", help="Windows account that gets db_datareader")
        if name == "close-month":
            sp.add_argument("--period", type=int, required=True, help="period key (yyyypp) of the month to close")
            sp.add_argument("--as-database", help="also add and process the partition in this AS database")
            sp.add_argument("--as-server", default="localhost", help="the Analysis Services server")
        if name == "tie":
            sp.add_argument("--dax-csv", type=Path, required=True, help="result of the DAX query (tools/as_query.ps1)")
            sp.add_argument("--out", type=Path, required=True, help="where the tie CSV goes")
            sp.add_argument("--year-column", default="Fiscal Period[Financial Year]")
            sp.add_argument("--amount-column", default="[Outturn]")
            sp.add_argument("--count-column", default="[Outturn Rows]")
    c = sub.add_parser("control", help="independent recomputation of source-file controls")
    c.add_argument("what", choices=["inyear", "bud", "pss", "forecast", "tac"])
    c.add_argument("--out", type=Path, help="output CSV (default data/audit/<what>_independent_control.csv)")
    c.set_defaults(func=_control)
    t = sub.add_parser("real-totals", help="print the row counts and sums of the real facts; --write pins them")
    t.add_argument("--write", action="store_true", help="write evidence/expected/real_fact_totals.csv for this scope")
    t.set_defaults(func=_real_totals)
    i = sub.add_parser("inventory", help="list every SQL assertion and Python control; fail on a test without a header")
    i.add_argument("--write", action="store_true", help="rewrite the generated block of docs/reconciliation.md")
    i.set_defaults(func=_inventory)
    s = sub.add_parser("build-summary", help="write the committed summary of a full build log and a test run")
    s.add_argument("--build-log", type=Path, required=True, help="the output of `ukfr build --scope full`")
    s.add_argument("--pytest-log", type=Path, required=True, help="the output of `pytest -q`")
    s.add_argument("--table-counts", type=Path, help="evidence/build/table_counts.csv written by that build")
    s.add_argument("--out-dir", type=Path, help="default evidence/full")
    s.add_argument("--allow-skips", action="store_true", help="do not require zero skips and zero failures")
    s.set_defaults(func=_build_summary)
    n = sub.add_parser(
        "negative-control",
        help="plant wrong numbers in the database UKFR_SQL_DATABASE names and require the control tests to fail",
    )
    n.set_defaults(func=_negative_control)
    e = sub.add_parser(
        "expected", help="run tests/expected/*.sql (and .py) against the database; write the expected CSVs"
    )
    e.add_argument("--filter", help="only the tests whose name contains this text")
    e.add_argument("--out-dir", type=Path, help="write the CSVs here instead of tests/expected")
    e.add_argument(
        "--skip-unavailable",
        action="store_true",
        help="leave out (and list in _skipped.csv) a test whose expected source reads a file that is not in git; "
        "used for the committed-scope set, which has to be reproducible on a runner with no data/raw",
    )
    e.add_argument("--dax-dir", type=Path, help="another folder of .dax tests (default tests/dax); the scale model's")
    e.add_argument(
        "--sql-dir",
        "--expected-dir",
        dest="sql_dir",
        type=Path,
        help="the folder of their expected .sql files, where the CSVs go too (default tests/expected); "
        "needs --dax-dir, and --dax-dir needs it",
    )
    e.set_defaults(func=_expected)
    d = sub.add_parser(
        "dax-compare", help="compare tests/results with tests/expected; write evidence/model/dax_tests.csv"
    )
    d.add_argument("--expected-dir", type=Path, help="default tests/expected")
    d.add_argument("--results-dir", type=Path, help="default tests/results")
    d.add_argument("--evidence", type=Path, help="default evidence/model/dax_tests.csv")
    d.add_argument(
        "--dax-dir",
        type=Path,
        help="another folder of .dax tests (default tests/dax); needs --expected-dir, --results-dir and --evidence",
    )
    d.set_defaults(func=_dax_compare)
    r = sub.add_parser("rls-expected", help="run tests/rls/expected/*.sql for every role case; write the expected CSVs")
    r.add_argument("--filter", help="only the cases whose name contains this text")
    r.set_defaults(func=_rls_expected)
    rc = sub.add_parser(
        "rls-compare", help="compare tests/rls/results with the expected values; write evidence/model/rls_tests.csv"
    )
    rc.add_argument("--evidence", type=Path, help="default evidence/model/rls_tests.csv")
    rc.set_defaults(func=_rls_compare)
    md = sub.add_parser(
        "model-docs",
        help="write docs/model-reference.md from the CSVs the INFO queries of tools/model_reference produced",
    )
    md.add_argument("--input-dir", type=Path, help="default evidence/model/reference")
    md.add_argument("--output", type=Path, help="default docs/model-reference.md")
    md.set_defaults(func=_model_docs)
    from . import ledger

    ledger.add_parser(sub)
    args = ap.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
