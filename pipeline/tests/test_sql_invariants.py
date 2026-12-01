"""Run every invariant under `sql/tests/` against the built database.

Each file is one query that returns the rows that break the invariant, so zero rows is a pass. The
first lines carry `-- test: <what must hold>`; a check that reads data that is not in git adds
`-- marker: localdata` and is skipped when `$UKFR_DATA_DIR` has no files. A check on objects that only a
full-scope build creates adds `-- requires: schema.table[, schema.table]` and is skipped when the
database was built without them (a committed-scope build). A check that requires an object of the scale replica
(`scale.fact_outturn`, `audit.scale_build`) is marked `scale`, and with `UKFR_REQUIRE_SCALE=1` a replica that has not
been built is a failure instead of a skip. Adding a check means adding a file; this module collects it by scanning
the folder.
"""

from __future__ import annotations

import os

import pytest

from ukfr import sqlrunner
from ukfr.config import find_repo_root

SQL_DIR = find_repo_root() / "sql"
FILES = sqlrunner.collect_test_files(SQL_DIR)


def test_the_sql_tests_folder_is_not_empty():
    assert FILES, f"no .sql files under {SQL_DIR / 'tests'}"


def _is_scale_object(name: str) -> bool:
    return name.lower().startswith("scale.") or name.lower() == "audit.scale_build"


def _requires(directives: dict[str, str]) -> list[str]:
    return [n.strip() for n in directives.get("requires", "").split(",") if n.strip()]


def _param(path):
    marks = [pytest.mark.db]
    if any(_is_scale_object(n) for n in _requires(sqlrunner.header_directives(path.read_text(encoding="utf-8")))):
        marks.append(pytest.mark.scale)
    if sqlrunner.header_directives(path.read_text(encoding="utf-8")).get("marker") == "localdata":
        marks.append(pytest.mark.localdata)
    return pytest.param(path, marks=marks, id=path.relative_to(SQL_DIR / "tests").as_posix())


@pytest.mark.parametrize("path", [_param(p) for p in FILES])
def test_invariant(db, path):
    text = path.read_text(encoding="utf-8")
    d = sqlrunner.header_directives(text)
    assert "test" in d, f"{path.name} needs a '-- test: ...' line near the top"
    assert len(sqlrunner.split_batches(text)) == 1, f"{path.name}: a test is one batch (no GO)"
    for needed in _requires(d):
        if db.scalar("SELECT OBJECT_ID(?)", (needed,)) is None:
            if _is_scale_object(needed) and os.environ.get("UKFR_REQUIRE_SCALE") == "1":
                pytest.fail(
                    f"{needed} is not in this database but UKFR_REQUIRE_SCALE=1 (run `ukfr scale build`)", pytrace=False
                )
            pytest.skip(f"{needed} is not in this database (built without the scope that creates it)")
    rows = db.query(text)
    shown = "\n".join(repr(r) for r in rows[:10])
    assert not rows, f"{d['test']}\n{len(rows)} offending row(s), first {min(len(rows), 10)}:\n{shown}"
