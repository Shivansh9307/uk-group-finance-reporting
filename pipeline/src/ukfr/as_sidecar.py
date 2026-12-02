"""`ukfr as-sidecar`: the SQL side of the Analysis Services partition side-car.

The side-car is a small separate database (default `UKGroupFinance_as`) that holds a slice of the real warehouse:
the four dimension tables the side-car model keeps and `dw.fact_outturn` up to a cut-off fiscal month. An Analysis
Services Tabular model reads it through the views `dw.v_as_*` (`sql/dw/985` to `989`), one Import partition per fiscal
month. `close_month` copies the real rows of one further fiscal month from the source database into the side-car, the
way a month-end close would, and records it. See docs/analysis-services.md.

This is partitioning in Analysis Services. It is not Power BI incremental refresh and nothing here uses one.

Everything is set-based T-SQL run through the same connection wrapper as the build; no row passes through Python.
Database names are checked against a strict pattern before they are put into a statement, because a database name
cannot be a parameter.
"""

from __future__ import annotations

import re
from dataclasses import dataclass
from pathlib import Path

from . import sqlrunner
from .db import Db, DbSettings, database_exists, quote_name

DIMENSIONS = ("dw.dim_period", "dw.dim_release", "dw.dim_account", "dw.dim_department")
FACT = "dw.fact_outturn"
VIEW_FILES = range(985, 990)  # sql/dw/985 .. 989
LEDGER = "audit.as_month_load"
DEFAULT_DATABASE = "UKGroupFinance_as"
DEFAULT_SOURCE = "UKGroupFinance"

_NAME = re.compile(r"^[A-Za-z0-9_]{1,100}$")
_ACCOUNT = re.compile(r"^[A-Za-z0-9_ ]+\\[A-Za-z0-9_$ ]+$")


class AsSidecarError(RuntimeError):
    """The side-car cannot be built, or a month cannot be closed."""


@dataclass(frozen=True)
class MonthClose:
    period_key: int
    source_rows: int
    rows_moved: int
    source_amount: str
    amount_moved: str


def check_name(name: str) -> str:
    if not _NAME.match(name):
        raise AsSidecarError(f"{name!r} is not a plain database name (letters, digits and underscores)")
    return name


def check_period_key(period_key: int) -> int:
    """period_key is yyyypp: the year the financial year starts in, then the period 00 to 12."""
    year, period = divmod(int(period_key), 100)
    if not (2000 <= year <= 2100 and 0 <= period <= 12):
        raise AsSidecarError(f"{period_key} is not a period key (yyyypp, pp = 00 to 12)")
    return int(period_key)


def view_files(repo_root: Path) -> list[sqlrunner.SqlFile]:
    """The five v_as_* files, in run order."""
    files = [f for f in sqlrunner.discover(repo_root / "sql") if f.layer == "dw" and f.number in VIEW_FILES]
    if len(files) != len(VIEW_FILES):
        raise AsSidecarError(f"expected {len(VIEW_FILES)} side-car view files in sql/dw, found {len(files)}")
    return files


def _create_database(settings: DbSettings, name: str, recreate: bool, log) -> None:
    with Db(settings.with_database("master")) as master:
        exists = database_exists(master, name)
        if exists and not recreate:
            raise AsSidecarError(f"{name} exists: pass --recreate to drop and rebuild it")
        if exists:
            master.execute(
                f"ALTER DATABASE {quote_name(name)} SET SINGLE_USER WITH ROLLBACK IMMEDIATE; "
                f"DROP DATABASE {quote_name(name)}"
            )
            log(f"  dropped {name}")
        master.execute(f"CREATE DATABASE {quote_name(name)}")
        master.execute(f"ALTER DATABASE {quote_name(name)} SET RECOVERY SIMPLE")
        log(f"  created {name}")


