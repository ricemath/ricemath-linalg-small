"""Given the Rust API and fixtures, prove the Python interface."""

import concurrent.futures
import doctest
import inspect
import re
import unittest
from fractions import Fraction
from pathlib import Path

import pyrmathlinalgsmall as api
import pytest

ROOT = Path(__file__).resolve().parents[2]


class PackageTests(unittest.TestCase):
    """Check the public API, exact values, and structured errors."""

    def test_coverage(self) -> None:
        """Given public Rust functions, Python provides typed documented calls."""
        for source in (ROOT / "src").glob("*.rs"):
            for name in re.findall(r"pub fn (\w+)\(", source.read_text()):
                function = getattr(api, name)
                assert function.__doc__
                signature = inspect.signature(function)
                assert signature.return_annotation is not inspect.Signature.empty
                for argument in signature.parameters.values():
                    assert argument.annotation is not inspect.Parameter.empty
        assert doctest.testmod(api).failed == 0

    def test_fixtures(self) -> None:
        """Given generated fixtures, Python returns the exact expected values."""
        rows = (ROOT / "tests/fixtures/values.tsv").read_text().splitlines()[2:]
        for row in rows:
            function, arguments, error, expected, _scale = row.split("\t")
            fields = arguments.split(";")
            if function in {"rank", "rref"}:
                rows_count, columns = map(int, fields[:2])
                a = [int(value) for value in fields[2].split(",") if value]
                args = (a, rows_count, columns)
            else:
                n = int(fields[0])
                a = [int(value) for value in fields[1].split(",") if value]
                args = (a, n)
                if function == "solve":
                    args += ([int(value) for value in fields[2].split(",") if value],)
            call = getattr(api, function)
            with self.subTest(function=function, arguments=arguments):
                if error:
                    with pytest.raises(api.LinalgError) as caught:
                        call(*args)
                    assert caught.value.kind == ("overflow" if error == "overflow" else "input")
                    continue
                actual = call(*args)
                if function in {"determinant", "rank"}:
                    assert actual == int(expected)
                elif function == "solve":
                    values = [int(value) for value in expected.split(",")]
                    assert actual == [Fraction(value, values[-1]) for value in values[:-1]]
                elif function == "rref":
                    assert actual == [Fraction(value) for value in expected.split(",")]
                else:
                    assert actual == [int(value) for value in expected.split(",")]

    def test_errors(self) -> None:
        """Given rejected input, errors retain kind, name, and reason."""
        cases = [
            (lambda: api.determinant([], 1), "length", "a", "wrong length"),
            (lambda: api.determinant([], -1), "input", "n", "must be a nonnegative integer"),
            (lambda: api.solve([0], 1, [1]), "input", "a", "the matrix is singular"),
            (lambda: api.determinant([1 << 63], 1), "overflow", "a", "entry does not fit i64"),
        ]
        for call, kind, name, reason in cases:
            with self.subTest(kind=kind, name=name), pytest.raises(api.LinalgError) as caught:
                call()
            assert (caught.value.kind, caught.value.name, caught.value.reason) == (
                kind,
                name,
                reason,
            )
            assert isinstance(caught.value, OverflowError if kind == "overflow" else ValueError)

    def test_four_threads(self) -> None:
        """Given four callers, each can replay the fixtures with private buffers."""
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            for result in pool.map(lambda _: self.test_fixtures(), range(4)):
                assert result is None


if __name__ == "__main__":
    unittest.main()
