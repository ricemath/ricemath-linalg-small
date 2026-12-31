"""Prove that the integer-only API has no extra number forms."""

import csv
import unittest
from fractions import Fraction
from pathlib import Path

import pyrmathlinalgsmall as api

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
                    assert not hasattr(api, row["function"] + suffix)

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

    def test_noninteger_and_out_of_range_inputs_are_refused(self) -> None:
        """Given noninteger inputs or values beyond i64, calls report an error."""
        for value in (True, 1.0, Fraction(1, 2), Fraction(1), float(1 << 128)):
            with self.subTest(value=value), self.assertRaises(api.LinalgError) as caught:
                api.determinant([value], n=1)
            assert caught.exception.kind == "input"
        with self.assertRaises(api.LinalgError):
            api.determinant([1], n=True)
        with self.assertRaises(api.LinalgOverflowError):
            api.determinant([1 << 128], n=1)
        with self.assertRaises(ZeroDivisionError):
            api.determinant([Fraction(1, 0)], n=1)


if __name__ == "__main__":
    unittest.main()
