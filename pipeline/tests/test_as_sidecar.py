"""The Analysis Services side-car: the SQL views, the month-end loader, the tie, the model files, the evidence.

Analysis Services partitions, not Power BI incremental refresh. CI has no Analysis Services, so what the engine did
(deploy, partitions, DAX) is recorded evidence in `evidence/as/`, and the tests below read those files: they prove
the files agree with each other and with the model files, not that Analysis Services ran. What the tests do run is
the SQL side, against a scratch side-car database that they build from the database the pipeline tests already read
and drop at the end (the real one, `UKGroupFinance_t33`, is never touched).
"""

from __future__ import annotations

import csv
import re
from decimal import Decimal
from pathlib import Path

import pytest

from ukfr import as_sidecar as asc
from ukfr.db import Db, quote_name

FILES = (
    "985_v_as_fiscal_period",
    "986_v_as_release",
    "987_v_as_account",
    "988_v_as_department",
    "989_v_as_fact_outturn",
)
VIEWS = {
    "dw.v_as_fiscal_period": "dw.dim_period",
    "dw.v_as_release": "dw.dim_release",
    "dw.v_as_account": "dw.dim_account",
    "dw.v_as_department": "dw.dim_department",
    "dw.v_as_fact_outturn": "dw.fact_outturn",
}
EVIDENCE = Path("evidence") / "as"
MODEL = Path("model_as") / "definition"


# ----------------------------------------------------------------------------------------------- no database needed
def test_the_five_view_files_are_full_scope_and_each_makes_the_view_it_is_named_for(repo_root):
    files = asc.view_files(repo_root)
    assert [f.path.stem for f in files] == list(FILES)
    for f in files:
        text = f.path.read_text(encoding="utf-8")
        assert f.scope == "full" and f.phase == "post" and f.layer == "dw"
        assert f"CREATE VIEW dw.v_as_{f.name[5:]}" in text, f.rel
        body = text[text.index("CREATE VIEW") :]
        assert not re.search(r"\b(float|real)\b", body, re.IGNORECASE), f"{f.rel}: amounts are DECIMAL, never float"


def test_the_fact_view_is_the_fact_with_no_join_and_no_filter(repo_root):
    text = (repo_root / "sql" / "dw" / "989_v_as_fact_outturn.sql").read_text(encoding="utf-8")
    body = text[text.index("CREATE VIEW") :]
    assert not re.search(r"\b(JOIN|WHERE|GROUP BY|UNION|TOP)\b", body, re.IGNORECASE)
    assert "FROM dw.fact_outturn;" in body


def test_database_names_and_period_keys_are_checked_before_they_reach_a_statement():
    for bad in ("x; DROP DATABASE y", "a b", "", "x]y", "a" * 101):
        with pytest.raises(asc.AsSidecarError):
            asc.check_name(bad)
    assert asc.check_name("UKGroupFinance_t33") == "UKGroupFinance_t33"
    for bad in (201813, 199901, 0, 210001 + 100):
        with pytest.raises(asc.AsSidecarError):
            asc.check_period_key(bad)
    assert asc.check_period_key(202603) == 202603 and asc.check_period_key(201800) == 201800


def _tie(as_amount, as_rows, sql_amount, sql_rows):
    return asc.tie_rows(
        [{"Y": "2020-21", "A": as_amount, "N": as_rows}],
        [("2020-21", sql_amount, sql_rows)],
        year_column="Y",
        amount_column="A",
        count_column="N",
    )[0]


def test_the_tie_compares_exactly_and_a_difference_of_one_ten_thousandth_fails_it():
    assert _tie("1006364326.5456", "5", "1006364326.5456", 5)["ties"] == "yes"
    assert _tie("1006364326.5456", "5", "1006364326.5460", 5)["difference"] == "-0.0004"
    assert _tie("1006364326.5456", "5", "1006364326.5460", 5)["ties"] == "no"
    assert _tie("1", "5", "1.0000", 6)["rows_difference"] == "-1"
    assert _tie("1", "5", "1.0000", 6)["ties"] == "no"
    assert _tie("1e3", "5", "1000", 5)["ties"] == "yes"