def create_sidecar(
    settings: DbSettings,
    repo_root: Path,
    *,
    source: str = DEFAULT_SOURCE,
    target: str = DEFAULT_DATABASE,
    cutoff: int,
    recreate: bool = False,
    grant_read_to: str | None = None,
    log=print,
) -> dict[str, int]:
    """Build the side-car database: the dimensions whole, the fact up to and including the period key `cutoff`, the
    five views and the ledger of loaded months. The source database is only read. Returns row counts."""
    check_name(source)
    check_name(target)
    check_period_key(cutoff)
    if source.lower() == target.lower():
        raise AsSidecarError("the side-car and the source are the same database")
    if grant_read_to is not None and not _ACCOUNT.match(grant_read_to):
        raise AsSidecarError(f"{grant_read_to!r} is not a Windows account name of the form DOMAIN\\name")
    files = view_files(repo_root)
    with Db(settings.with_database("master")) as master:
        if not database_exists(master, source):
            raise AsSidecarError(f"source database {source} does not exist")
    _create_database(settings, target, recreate, log)
    counts: dict[str, int] = {}
    src = quote_name(source)
    with Db(settings.with_database(target)) as db:
        db.execute("CREATE SCHEMA dw")
        db.execute("CREATE SCHEMA audit")
        for table in DIMENSIONS:
            db.execute(f"SELECT * INTO {table} FROM {src}.{table}")
            counts[table] = int(db.scalar(f"SELECT COUNT_BIG(*) FROM {table}"))
        db.execute(f"SELECT TOP (0) * INTO {FACT} FROM {src}.{FACT}")
        db.execute(f"CREATE CLUSTERED COLUMNSTORE INDEX cci_as_fact_outturn ON {FACT}")
        db.execute(f"INSERT INTO {FACT} WITH (TABLOCK) SELECT * FROM {src}.{FACT} WHERE period_key <= {cutoff}")
        counts[FACT] = int(db.scalar(f"SELECT COUNT_BIG(*) FROM {FACT}"))
        db.execute(
            f"CREATE TABLE {LEDGER} ("
            "period_key int NOT NULL CONSTRAINT pk_as_month_load PRIMARY KEY, "
            "kind varchar(10) NOT NULL, "
            "rows_loaded bigint NOT NULL, "
            "amount_loaded decimal(19,4) NOT NULL, "
            "loaded_utc datetime2(0) NOT NULL CONSTRAINT df_as_month_load DEFAULT SYSUTCDATETIME(), "
            "CONSTRAINT ck_as_month_load_kind CHECK (kind IN ('initial', 'close')))"
        )
        db.execute(
            f"INSERT INTO {LEDGER} (period_key, kind, rows_loaded, amount_loaded) "
            f"SELECT period_key, 'initial', COUNT_BIG(*), SUM(amount_delta) FROM {FACT} GROUP BY period_key"
        )
        counts[LEDGER] = int(db.scalar(f"SELECT COUNT_BIG(*) FROM {LEDGER}"))
        sqlrunner.run_files(db, files, log)
    if grant_read_to:
        login = quote_name(grant_read_to)
        with Db(settings.with_database("master")) as master:
            master.execute(f"IF SUSER_ID(N'{grant_read_to}') IS NULL CREATE LOGIN {login} FROM WINDOWS")
        with Db(settings.with_database(target)) as db:
            db.execute(f"CREATE USER {login} FOR LOGIN {login}")
            db.execute(f"ALTER ROLE db_datareader ADD MEMBER {login}")
        log(f"  granted read on {target} to {grant_read_to}")
    for name, n in counts.items():
        log(f"  {name}: {n} rows")
    return counts


def _stats(db: Db, table: str, period_key: int) -> tuple[int, str]:
    total = "CAST(ISNULL(SUM(amount_delta), 0) AS varchar(40))"
    row = db.query(f"SELECT COUNT_BIG(*), {total} FROM {table} WHERE period_key = {period_key}")[0]
    return int(row[0]), str(row[1])


def close_month(
    settings: DbSettings,
    *,
    source: str = DEFAULT_SOURCE,
    target: str = DEFAULT_DATABASE,
    period_key: int,
    log=print,
) -> MonthClose:
    """Copy the real rows of one fiscal month from `source` into the side-car fact and record the month.

    Refuses a month that is already in the ledger or already has rows in the side-car fact, and a month with no rows in
    the source. The copy and the ledger row are one transaction, and the rows moved must equal the rows of that month in
    the source (and their amounts must sum to the same figure) or the transaction is rolled back."""
    check_name(source)
    check_name(target)
    check_period_key(period_key)
    src = quote_name(source)
    with Db(settings.with_database(target)) as db:
        if db.scalar(f"SELECT OBJECT_ID(N'{LEDGER}')") is None:
            raise AsSidecarError(f"{target} is not a side-car (no {LEDGER}): run `ukfr as-sidecar create` first")
        in_ledger = int(db.scalar(f"SELECT COUNT(*) FROM {LEDGER} WHERE period_key = {period_key}"))
        in_fact, _ = _stats(db, FACT, period_key)
        if in_ledger or in_fact:
            raise AsSidecarError(
                f"period {period_key} is already loaded into {target} ({in_fact} fact rows, {in_ledger} ledger rows): "
                "a month is closed once"
            )
        src_rows, src_amount = _stats(db, f"{src}.{FACT}", period_key)
        if src_rows == 0:
            raise AsSidecarError(f"{source} has no {FACT} rows for period {period_key}")
        batch = (
            "SET XACT_ABORT ON; BEGIN TRANSACTION; "
            f"INSERT INTO {FACT} WITH (TABLOCK) SELECT * FROM {src}.{FACT} WHERE period_key = {period_key}; "
            "DECLARE @moved bigint = @@ROWCOUNT; "
            f"IF @moved <> {src_rows} THROW 50001, 'rows moved differ from the rows of the month in the source', 1; "
            f"IF (SELECT COUNT_BIG(*) FROM {FACT} WHERE period_key = {period_key}) <> {src_rows} "
            "THROW 50002, 'the side-car holds a different row count for the month after the copy', 1; "
            f"IF (SELECT ISNULL(SUM(amount_delta), 0) FROM {FACT} WHERE period_key = {period_key}) <> {src_amount} "
            "THROW 50003, 'the amounts moved differ from the amounts of the month in the source', 1; "
            f"INSERT INTO {LEDGER} (period_key, kind, rows_loaded, amount_loaded) "
            f"VALUES ({period_key}, 'close', @moved, {src_amount}); "
            "COMMIT TRANSACTION;"
        )
        db.execute(batch)
        moved, amount = _stats(db, FACT, period_key)
    result = MonthClose(period_key, src_rows, moved, src_amount, amount)
    log(f"  closed period {period_key}: {moved} rows moved of {src_rows} in {source}, amount {amount}")
    return result


