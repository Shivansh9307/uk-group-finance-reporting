"""The scale replica in the database: needs `ukfr scale build` to have run (marker `scale`; UKFR_REQUIRE_SCALE=1 makes
a missing replica a failure). The SQL tests 961 to 965 prove the copy; these check what only Python can see: the index,
the row groups, the audit file and that a normal build's outputs do not change when the replica is there."""

from __future__ import annotations

import csv
from decimal import Decimal

import pytest

from ukfr.build import export_audit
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


def test_a_database_that_holds_the_replica_leaves_the_real_counts_alone(scale_db):
    """audit.table_counts is rebuilt by every build and leaves the scale schema out by name"""
    assert scale_db.scalar("SELECT COUNT(*) FROM audit.table_counts WHERE schema_name = 'scale'") == 0
    real = scale_db.scalar(
        "SELECT COUNT(*) FROM audit.table_counts WHERE schema_name = 'dw' AND table_name = 'fact_outturn'"
    )
    assert real == 1