def test_a_year_in_only_one_side_does_not_tie():
    rows = asc.tie_rows(
        [{"Y": "2020-21", "A": "1", "N": "1"}, {"Y": "2021-22", "A": "2", "N": "1"}],
        [("2020-21", "1", 1), ("2022-23", "3", 1)],
        year_column="Y",
        amount_column="A",
        count_column="N",
    )
    assert {r["financial_year"]: r["ties"] for r in rows} == {"2020-21": "yes", "2021-22": "no", "2022-23": "no"}


# ------------------------------------------------------------------------------- the SQL side, scratch database
@pytest.fixture(scope="module")
def scratch(db, db_settings, repo_root):
    """A side-car built from the database under test with the last fiscal month left out, dropped at the end."""
    source = db_settings.database
    target = f"{source}_as_pytest"
    keys = [
        int(r[0]) for r in db.query("SELECT DISTINCT TOP (2) period_key FROM dw.fact_outturn ORDER BY period_key DESC")
    ]
    assert len(keys) == 2, "the fact needs at least two fiscal months"
    last, cutoff = keys
    asc.create_sidecar(
        db_settings, repo_root, source=source, target=target, cutoff=cutoff, recreate=True, log=lambda *_: None
    )
    side = Db(db_settings.with_database(target))
    yield {"db": side, "source": source, "target": target, "cutoff": cutoff, "last": last, "settings": db_settings}
    side.close()
    with Db(db_settings.with_database("master")) as master:
        master.execute(f"ALTER DATABASE {quote_name(target)} SET SINGLE_USER WITH ROLLBACK IMMEDIATE")
        master.execute(f"DROP DATABASE {quote_name(target)}")


@pytest.mark.db
def test_every_view_returns_every_row_of_its_table_and_the_fact_view_keeps_the_amounts(scratch):
    side = scratch["db"]
    for view, table in VIEWS.items():
        assert side.scalar(f"SELECT COUNT_BIG(*) FROM {view}") == side.scalar(f"SELECT COUNT_BIG(*) FROM {table}"), view
    assert side.scalar("SELECT SUM(amount_delta) FROM dw.v_as_fact_outturn") == side.scalar(
        "SELECT SUM(amount_delta) FROM dw.fact_outturn"
    )


@pytest.mark.db
def test_the_fact_view_has_exactly_the_columns_the_model_reads_and_the_amount_is_decimal_19_4(scratch):
    cols = {
        r[0]: (r[1], r[2], r[3])
        for r in scratch["db"].query(
            "SELECT c.name, t.name, c.precision, c.scale FROM sys.columns AS c "
            "JOIN sys.types AS t ON t.user_type_id = c.user_type_id "
            "WHERE c.object_id = OBJECT_ID('dw.v_as_fact_outturn')"
        )
    }
    assert set(cols) == {
        "release_key",
        "current_department_key",
        "account_key",
        "period_key",
        "amount_delta",
        "revision_no",
    }
    assert cols["amount_delta"] == ("decimal", 19, 4)


@pytest.mark.db
def test_the_side_car_fact_up_to_the_cut_off_is_the_source_fact_up_to_the_cut_off_row_for_row(scratch):
    """the rows are the real ones: nothing extra, nothing missing, and no schema but dw and audit"""
    side, src, cutoff = scratch["db"], scratch["source"], scratch["cutoff"]
    with Db(scratch["settings"].with_database(src)) as source_db:
        n_src, sum_src = source_db.query(
            f"SELECT COUNT_BIG(*), SUM(amount_delta) FROM dw.fact_outturn WHERE period_key <= {cutoff}"
        )[0]
    n_side, sum_side = side.query("SELECT COUNT_BIG(*), SUM(amount_delta) FROM dw.fact_outturn")[0]
    assert (n_side, sum_side) == (n_src, sum_src)
    extra = side.scalar(
        "SELECT COUNT_BIG(*) FROM (SELECT * FROM dw.fact_outturn "
        f"EXCEPT SELECT * FROM {quote_name(src)}.dw.fact_outturn) AS x"
    )
    missing = side.scalar(
        f"SELECT COUNT_BIG(*) FROM (SELECT * FROM {quote_name(src)}.dw.fact_outturn WHERE period_key <= {cutoff} "
        "EXCEPT SELECT * FROM dw.fact_outturn) AS x"
    )
    assert (extra, missing) == (0, 0)
    schemas = {
        r[0] for r in side.query("SELECT DISTINCT SCHEMA_NAME(schema_id) FROM sys.objects WHERE is_ms_shipped = 0")
    }
    assert schemas == {"dw", "audit"}, "no authored, synthetic or scale object in the side-car"


