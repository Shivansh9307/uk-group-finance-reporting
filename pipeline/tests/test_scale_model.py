"""The scale model (model_scale/) without Desktop: how its files are built, and what its committed results say.

Static checks read the TMDL; the others read the result files that tools/run_dax_tests.ps1, tools/trace_query.ps1 and
tools/xe_capture.ps1 wrote against the open model, and fail when a figure does not tie. They do not prove that those
files came from the current model (the DAX cannot run on a runner); they prove that the files agree with each other,
with the real model's expected values and with the replica's own audit row.
"""

from __future__ import annotations

import csv
import json
import re
from decimal import Decimal
from pathlib import Path

LABEL = "SCALE REPLICA, test rig, not data"
TOLERANCE = Decimal("0.0001")


def _model(repo_root: Path) -> Path:
    return repo_root / "model_scale" / "UKGroupFinanceScale.SemanticModel" / "definition"


def _tables(repo_root: Path) -> dict[str, str]:
    return {p.stem: p.read_text(encoding="utf-8") for p in sorted((_model(repo_root) / "tables").glob("*.tmdl"))}


def _factor(repo_root: Path) -> int:
    with (repo_root / "evidence" / "scale" / "scale_build.csv").open(encoding="utf-8", newline="") as fh:
        return int(next(csv.DictReader(fh))["factor"])


def _table(path: Path) -> tuple[list[str], list[list[str]]]:
    with path.open(encoding="utf-8", newline="") as fh:
        rows = list(csv.reader(fh))
    return rows[0], rows[1:]


def _columns(text: str) -> dict[str, dict[str, str]]:
    """Column name -> its property lines (dataType, sourceColumn, ...), and for an aggregation column its mapping."""
    out: dict[str, dict[str, str]] = {}
    current = None
    for line in text.splitlines():
        m = re.match(r"^\tcolumn (.+)$", line)
        if m:
            current = m.group(1).strip().strip("'")
            out[current] = {}
            continue
        if re.match(r"^\t(measure|partition|refreshPolicy|annotation|hierarchy)\b", line):
            current = None
        if current is None:
            continue
        m = re.match(r"^\t\t(\w+): (.+)$", line)
        if m:
            out[current][m.group(1)] = m.group(2).strip()
        m = re.match(r"^\t\t\t(baseColumn|baseTable|summarization): (.+)$", line)
        if m:
            out[current][m.group(1)] = m.group(2).strip()
    return out


def test_every_table_and_measure_of_the_scale_model_says_it_is_a_test_rig(repo_root):
    tables = _tables(repo_root)
    assert set(tables) >= {"Fact Outturn (scale)", "Fact Outturn Month Agg (scale)"}
    for name, text in tables.items():
        first = text.splitlines()[0]
        assert first.startswith(f"/// {LABEL}"), f"{name}: the table description must begin with {LABEL!r}"
    for name in ("Fact Outturn (scale)", "Fact Outturn Month Agg (scale)"):
        for block in re.split(r"\n(?=\t(?:measure|column) )", tables[name]):
            if block.lstrip().startswith("measure "):
                assert f"displayFolder: {LABEL}" in block, f"{name}: a measure without the {LABEL!r} display folder"
    measures = re.findall(r"^\tmeasure (.+?) =", tables["Fact Outturn (scale)"], flags=re.M)
    assert measures, "the scale fact holds the measures"
    for text in tables.values():
        for body in re.findall(r"^\t///( .+)\n\tmeasure ", text, flags=re.M):
            assert body.startswith(f" {LABEL}"), "a measure description must begin with the label"


def test_the_scale_model_reads_the_same_source_as_the_real_model_and_the_modes_are_the_composite_design(repo_root):
    real_path = repo_root / "model" / "UKGroupFinance.SemanticModel" / "definition" / "expressions.tmdl"
    real = real_path.read_text(encoding="utf-8")
    scale = (_model(repo_root) / "expressions.tmdl").read_text(encoding="utf-8")
    for needle in ('expression Server = "localhost"', 'expression Database = "UKGroupFinance"'):
        assert needle in real and needle in scale
    tables = _tables(repo_root)
    assert "mode: directQuery" in tables["Fact Outturn (scale)"]
    assert "mode: import" in tables["Fact Outturn Month Agg (scale)"]
    for name, text in tables.items():
        if "(scale)" not in name:
            assert "mode: dual" in text, f"{name}: a dimension of the composite model is Dual"
            assert 'Schema = "dw"' in text, f"{name}: a dimension reads the real dw view"
    assert 'Schema = "scale", Item = "v_model_fact_outturn"' in tables["Fact Outturn (scale)"]
    assert 'Schema = "scale", Item = "v_model_fact_outturn_month_agg"' in tables["Fact Outturn Month Agg (scale)"]


