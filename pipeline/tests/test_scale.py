"""The scale replica in the database: needs `ukfr scale build` to have run (marker `scale`; UKFR_REQUIRE_SCALE=1 makes
a missing replica a failure). The SQL tests 961 to 965 prove the copy; these check what only Python can see: the index,
the row groups, the audit file and that a normal build's outputs do not change when the replica is there."""

from __future__ import annotations

import csv
from decimal import Decimal

import pytest

from ukfr import sqlrunner
from ukfr.build import DEFAULT_AUDIT_DIR, export_audit
from ukfr.scale import EVIDENCE_NAME, export_scale_build

pytestmark = [pytest.mark.db, pytest.mark.scale]


def test_the_row_count_by_a_second_route_is_n_times_the_real_rows(scale_db):
    """the partition statistics, not COUNT, say how many rows each table holds"""
    stats = dict(
        scale_db.query(
            "SELECT OBJECT_SCHEMA_NAME(object_id) + '.' + OBJECT_NAME(object_id), SUM(row_count) "
            "FROM sys.dm_db_partition_stats "
            "WHERE object_id IN (OBJECT_ID('scale.fact_outturn'), OBJECT_ID('dw.fact_outturn')) "
            "AND index_id IN (0, 1, 5) GROUP BY object_id"
        )
    )
    tomb = scale_db.scalar(
        "SELECT ISNULL(SUM(CAST(total_rows AS bigint)), 0) FROM sys.dm_db_column_store_row_group_physical_stats "
        "WHERE object_id = OBJECT_ID('scale.fact_outturn') AND state_desc = 'TOMBSTONE'"
    )
    factor, rows, real = scale_db.query("SELECT factor, row_count, real_rows FROM audit.scale_build")[0]
    assert int(stats["scale.fact_outturn"]) - int(tomb) == factor * int(stats["dw.fact_outturn"]) == rows
    assert real == int(stats["dw.fact_outturn"])


def test_the_replica_is_a_clustered_columnstore_and_almost_all_of_it_is_compressed(scale_db):
    clustered_columnstores = scale_db.scalar(
        "SELECT COUNT(*) FROM sys.indexes WHERE object_id = OBJECT_ID('scale.fact_outturn') AND type = 5"
    )
    assert clustered_columnstores == 1
    compressed, total = scale_db.query(
        "SELECT SUM(CASE WHEN state_desc = 'COMPRESSED' THEN total_rows ELSE 0 END), SUM(total_rows) "
        "FROM sys.dm_db_column_store_row_group_physical_stats WHERE object_id = OBJECT_ID('scale.fact_outturn') "
        "AND state_desc <> 'TOMBSTONE'"
    )[0]
    assert total and int(compressed) >= 0.9 * int(total), (compressed, total)


def test_the_audit_file_is_the_audit_table_and_the_normal_export_does_not_write_it(scale_db, tmp_path):
    path = export_scale_build(scale_db, tmp_path)
    assert path.name == EVIDENCE_NAME and b"\r" not in path.read_bytes()
    with path.open(encoding="utf-8", newline="") as fh:
        got = list(csv.DictReader(fh))
    assert len(got) == 1
    factor, rows, total, real_total = scale_db.query(
        "SELECT factor, row_count, scale_total, real_total FROM audit.scale_build"
    )[0]
    assert int(got[0]["factor"]) == factor and int(got[0]["row_count"]) == rows
    assert Decimal(got[0]["scale_total"]) == total == factor * real_total
    assert "scale_build.csv" not in {p.name for p in export_audit(scale_db, tmp_path / "build")}


def test_the_table_counts_rebuilt_with_the_replica_present_are_the_same_and_leave_the_replica_out(
    scale_db, repo_root, tmp_path
):
    """Rebuilds audit.table_counts from its SQL file now that the replica exists (the file the build runs, in this
    database), exports every audit table to a temporary folder, and compares. In a committed-scope database the
    exported table_counts.csv must also equal the committed evidence/build copy byte for byte."""
    before = scale_db.query("SELECT schema_name, table_name, row_count FROM audit.table_counts ORDER BY 1, 2")
    assert before
    files = [f for f in sqlrunner.discover(repo_root / "sql") if f.rel == "audit/090_table_counts.sql"]
    assert len(files) == 1
    sqlrunner.run_file(scale_db, files[0])
    after = scale_db.query("SELECT schema_name, table_name, row_count FROM audit.table_counts ORDER BY 1, 2")
    # a full-scope database has tables that files after audit/090 create (they were not in the stored counts), so every
    # stored count must be unchanged and extra rows are allowed; a committed-scope database is compared in full below
    assert set(before) <= set(after), sorted(set(before) - set(after))
    assert not [r for r in after if r[0] == "scale"]
    assert ("dw", "fact_outturn") in {(r[0], r[1]) for r in after}
    exported = {p.name: p for p in export_audit(scale_db, tmp_path)}
    assert "scale_build.csv" not in exported and "table_counts.csv" in exported
    scope = scale_db.scalar(
        "SELECT CAST(value AS varchar(20)) FROM sys.extended_properties WHERE class = 0 AND name = N'ukfr_build_scope'"
    )
    if scope == "committed":
        want = (repo_root / DEFAULT_AUDIT_DIR / "table_counts.csv").read_bytes().replace(b"\r\n", b"\n")
        assert exported["table_counts.csv"].read_bytes() == want


def test_the_row_groups_in_the_audit_row_are_the_row_groups_of_the_table(scale_db):
    row_groups, compressed = scale_db.query("SELECT row_groups, compressed_row_groups FROM audit.scale_build")[0]
    live = scale_db.query(
        "SELECT COUNT(*), SUM(CASE WHEN state_desc = 'COMPRESSED' THEN 1 ELSE 0 END) "
        "FROM sys.dm_db_column_store_row_group_physical_stats "
        "WHERE object_id = OBJECT_ID('scale.fact_outturn') AND state_desc <> 'TOMBSTONE'"
    )[0]
    assert (row_groups, compressed) == (int(live[0]), int(live[1])) and row_groups > 0