@pytest.mark.db
def test_the_ledger_has_one_initial_row_per_loaded_month_and_adds_up_to_the_fact(scratch):
    side = scratch["db"]
    ledger = side.query(
        "SELECT kind, COUNT(*), SUM(rows_loaded), SUM(amount_loaded) FROM audit.as_month_load GROUP BY kind"
    )
    assert [r[0] for r in ledger] == ["initial"]
    months = side.scalar("SELECT COUNT(DISTINCT period_key) FROM dw.fact_outturn")
    n, amount = side.query("SELECT COUNT_BIG(*), SUM(amount_delta) FROM dw.fact_outturn")[0]
    assert (ledger[0][1], ledger[0][2], ledger[0][3]) == (months, n, amount)


@pytest.mark.db
def test_closing_a_month_moves_exactly_the_rows_of_that_month_once(scratch):
    """rows moved = rows of that month in the source; a second close of the same month is refused and changes nothing"""
    side, src, last, settings = scratch["db"], scratch["source"], scratch["last"], scratch["settings"]
    with Db(settings.with_database(src)) as source_db:
        src_rows, src_amount = source_db.query(
            f"SELECT COUNT_BIG(*), SUM(amount_delta) FROM dw.fact_outturn WHERE period_key = {last}"
        )[0]
        src_total_rows, src_total = source_db.query("SELECT COUNT_BIG(*), SUM(amount_delta) FROM dw.fact_outturn")[0]
    before = side.scalar("SELECT COUNT_BIG(*) FROM dw.fact_outturn")
    assert side.scalar(f"SELECT COUNT_BIG(*) FROM dw.fact_outturn WHERE period_key = {last}") == 0

    result = asc.close_month(settings, source=src, target=scratch["target"], period_key=last, log=lambda *_: None)
    assert result.rows_moved == result.source_rows == src_rows > 0
    assert Decimal(result.amount_moved) == Decimal(result.source_amount) == src_amount
    assert side.scalar("SELECT COUNT_BIG(*) FROM dw.fact_outturn") == before + src_rows
    assert side.query(
        f"SELECT kind, rows_loaded, amount_loaded FROM audit.as_month_load WHERE period_key = {last}"
    ) == [("close", src_rows, src_amount)]
    # the last month was the only one missing, so the side-car is now the whole source fact
    assert side.query("SELECT COUNT_BIG(*), SUM(amount_delta) FROM dw.fact_outturn")[0] == (src_total_rows, src_total)

    with pytest.raises(asc.AsSidecarError, match="already loaded"):
        asc.close_month(settings, source=src, target=scratch["target"], period_key=last, log=lambda *_: None)
    assert side.scalar("SELECT COUNT_BIG(*) FROM dw.fact_outturn") == before + src_rows
    assert side.scalar("SELECT COUNT(*) FROM audit.as_month_load WHERE kind = 'close'") == 1


@pytest.mark.db
def test_a_month_in_the_initial_load_and_a_month_the_source_does_not_have_are_refused(scratch):
    settings, src, target = scratch["settings"], scratch["source"], scratch["target"]
    with pytest.raises(asc.AsSidecarError, match="already loaded"):
        asc.close_month(settings, source=src, target=target, period_key=scratch["cutoff"], log=lambda *_: None)
    with pytest.raises(asc.AsSidecarError, match="no dw.fact_outturn rows"):
        asc.close_month(settings, source=src, target=target, period_key=209912, log=lambda *_: None)


@pytest.mark.db
def test_the_side_car_will_not_overwrite_a_database_without_recreate(scratch, repo_root):
    with pytest.raises(asc.AsSidecarError, match="exists"):
        asc.create_sidecar(
            scratch["settings"], repo_root, source=scratch["source"], target=scratch["target"], cutoff=scratch["cutoff"]
        )