def test_aggregation_columns_have_the_data_type_of_the_detail_columns_they_replace(repo_root):
    tables = _tables(repo_root)
    detail = _columns(tables["Fact Outturn (scale)"])
    agg = _columns(tables["Fact Outturn Month Agg (scale)"])
    mapped = {n: c for n, c in agg.items() if "summarization" in c}
    assert {c["summarization"] for c in mapped.values()} == {"groupBy", "sum", "count"}
    assert sum(1 for c in mapped.values() if c["summarization"] == "groupBy") == 4
    for name, col in mapped.items():
        if "baseColumn" in col:
            target = col["baseColumn"].split(".", 1)[1].strip("'")
            assert target in detail, f"{name}: maps to a column the detail table does not have"
            assert col["dataType"] == detail[target]["dataType"], f"{name}: the data type differs from {target}"
        else:
            assert col["baseTable"].strip("'") == "Fact Outturn (scale)" and col["summarization"] == "count"
    unmapped = set(agg) - set(mapped)
    assert unmapped == {"Period Start Date"}, "the one column without a detail column is the policy's date"


def test_the_refresh_policy_filters_the_range_parameters_in_the_partition_and_the_source_expression(repo_root):
    text = _tables(repo_root)["Fact Outturn Month Agg (scale)"]
    assert "\trefreshPolicy\n" in text and "policyType: basic" in text
    for part in text.split("\tpartition ")[1:] + text.split("\trefreshPolicy")[1:]:
        assert "[period_start_date] >= RangeStart and [period_start_date] < RangeEnd" in part
    expressions = (_model(repo_root) / "expressions.tmdl").read_text(encoding="utf-8")
    assert "expression RangeStart = " in expressions and "expression RangeEnd = " in expressions
    # the default range covers every period of the data, so a Desktop refresh (no policy applied) loses no row
    start = re.search(r"expression RangeStart = #datetime\((\d+), (\d+), (\d+)", expressions).groups()
    end = re.search(r"expression RangeEnd = #datetime\((\d+), (\d+), (\d+)", expressions).groups()
    assert tuple(map(int, start)) <= (2018, 4, 1) and tuple(map(int, end)) >= (2027, 4, 1)


def test_the_real_model_and_report_do_not_name_the_scale_model(repo_root):
    for path in (repo_root / "model").rglob("*"):
        if path.is_file() and path.suffix in {".tmdl", ".json", ".pbip", ".pbir", ".pbism"}:
            assert "model_scale" not in path.read_text(encoding="utf-8", errors="ignore"), path.name


def test_the_scale_dax_results_all_pass_and_equal_the_replica_summed_in_sql(repo_root):
    with (repo_root / "evidence" / "scale" / "dax_tests.csv").open(encoding="utf-8", newline="") as fh:
        rows = list(csv.DictReader(fh))
    assert len(rows) >= 8
    assert {r["status"] for r in rows} == {"pass"}, rows
    assert all(Decimal(r["max_abs_diff"] or "0") <= TOLERANCE for r in rows)
    dax = sorted(p.stem for p in (repo_root / "tests" / "dax_scale").glob("*.dax"))
    assert [f"{r['test_id']}_{r['test_name']}" for r in rows] == dax


def test_the_scale_outturn_is_the_factor_times_the_real_models_outturn_in_every_cell(repo_root):
    """The result files of the scale model (not only the expected SQL) against the real model's expected values."""
    factor = _factor(repo_root)
    results = repo_root / "evidence" / "scale" / "dax_results"
    real = repo_root / "tests" / "expected"
    pairs = [
        ("102_scale_outturn_by_year_release.csv", "721_outturn_by_year_release.csv"),
        ("103_scale_outturn_by_year_department.csv", "720_outturn_by_year_department.csv"),
    ]
    for scale_name, real_name in pairs:
        s_header, s_rows = _table(results / scale_name)
        r_header, r_rows = _table(real / real_name)
        assert [h.lower() for h in s_header] == [h.lower() for h in r_header], (scale_name, s_header, r_header)
        scale = {tuple(r[:-1]): Decimal(r[-1]) for r in s_rows}
        base = {tuple(r[:-1]): Decimal(r[-1]) for r in r_rows}
        assert scale.keys() == base.keys(), scale_name
        worst = max(abs(scale[k] - factor * base[k]) for k in base)
        assert worst <= TOLERANCE, f"{scale_name}: the largest difference from {factor} x the real cell is {worst}"
        assert len(base) > 9


def test_the_scale_total_per_financial_year_is_the_factor_times_the_real_total_and_the_rows_add_up(repo_root):
    factor = _factor(repo_root)
    results = repo_root / "evidence" / "scale" / "dax_results"
    _, s_rows = _table(results / "101_scale_outturn_and_rows_by_year.csv")
    scale = {r[0]: (Decimal(r[1]), int(r[2])) for r in s_rows}
    _, real_rows = _table(repo_root / "tests" / "expected" / "721_outturn_by_year_release.csv")
    real: dict[str, Decimal] = {}
    for year, _release, amount in real_rows:
        real[year] = real.get(year, Decimal(0)) + Decimal(amount)
    assert scale.keys() == real.keys() and len(real) == 9
    for year, (amount, _n) in scale.items():
        assert abs(amount - factor * real[year]) <= TOLERANCE, year
    with (repo_root / "evidence" / "scale" / "scale_build.csv").open(encoding="utf-8", newline="") as fh:
        audit = next(csv.DictReader(fh))
    assert sum(n for _, n in scale.values()) == int(audit["row_count"])
    assert abs(sum(a for a, _ in scale.values()) - Decimal(audit["scale_total"])) <= TOLERANCE


