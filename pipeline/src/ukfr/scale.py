"""`ukfr scale build`: the labelled scale replica of the outturn fact.

`scale.fact_outturn` holds N exact copies of `dw.fact_outturn` (see docs/scale.md). It is built outside the normal
builds: the SQL files that make it are in `sql/scale/` with `-- scope: scale`, which `ukfr build` never runs. This
module checks that the warehouse is built, sets the factor for the SQL to read, runs those files (the load is
set-based T-SQL, nothing passes through Python), and writes `audit.scale_build` to `evidence/scale/scale_build.csv`.
"""

from __future__ import annotations

import csv
import math
import time
from pathlib import Path

from . import sqlrunner
from .build import create_schemas, is_main_database, plain_text
from .db import Db, DbSettings, database_exists

SQL_DIR = "sql"
DEFAULT_OUT_DIR = Path("evidence") / "scale"
EVIDENCE_NAME = "scale_build.csv"
FACTOR_SESSION_KEY = "ukfr_scale_factor"
MAX_FACTOR = 32767  # replica_id is a smallint
DEFAULT_TARGET_ROWS = 100_000_000


class ScaleError(RuntimeError):
    """The replica cannot be built (no warehouse, a refused database, a bad factor)."""


def factor_for(target_rows: int, real_rows: int) -> int:
    """The smallest factor whose replica holds at least `target_rows` rows."""
    if real_rows < 1:
        raise ScaleError("dw.fact_outturn is empty")
    return max(1, math.ceil(target_rows / real_rows))


def export_scale_build(db: Db, out_dir: Path) -> Path:
    """Write audit.scale_build to `<out_dir>/scale_build.csv` (UTF-8, LF line ends, exact amounts as text)."""
    names, rows = db.columns("SELECT * FROM audit.scale_build ORDER BY factor")
    out_dir.mkdir(parents=True, exist_ok=True)
    path = out_dir / EVIDENCE_NAME
    with open(path, "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(names)
        w.writerows([[plain_text(v) for v in row] for row in rows])
    return path


def build_scale(
    settings: DbSettings,
    repo_root: Path,
    *,
    factor: int | None = None,
    target_rows: int | None = None,
    out_dir: Path | None = None,
    allow_main_database: bool = False,
    log=print,
) -> dict[str, object]:
    """Build scale.fact_outturn in the database `settings` names. Give `factor`, or `target_rows` to take the
    smallest factor that reaches it. Returns the audit row as a dict."""
    if (factor is None) == (target_rows is None):
        raise ScaleError("give exactly one of a factor or a target row count")
    if is_main_database(settings) and not allow_main_database:
        raise ScaleError(f"{settings.database} is the main database: name another with --database or pass --yes")
    with Db(settings.with_database("master")) as master:
        if not database_exists(master, settings.database):
            raise ScaleError(f"database {settings.database} does not exist: run `ukfr build` first")
    files = sqlrunner.select(sqlrunner.discover(repo_root / SQL_DIR), "post", "scale")
    if not files:
        raise ScaleError("no SQL file with `-- scope: scale` under sql/")
    with Db(settings) as db:
        if db.scalar("SELECT OBJECT_ID(N'dw.fact_outturn')") is None:
            raise ScaleError(f"{settings.database} has no dw.fact_outturn: run `ukfr build` first")
        real_rows = int(db.scalar("SELECT COUNT_BIG(*) FROM dw.fact_outturn"))
        if factor is None:
            factor = factor_for(int(target_rows or 0), real_rows)
        if not 1 <= factor <= MAX_FACTOR:
            raise ScaleError(f"the factor must be between 1 and {MAX_FACTOR}, got {factor}")
        log(f"scale build target={settings.describe()} factor={factor} real_rows={real_rows} rows={factor * real_rows}")
        create_schemas(db)
        db.execute(f"EXEC sys.sp_set_session_context @key = N'{FACTOR_SESSION_KEY}', @value = {int(factor)}")
        t0 = time.perf_counter()
        sqlrunner.run_files(db, files, log)
        wall = time.perf_counter() - t0
        row_names, rows = db.columns("SELECT * FROM audit.scale_build")
        if len(rows) != 1:
            raise ScaleError(f"audit.scale_build holds {len(rows)} rows, expected one")
        audit = dict(zip(row_names, rows[0], strict=True))
        path = export_scale_build(db, out_dir if out_dir is not None else repo_root / DEFAULT_OUT_DIR)
    log(
        f"scale build: factor {audit['factor']}, {audit['row_count']} rows ({audit['real_rows']} real), "
        f"load {audit['load_seconds']} s, whole command {wall:.1f} s, table {audit['table_size_mb']} MB, "
        f"data {audit['data_size_mb']} MB"
    )
    log(f"  wrote {path.name}")
    audit["wall_seconds"] = round(wall, 1)
    return audit
