"""The scale replica without a database: which SQL files only `ukfr scale build` runs, the factor arithmetic, the
guard that no real object names the scale schema, and the committed evidence of the full-factor run."""

from __future__ import annotations

import csv
import re
from decimal import Decimal

import pytest

from ukfr import cli, sqlrunner
from ukfr.build import NOT_EXPORTED
from ukfr.scale import DEFAULT_TARGET_ROWS, EVIDENCE_NAME, ScaleError, factor_for

REAL_LAYERS = ("raw", "quarantine", "authored", "synthetic", "stg", "dw", "audit")
NAMES_SCALE = re.compile(r"(?<![A-Za-z0-9_])\[?scale\]?\.\[?[A-Za-z_]")
# in a model file: the table written out, or the schema as a Power Query navigation step (Schema = "scale")
NAMES_SCALE_IN_MODEL = re.compile(r"scale\.fact_outturn|\[scale\]\.|\"scale\"\.|Schema\s*=\s*\"scale\"", re.IGNORECASE)


def names_scale_in_model_text(text: str) -> bool:
    return bool(NAMES_SCALE_IN_MODEL.search(text))


def test_only_the_scale_build_runs_the_scale_sql_files(repo_root):
    files = sqlrunner.discover(repo_root / "sql")
    scale = [f for f in files if f.scope == "scale"]
    assert [f.rel for f in scale] == [
        "scale/960_fact_outturn.sql",
        "scale/965_load_replicas.sql",
        "scale/980_v_model_fact_outturn.sql",
        "scale/981_v_model_fact_outturn_month_agg.sql",
    ]
    for build_scope in ("committed", "full"):
        for phase in ("pre", "post"):
            assert not [f for f in sqlrunner.select(files, phase, build_scope) if f.scope == "scale"]
    assert [f.rel for f in sqlrunner.select(files, "post", "scale")] == [f.rel for f in scale]
    assert not sqlrunner.select(files, "pre", "scale")
    # no file of the scale layer is left to run in a normal build
    assert all(f.scope == "scale" for f in files if f.layer == "scale")


def test_the_scale_prefix_range_is_960_to_984(repo_root):
    numbers = [f.number for f in sqlrunner.discover(repo_root / "sql") if f.layer == "scale"]
    assert numbers and all(960 <= n <= 984 for n in numbers)


def test_the_factor_is_the_smallest_that_reaches_the_target():
    assert factor_for(DEFAULT_TARGET_ROWS, 658_554) == 152
    assert 152 * 658_554 >= DEFAULT_TARGET_ROWS > 151 * 658_554
    assert factor_for(10, 100) == 1
    assert factor_for(200, 100) == 2
    assert factor_for(201, 100) == 3
    with pytest.raises(ScaleError):
        factor_for(100, 0)


def test_the_command_needs_one_size_and_the_audit_export_leaves_the_scale_audit_to_its_own_file(capsys):
    with pytest.raises(SystemExit):
        cli.main(["scale", "build"])
    with pytest.raises(SystemExit):
        cli.main(["scale", "build", "--factor", "2", "--target-rows", "10"])
    capsys.readouterr()
    assert "scale_build" in NOT_EXPORTED


def test_no_real_sql_file_and_no_model_file_names_the_scale_schema(repo_root):
    offenders: list[str] = []
    for layer in REAL_LAYERS:
        for path in sorted((repo_root / "sql" / layer).glob("*.sql")):
            if layer == "audit" and path.name.startswith("090_"):
                continue  # the table counts leave the scale schema out by name
            for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
                code = line.split("--", 1)[0]
                if NAMES_SCALE.search(code):
                    offenders.append(f"{path.relative_to(repo_root).as_posix()}:{n}")
    for path in sorted((repo_root / "model").rglob("*")):
        if path.is_file() and path.suffix in {".tmdl", ".json", ".pbir", ".pbism", ".pbip"}:
            text = path.read_text(encoding="utf-8", errors="replace")
            if names_scale_in_model_text(text):
                offenders.append(path.relative_to(repo_root).as_posix())
    assert not offenders, offenders


@pytest.mark.parametrize(
    "text, names_it",
    [
        # how every partition of the model reads a table: navigation by schema and item
        ('Source{[Schema = "scale", Item = "fact_outturn"]}[Data]', True),
        ('Source{[Schema="scale",Item="fact_outturn"]}[Data]', True),
        ('Source{[Item = "fact_outturn", Schema = "scale"]}[Data]', True),
        ('Source{[Schema = "scale", Item = "anything_else"]}[Data]', True),
        ("SELECT * FROM scale.fact_outturn", True),
        ("SELECT * FROM [scale].[fact_outturn]", True),
        ('Source{[Schema = "dw", Item = "fact_outturn"]}[Data]', False),
        ('Source{[Schema = "dw", Item = "v_model_fact_outturn"]}[Data]', False),
        ("a description that says the table is read at scale. Then more text", False),
    ],
)
def test_the_model_guard_catches_every_way_a_partition_can_name_the_scale_schema(text, names_it):
    """The guard above can fail: each way a partition can name the replica is caught, and a real partition is not."""
    assert names_scale_in_model_text(text) is names_it


def test_the_guard_finds_the_replica_in_a_temporary_partition_file(tmp_path):
    """The same function the real scan calls, run over a temporary partition file instead of the model."""
    partition = tmp_path / "Fact Outturn.tmdl"
    partition.write_text(
        "table 'Fact Outturn'\n"
        "\tpartition 'Fact Outturn' = m\n"
        "\t\tsource =\n"
        '\t\t\tlet t = Source{[Schema = "scale", Item = "fact_outturn"]}[Data] in t\n',
        encoding="utf-8",
    )
    assert names_scale_in_model_text(partition.read_text(encoding="utf-8"))


def _evidence(repo_root) -> dict[str, str]:
    path = repo_root / "evidence" / "scale" / EVIDENCE_NAME
    assert path.is_file(), "evidence/scale/scale_build.csv is the committed record of the full-factor run"
    raw = path.read_bytes()
    assert b"\r" not in raw, "LF line ends"
    rows = list(csv.DictReader(raw.decode("utf-8").splitlines()))
    assert len(rows) == 1, rows
    return rows[0]


def test_the_committed_full_factor_run_is_internally_consistent_and_reaches_100_million_rows(repo_root):
    row = _evidence(repo_root)
    factor, rows, real_rows = int(row["factor"]), int(row["row_count"]), int(row["real_rows"])
    assert rows == factor * real_rows
    assert rows >= DEFAULT_TARGET_ROWS
    assert (factor - 1) * real_rows < DEFAULT_TARGET_ROWS, "the factor is the smallest that reaches 100 million rows"
    assert Decimal(row["scale_total"]) == factor * Decimal(row["real_total"])
    assert Decimal(row["load_seconds"]) > 0 and Decimal(row["table_size_mb"]) > 0
    assert int(row["row_groups"]) > 0 and row["row_groups"] == row["compressed_row_groups"]
    text = "\n".join(row.values())
    assert ":\\" not in text and "/Users/" not in text


def test_the_committed_full_factor_run_started_from_the_real_rows_of_the_full_build(repo_root):
    row = _evidence(repo_root)
    with (repo_root / "evidence" / "full" / "table_counts.csv").open(encoding="utf-8", newline="") as fh:
        counts = {(r["schema_name"], r["table_name"]): int(r["row_count"]) for r in csv.DictReader(fh)}
    assert counts[("dw", "fact_outturn")] == int(row["real_rows"])
    assert not [k for k in counts if k[0] == "scale"], "the table counts leave the scale schema out"