def test_the_miss_by_revision_adds_up_to_the_hit_by_year_and_the_forced_directquery_equals_the_aggregation(repo_root):
    results = repo_root / "evidence" / "scale" / "dax_results"
    _, hit = _table(results / "101_scale_outturn_and_rows_by_year.csv")
    _, miss = _table(results / "106_scale_outturn_by_year_revision_miss.csv")
    by_year: dict[str, Decimal] = {}
    for year, _revision, amount in miss:
        by_year[year] = by_year.get(year, Decimal(0)) + Decimal(amount)
    assert {r[0]: Decimal(r[1]) for r in hit}.keys() == by_year.keys()
    for r in hit:
        assert abs(Decimal(r[1]) - by_year[r[0]]) <= TOLERANCE, r[0]
    _, control = _table(results / "105_scale_outturn_by_year_control_budget_miss.csv")
    by_control: dict[str, Decimal] = {}
    for year, _budget, amount in control:
        by_control[year] = by_control.get(year, Decimal(0)) + Decimal(amount)
    for r in hit:
        assert abs(Decimal(r[1]) - by_control[r[0]]) <= TOLERANCE, r[0]
    _, both = _table(results / "107_scale_forced_directquery_equals_aggregation.csv")
    assert both and all(Decimal(r[4]) == 0 and Decimal(r[2]) == Decimal(r[3]) for r in both)
    _, as_at = _table(results / "108_scale_as_at_release_naive_equals_rewrite.csv")
    assert as_at and all(Decimal(r[4]) == 0 for r in as_at)


def test_the_committed_traces_show_a_hit_that_sent_nothing_to_sql_and_a_miss_that_sent_one_statement(repo_root):
    folder = repo_root / "evidence" / "aggregations"
    cases = json.loads((folder / "aggregation_cases.json").read_text(encoding="utf-8"))["cases"]
    by_name = {c["case"]: c for c in cases}
    assert {n.split("_")[0] for n in by_name} == {"hit", "miss", "control"}
    for name, case in by_name.items():
        results = [e["matchingResult"] for e in case["rewrite_events"]]
        if name.startswith(("hit", "control")):
            assert results == ["matchFound"], name
            assert case["rewrite_events"][0]["mapping"]["table"] == "Fact Outturn Month Agg (scale)"
            assert case["direct_query_events"] == 0, name
            if name.startswith("hit"):
                assert case["statements_that_reached_sql_server"] == 0, name
                capture = (folder / f"xe_{name}.csv").read_text(encoding="utf-8")
                assert len(capture.splitlines()) == 1, "an empty capture is the header line only"
        else:
            assert results == ["attemptFailed"], name
            assert case["rewrite_events"][0]["failureReasons"][0]["reason"] == "no column mapping"
            assert case["direct_query_events"] == 1 and case["statements_that_reached_sql_server"] == 1, name
            assert "scale" in case["direct_query_sql"][0]
            assert case["statements"][0]["row_count"] == case["rows_returned"]
    text = json.dumps(cases)
    assert ":\\" not in text and "/Users/" not in text


def test_the_positive_control_shows_the_capture_sees_a_statement_sent_while_a_hit_query_runs(repo_root):
    """A hit capture is empty. The control runs the same hit with one known statement sent from another client: the
    capture holds that statement, so an empty capture is an absence and not a broken session."""
    cases = json.loads((repo_root / "evidence" / "aggregations" / "aggregation_cases.json").read_text(encoding="utf-8"))
    control = {c["case"]: c for c in cases["cases"]}["control_hit_year_department"]
    assert control["statements_that_reached_sql_server"] == 1
    (statement,) = control["statements"]
    assert statement["client"] == "sqlcmd" and "control_rows" in statement["statement"] and statement["row_count"] == 1
    assert control["direct_query_events"] == 0 and control["rows_returned"] > 0


def test_the_refresh_capture_shows_the_date_range_reaching_sql_server_and_no_read_of_the_detail_view(repo_root):
    path = repo_root / "evidence" / "aggregations" / "xe_refresh_agg.csv"
    with path.open(encoding="utf-8", newline="") as fh:
        rows = list(csv.DictReader(fh))
    agg = [
        r
        for r in rows
        if "v_model_fact_outturn_month_agg" in r["statement"] and r["event"] != "summary" and "where" in r["statement"]
    ]
    assert len(agg) == 1
    sql = agg[0]["statement"]
    assert "[period_start_date] >= convert(datetime2, '2018-04-01 00:00:00')" in sql
    assert "[period_start_date] < convert(datetime2, '2027-04-01 00:00:00')" in sql
    assert int(agg[0]["row_count"]) == 128005
    for r in rows:
        if r["event"] != "summary":
            assert "v_model_fact_outturn]" not in r["statement"], "the refresh must not read the DirectQuery table"
    assert ":\\" not in path.read_text(encoding="utf-8")