@pytest.mark.db
def test_the_tie_reads_sql_by_year_without_the_views(scratch):
    rows = asc.sql_by_year(scratch["settings"], scratch["target"])
    side = scratch["db"]
    assert sum(n for _, _, n in rows) == side.scalar("SELECT COUNT_BIG(*) FROM dw.fact_outturn")
    assert sum(Decimal(a) for _, a, _ in rows) == side.scalar("SELECT SUM(amount_delta) FROM dw.fact_outturn")


# --------------------------------------------------------------------------- the model files and the evidence
def _csv(repo_root, name):
    with (repo_root / EVIDENCE / name).open(encoding="utf-8", newline="") as fh:
        return list(csv.DictReader(fh))


def _fact_table(repo_root):
    return (repo_root / MODEL / "tables" / "Fact Outturn.tmdl").read_text(encoding="utf-8").replace("\r\n", "\n")


def test_the_model_is_a_compatibility_1600_analysis_services_model_with_one_provider_data_source(repo_root):
    db = (repo_root / MODEL / "database.tmdl").read_text(encoding="utf-8")
    assert "compatibilityLevel: 1600" in db and "compatibilityMode: analysisServices" in db
    sources = (repo_root / MODEL / "dataSources.tmdl").read_text(encoding="utf-8")
    assert sources.count("dataSource ") == 1 and "= provider" in sources and "impersonateServiceAccount" in sources
    model = "\n".join(p.read_text(encoding="utf-8") for p in (repo_root / MODEL).rglob("*.tmdl"))
    assert not re.search(r"refreshPolicy|rangeStart|rangeEnd|incrementalGranularity", model, re.IGNORECASE)


def test_the_fact_has_one_import_partition_per_fiscal_month_and_each_predicate_names_its_own_month(repo_root):
    text = _fact_table(repo_root)
    parts = re.findall(
        r"\tpartition (P(\d{6})) = query\n\t\tmode: import\n\t\tsource\n"
        r"\t\t\tquery = (.+)\n\t\t\tdataSource: SideCarSql\n",
        text,
    )
    assert len(parts) == text.count("\tpartition ") == 99
    keys = [int(k) for _, k, _ in parts]
    assert keys == sorted(set(keys)), "unique and in time order"
    for name, key, query in parts:
        assert query.endswith(f"FROM dw.v_as_fact_outturn WHERE period_key = {key}"), name
        assert 0 <= int(key) % 100 <= 12
    for other in ("Fiscal Period", "Release", "Account", "Department"):
        assert (repo_root / MODEL / "tables" / f"{other}.tmdl").read_text(encoding="utf-8").count("partition ") == 1


def test_the_partitions_of_the_model_are_the_partitions_the_engine_listed_before_the_close(repo_root):
    text = _fact_table(repo_root)
    in_model = re.findall(r"\tpartition (P\d{6}) = query", text)
    for env in ("dev", "test", "prod"):
        listed = [r["partition"] for r in _csv(repo_root, f"partitions_{env}_before.csv")]
        assert listed == in_model, env
        assert {r["state"] for r in _csv(repo_root, f"partitions_{env}_before.csv")} == {"Ready"}


def test_the_closed_month_added_one_partition_with_exactly_its_rows(repo_root):
    before = {r["partition"]: int(r["rows"]) for r in _csv(repo_root, "partitions_prod_before.csv")}
    after = {r["partition"]: int(r["rows"]) for r in _csv(repo_root, "partitions_prod_after.csv")}
    new = set(after) - set(before)
    assert len(new) == 1 and set(before) <= set(after)
    (month,) = new
    assert all(after[p] == before[p] for p in before), "no earlier partition changed"
    assert sum(after.values()) - sum(before.values()) == after[month] > 0
    close = (repo_root / EVIDENCE / "close_month_202603.txt").read_text(encoding="utf-8")
    assert (
        month == "P202603"
        and f"{after[month]} rows moved of {after[month]}" in close
        and f"{after[month]} rows" in close
    )
    assert (repo_root / EVIDENCE / "close_month_202603_rerun.txt").read_text(encoding="utf-8").count(
        "already loaded"
    ) == 1


