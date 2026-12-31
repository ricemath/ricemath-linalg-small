"""Prove that the integer-only API has no extra number forms."""

import csv
import sys
import unittest
from fractions import Fraction
from functools import partial
from pathlib import Path
from typing import cast

import pyrmathlinalgsmall as api
from test_package import rejection
from test_readme import test_every_example_prints_its_output

ROOT = Path(__file__).resolve().parents[2]


class NumberFormsTests(unittest.TestCase):
    """Check the authoritative list, its page explanation and exact boundaries."""

    def test_list_covers_public_functions_without_extra_forms(self) -> None:
        """Given each list row, Python exports its native name and no extra form."""
        with (ROOT / "docs/number-forms.tsv").open() as source:
            rows = list(csv.DictReader(source, delimiter="\t"))
        names = {row["function"] for row in rows}
        assert len(rows) == len(names) == 24
        assert names == {name for name in api.__all__ if callable(getattr(api, name))} - {
            "LinalgError",
            "LinalgOverflowError",
        }
        for row in rows:
            with self.subTest(function=row["function"]):
                assert callable(getattr(api, row["function"]))
                assert row["reason"]
                for form in ("f64", "f32", "uncertain", "ratio", "integer"):
                    assert row[form] == "-", f"Python coverage needed: {row['function']} {form}"
                for suffix in ("_f64", "_f32", "_u", "_ratio", "_integer"):
                    candidate = row["function"] + suffix
                    if candidate not in names:
                        assert not hasattr(api, candidate)

    def test_page_explains_all_absent_forms(self) -> None:
        """Given absent forms, the page states one reason for every function."""
        page = (ROOT / "python/README.md").read_text()
        assert page.count("## Number types\n") == 1
        section = page.split("## Number types\n", 1)[1].split("\n## ", 1)[0]
        for phrase in (
            "All 24 functions",
            "whole numbers only",
            "f64",
            "f32",
            "uncertain",
            "ratio",
            "integer",
            "docs/number-forms.tsv",
        ):
            assert phrase in section

    def test_large_integer_stays_exact(self) -> None:
        """Given 2^53 + 1, native integer calls keep every bit without rounding."""
        value = (1 << 53) + 1
        assert api.determinant([value], n=1) == value
        assert api.solve([2], n=1, b=[value]) == [Fraction(value, 2)]

    def test_page_examples_and_dependency_free_import(self) -> None:
        """Given the page examples, outputs match without importing NumPy."""
        test_every_example_prints_its_output()
        assert "numpy" not in sys.modules

    def test_noninteger_and_out_of_range_inputs_are_refused(self) -> None:
        """Given noninteger inputs or values beyond i64, calls report an error."""
        for value in (True, 1.0, Fraction(1, 2), Fraction(1), float(1 << 128)):
            with self.subTest(value=value):
                # The cast lets this test pass invalid values to the runtime checks.
                caught = rejection(partial(api.determinant, [cast("int", value)], n=1))
                assert caught.kind == "input"
        assert rejection(partial(api.determinant, [1], n=True)).kind == "input"
        assert isinstance(
            rejection(partial(api.determinant, [1 << 128], n=1)), api.LinalgOverflowError
        )
        try:
            api.determinant([cast("int", Fraction(1, 0))], n=1)
        except ZeroDivisionError:
            pass
        else:
            message = "A Fraction with a zero denominator was accepted"
            raise AssertionError(message)


if __name__ == "__main__":
    unittest.main()