def add_month_command(as_server: str, as_database: str, period_key: int, rows: int) -> list[str]:
    """The command (run from the repository root) that adds and processes one month's partition and checks its rows."""
    check_name(as_database)
    check_period_key(period_key)
    return [
        "powershell.exe", "-NoProfile", "-File", r"tools\as_partitions.ps1", "-Action", "AddMonth",
        "-Server", as_server, "-Database", as_database, "-Period", str(period_key), "-ExpectedRows", str(rows),
    ]  # fmt: skip


def recovery_text(command: list[str], period_key: int) -> str:
    """What to tell the person when the rows are committed to the side-car but the Analysis Services step failed."""
    return (
        f"the rows of period {period_key} are in the side-car and the ledger, but the Analysis Services step failed, "
        "so the month is not in the model (the step removes a partition it could not process or verify). "
        "`close-month` will not run again for this month. From the repository root, run the step alone: "
        + " ".join(command)
    )


# -- the tie of the Analysis Services figures to SQL ---------------------------------------------------------------
TIE_COLUMNS = (
    "financial_year", "as_outturn", "as_rows", "sql_outturn", "sql_rows", "difference", "rows_difference", "ties",
)  # fmt: skip


def read_dax_csv(path: Path) -> list[dict[str, str]]:
    """The result CSV of a DAX query written by dscmd: one dict per row, keyed by the column header."""
    import csv

    with path.open(encoding="utf-8-sig", newline="") as fh:
        return [dict(r) for r in csv.DictReader(fh)]


def tie_rows(
    as_rows: list[dict[str, str]],
    sql_rows: list[tuple[str, str, int]],
    *,
    year_column: str,
    amount_column: str,
    count_column: str,
) -> list[dict[str, str]]:
    """Compare the figures Analysis Services gave per financial year with SQL, exactly (Decimal, no rounding).

    `sql_rows` is (financial_year, amount as text, row count). A year in only one side is a row with the other
    side empty and `ties` false."""
    from decimal import Decimal

    ours = {r[year_column]: (Decimal(r[amount_column]), int(r[count_column])) for r in as_rows}
    theirs = {y: (Decimal(a), int(n)) for y, a, n in sql_rows}
    out = []
    for year in sorted(set(ours) | set(theirs)):
        a = ours.get(year)
        s = theirs.get(year)
        diff = (a[0] - s[0]) if a and s else None
        rdiff = (a[1] - s[1]) if a and s else None
        out.append(
            {
                "financial_year": year,
                "as_outturn": f"{a[0]:f}" if a else "",
                "as_rows": str(a[1]) if a else "",
                "sql_outturn": f"{s[0]:f}" if s else "",
                "sql_rows": str(s[1]) if s else "",
                "difference": f"{diff:f}" if diff is not None else "",
                "rows_difference": str(rdiff) if rdiff is not None else "",
                "ties": "yes" if (diff == 0 and rdiff == 0) else "no",
            }
        )
    return out


def sql_by_year(settings: DbSettings, database: str) -> list[tuple[str, str, int]]:
    """Independent of the model and of the views: the side-car fact joined to the period table, grouped by year."""
    check_name(database)
    with Db(settings.with_database(database)) as db:
        rows = db.query(
            "SELECT p.financial_year, CAST(SUM(f.amount_delta) AS varchar(40)), COUNT_BIG(*) "
            f"FROM {FACT} AS f JOIN dw.dim_period AS p ON p.period_key = f.period_key "
            "GROUP BY p.financial_year ORDER BY p.financial_year"
        )
    return [(str(y), str(a), int(n)) for y, a, n in rows]


def write_tie(rows: list[dict[str, str]], path: Path) -> None:
    import csv

    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=TIE_COLUMNS, lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