def test_the_tie_files_say_what_the_close_says(repo_root):
    after_rows = {r["partition"]: int(r["rows"]) for r in _csv(repo_root, "partitions_prod_after.csv")}
    for name in ("tie_sidecar_before.csv", "tie_sidecar_after.csv", "tie_source_after.csv"):
        rows = _csv(repo_root, name)
        assert rows and all(
            r["ties"] == "yes" and Decimal(r["difference"]) == 0 and int(r["rows_difference"]) == 0 for r in rows
        )
    # before the close the engine matched the side-car but was behind the source by the closed month's rows
    behind = [r for r in _csv(repo_root, "tie_source_before.csv") if r["ties"] != "yes"]
    assert [r["financial_year"] for r in behind] == ["2026-27"]
    assert -int(behind[0]["rows_difference"]) == after_rows["P202603"]
    after = {r["financial_year"]: r for r in _csv(repo_root, "tie_source_after.csv")}
    assert int(after["2026-27"]["as_rows"]) - int(behind[0]["as_rows"]) == after_rows["P202603"]
    # the engine's own total by year is the sum of the partition rows
    assert sum(int(r["as_rows"]) for r in after.values()) == sum(after_rows.values())


def test_the_three_deployments_succeeded_with_the_stated_options(repo_root):
    for env in ("dev", "test", "prod"):
        text = (repo_root / EVIDENCE / f"deploy_{env}.txt").read_text(encoding="utf-8")
        assert f"-D localhost UKGroupFinance_{env} -O -C -P -E -W" in text and "# exit code 0" in text
        assert "Deployment succeeded." in text and "# process: Processed" in text and "99 partitions" in text


def test_the_flag_that_replaces_partitions_is_recorded_as_tested(repo_root):
    text = (repo_root / EVIDENCE / "deploy_partition_flag_test.txt").read_text(encoding="utf-8")
    assert (
        "UKGroupFinance_test: 100 partitions, 658554 rows" in text
        and "UKGroupFinance_test: 99 partitions, 652668 rows" in text
    )


def test_nothing_i_wrote_for_the_side_car_has_a_personal_path_a_machine_name_or_an_account_name(repo_root):
    paths = [
        *(repo_root / EVIDENCE).glob("*"),
        *(repo_root / "model_as").rglob("*"),
        repo_root / "docs" / "analysis-services.md",
        repo_root / "te" / "scripts" / "as_monthly_partitions.csx",
        repo_root / "pipeline" / "src" / "ukfr" / "as_sidecar.py",
        repo_root / "tools" / "as_partitions.ps1",
        repo_root / "tools" / "as_query.ps1",
        repo_root / "tools" / "deploy_as.ps1",
        *(repo_root / "sql" / "dw").glob("98[5-9]_*.sql"),
    ]
    assert len(paths) > 30
    pattern = re.compile(r"[A-Za-z]:\\Users\\|/Users/|DESKTOP-[A-Z0-9]{5,}|\bshivansh", re.IGNORECASE)
    for path in paths:
        if path.is_file():
            hit = pattern.search(path.read_text(encoding="utf-8", errors="replace"))
            assert hit is None, f"{path.relative_to(repo_root)}: {hit.group(0)}"


def test_incremental_refresh_is_only_ever_named_to_say_this_is_not_it(repo_root):
    paths = [
        repo_root / "docs" / "analysis-services.md",
        repo_root / "te" / "scripts" / "as_monthly_partitions.csx",
        repo_root / "pipeline" / "src" / "ukfr" / "as_sidecar.py",
        repo_root / "tools" / "as_partitions.ps1",
        repo_root / "tools" / "deploy_as.ps1",
        *(repo_root / "model_as").rglob("*.tmdl"),
    ]
    for path in paths:
        text = path.read_text(encoding="utf-8").replace("\r\n", "\n")
        for m in re.finditer(r"incremental\s+refresh", text, re.IGNORECASE):
            window = text[max(0, m.start() - 160) : m.end() + 40].lower()
            assert re.search(r"\bnot\b|\bno\b|never", window), f"{path.name}: 'incremental refresh' without a negation"
