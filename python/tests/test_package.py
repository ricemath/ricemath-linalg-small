"""Given the Rust API and fixtures, prove the Python interface."""

import concurrent.futures
import doctest
import inspect
import re
import unittest
from collections.abc import Callable
from fractions import Fraction
from functools import partial
from pathlib import Path
from typing import get_type_hints

import pyrmathlinalgsmall as api

ROOT = Path(__file__).resolve().parents[2]


def rejection(call: Callable[[], object]) -> api.LinalgError:
    """Capture a structured exception without an external test dependency."""
    try:
        call()
    except api.LinalgError as error:
        return error
    message = "The call did not reject invalid input"
    raise AssertionError(message)


class PackageTests(unittest.TestCase):
    """Check the public API, exact values, and structured errors."""

    def test_coverage(self) -> None:
        """Given public Rust functions, Python provides typed documented calls."""
        for source in (ROOT / "src").glob("*.rs"):
            for name in re.findall(r"pub fn (\w+)\(", source.read_text()):
                function = getattr(api, name)
                assert function.__doc__
                assert get_type_hints(function)
                rust = re.search(r"pub fn " + name + r"\((.*?)\) ->", source.read_text(), re.DOTALL)
                assert rust is not None
                names = re.findall(r"(\w+):", rust.group(1))
                assert list(inspect.signature(function).parameters) == [
                    value for value in names if value not in {"work", "out"}
                ]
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
                    caught = rejection(partial(call, *args))
                    assert caught.kind == ("overflow" if error == "overflow" else "input")
                    if error == "overflow":
                        assert (caught.name, caught.reason) == (function, "the value does not fit")
                        assert isinstance(caught, OverflowError)
                    else:
                        assert (caught.name, caught.reason) == ("a", "the matrix is singular")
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
            with self.subTest(kind=kind, name=name):
                caught = rejection(call)
            assert (caught.kind, caught.name, caught.reason) == (
                kind,
                name,
                reason,
            )
            assert isinstance(caught, OverflowError if kind == "overflow" else ValueError)

    def test_empty_shapes(self) -> None:
        """Given zero dimensions, Python preserves each Rust empty result."""
        assert api.determinant([], n=0) == 1
        assert api.solve([], n=0, b=[]) == []
        assert api.adjugate([], n=0) == []
        assert api.characteristic_polynomial([], n=0) == [1]
        for rows, columns in ((0, 0), (0, 3), (3, 0)):
            assert api.rank([], rows=rows, columns=columns) == 0
            assert api.rref([], rows=rows, columns=columns) == []

    def test_integer_bounds(self) -> None:
        """Given signed 64-bit limits, Python passes entries without truncation."""
        for value in (-(1 << 63), (1 << 63) - 1):
            assert api.determinant([value], n=1) == value
        for value in (-(1 << 63) - 1, 1 << 63):
            error = rejection(partial(api.determinant, [value], n=1))
            assert error.kind == "overflow"
            assert error.name == "a"
        assert rejection(lambda: api.solve([1], n=1, b=[])).name == "b"
        assert rejection(lambda: api.determinant([], n=1 << 128)).kind == "overflow"

    def test_four_threads(self) -> None:
        """Given four callers, each can replay the fixtures with private buffers."""
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            for result in pool.map(lambda _: PackageTests().test_fixtures(), range(4)):
                assert result is None


if __name__ == "__main__":
    unittest.main()
