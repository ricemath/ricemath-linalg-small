"""Given the Rust API and fixtures, prove the Python interface."""

import concurrent.futures
import doctest
import inspect
import re
import unittest
from collections.abc import Callable
from fractions import Fraction
from functools import partial
from itertools import chain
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


def space_rows(function: str) -> list[list[str]]:
    """Read every row of one kind from the generated space fixtures."""
    rows = [
        row.split("\t")
        for row in (ROOT / "tests/fixtures/spaces.tsv").read_text().splitlines()[2:]
        if row.split("\t")[0] == function
    ]
    assert rows
    return rows


def integers(text: str) -> list[int]:
    """Parse a fixture vector, including an empty basis."""
    return [int(value) for value in text.split(",") if value]


def fractions(text: str) -> list[Fraction]:
    """Parse exact fixture values without converting through floats."""
    return [Fraction(value) for value in text.split(",") if value]


def exact(actual: object, expected: object) -> None:
    """Check values and their public Python types at every level."""
    assert type(actual) is type(expected), (actual, expected)
    assert actual == expected, (actual, expected)
    if isinstance(expected, (list, tuple)):
        assert isinstance(actual, (list, tuple))
        for got, want in zip(actual, expected, strict=True):
            exact(got, want)


def fixture_error(call: Callable[[], object], error: str) -> None:
    """Check the native error kind, name and reason for a fixture error."""
    reason = {
        "Singular": "the matrix is singular",
        "RankDeficient": "the matrix has no full column rank",
    }[error]
    caught = rejection(call)
    assert (caught.kind, caught.name, caught.reason) == ("input", "a", reason)


def fixture_determinant(a: list[int], n: int) -> int:
    """Compute the signed product of pivots using rational elimination."""
    values = list(map(Fraction, a))
    result = Fraction(1)
    for column in range(n):
        pivot = next(i for i in range(column, n) if values[i * n + column])
        if pivot != column:
            for j in range(n):
                left, right = column * n + j, pivot * n + j
                values[left], values[right] = values[right], values[left]
            result = -result
        scale = values[column * n + column]
        result *= scale
        for i in range(column + 1, n):
            factor = values[i * n + column] / scale
            for j in range(column, n):
                values[i * n + j] -= factor * values[column * n + j]
    assert result.denominator == 1
    return result.numerator


def small_determinant(a: list[int], n: int) -> int:
    """Use Laplace expansion for the Gram matrices of at most four columns."""
    if n == 0:
        return 1
    return sum(
        (-1) ** j * a[j] * small_determinant([a[k] for k in range(n, n * n) if k % n != j], n - 1)
        for j in range(n)
    )


def expected_projection(a: list[int], r: int, n: int) -> list[Fraction]:
    """Compute A adj(A'A) A' / det(A'A) independently of the binding."""
    gram = [sum(a[k * n + i] * a[k * n + j] for k in range(r)) for i in range(n) for j in range(n)]
    denominator = small_determinant(gram, n)
    adjugate = [
        (-1) ** (i + j)
        * small_determinant([gram[k] for k in range(n * n) if k // n != j and k % n != i], n - 1)
        for i in range(n)
        for j in range(n)
    ]
    return [
        Fraction(
            sum(
                a[i * n + k] * adjugate[k * n + column] * a[j * n + column]
                for k in range(n)
                for column in range(n)
            ),
            denominator,
        )
        for i in range(r)
        for j in range(r)
    ]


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

    def test_fresh_points(self) -> None:
        """Given one generated fresh point per function, Python equals the exact oracle."""
        lines = (ROOT / "tests/sverif/generated/fresh_points.tsv").read_text().splitlines()[2:]
        seen: set[str] = set()
        for line in lines:
            function, r, c, a_text, b_text, error, value, _upstream = line.split("\t")
            if function.startswith("sv_"):
                # The sv_* rows feed the Rust-only oracle tests; Python exposes none of them.
                continue
            rows_count, columns, a = int(r), int(c), integers(a_text)
            args: dict[str, tuple] = {
                "rank": (a, rows_count, columns),
                "rref": (a, rows_count, columns),
                "transpose": (a, rows_count, columns),
                "solve": (a, rows_count, integers(b_text)),
            }
            call = partial(getattr(api, function), *args.get(function, (a, rows_count)))
            seen.add(function)
            with self.subTest(function=function, a=a_text):
                if error:
                    caught = rejection(call)
                    assert caught.kind == ("overflow" if error == "overflow" else "input")
                    continue
                actual: object = None
                kind = ""
                try:
                    actual = call()
                except api.LinalgError as caught:
                    # The documented limit: an early overflow is allowed, a wrong value never.
                    kind = caught.kind
                if kind:
                    assert kind == "overflow", kind
                    continue
                if function in {"determinant", "rank", "trace"}:
                    exact(actual, int(value))
                elif function in {"is_symmetric", "is_positive_definite_exact"}:
                    exact(actual, value == "1")
                elif function == "solve":
                    numbers = integers(value)
                    exact(actual, [Fraction(v, numbers[-1]) for v in numbers[:-1]])
                elif function in {"rref", "inverse"}:
                    exact(actual, fractions(value))
                else:
                    exact(actual, integers(value))
        assert len(seen) == 11, seen

    def test_spaces_inverse_fixtures(self) -> None:
        """Given inverse rows, replay inverse, determinant and negative powers."""
        for _, arguments, error, expected, _ in space_rows("inverse"):
            size, entries = arguments.split(";")
            n, a = int(size), integers(entries)
            with self.subTest(arguments=arguments):
                calls = [partial(api.inverse, a, n), partial(api.matrix_power, a, n, -1)]
                if error:
                    for call in (*calls, partial(api.inverse_with_determinant, a, n)):
                        fixture_error(call, error)
                    continue
                want = fractions(expected)
                for call in calls:
                    exact(call(), want)
                exact(api.inverse_with_determinant(a, n), (want, fixture_determinant(a, n)))

    def test_spaces_matrix_fixtures(self) -> None:
        """Given inverse matrix inputs, check the elementary matrix exports."""
        for _, arguments, _, _, _ in space_rows("inverse"):
            size, entries = arguments.split(";")
            n, a = int(size), integers(entries)
            with self.subTest(arguments=arguments):
                unit = [int(i == j) for i in range(n) for j in range(n)]
                exact(api.identity(n), unit)
                exact(api.matrix_power(a, n, 0), list(map(Fraction, unit)))
                exact(api.matrix_power(a, n, 1), list(map(Fraction, a)))
                exact(api.trace(a, n), sum(a[i * n + i] for i in range(n)))
                transposed = [a[j * n + i] for i in range(n) for j in range(n)]
                exact(api.transpose(a, n, n), transposed)
                exact(api.is_symmetric(a, n), a == transposed)

    def test_spaces_basis_fixtures(self) -> None:
        """Given integer bases and rank rows, check all space and general exports."""
        for rank_row, basis_row in zip(
            space_rows("rank_nullity"), space_rows("nullspace_integer"), strict=True
        ):
            assert rank_row[1] == basis_row[1]
            height, width, entries = rank_row[1].split(";")
            r, n, a = int(height), int(width), integers(entries)
            rank, nullity = integers(rank_row[3])
            basis = [integers(vector) for vector in basis_row[3].split("|") if vector]
            # The last nonzero entry is the positive scale of each free-column vector.
            free = [max(j for j, value in enumerate(vector) if value) for vector in basis]
            rational = [
                [Fraction(value, vector[j]) for value in vector]
                for vector, j in zip(basis, free, strict=True)
            ]
            pivots = [j for j in range(n) if j not in free]
            row_basis = [[Fraction(int(j == p)) for j in range(n)] for p in pivots]
            for row, pivot in zip(row_basis, pivots, strict=True):
                for vector, column in zip(rational, free, strict=True):
                    row[column] = -vector[pivot]
            with self.subTest(arguments=rank_row[1]):
                exact(api.rank_nullity(a, r, n), (rank, nullity))
                exact(api.nullspace_integer(a, r, n), basis)
                exact(api.nullspace(a, r, n), rational)
                columns = [[a[i * n + j] for i in range(r)] for j in pivots]
                exact(api.column_space(a, r, n), columns)
                exact(api.row_space(a, r, n), row_basis)
                exact(api.solve_general(a, r, n, [0] * r), ([Fraction(0)] * n, rational))
                matrix = [a[i * n : (i + 1) * n] for i in range(r)]
                transposed = [[a[i * n + j] for i in range(r)] for j in range(n)]
                product = [
                    sum(a[i * n + k] * a[j * n + k] for k in range(n))
                    for i in range(r)
                    for j in range(r)
                ]
                exact(api.multiply(matrix, transposed), product)
                exact(api.transpose(a, r, n), list(chain.from_iterable(transposed)))

    def test_spaces_fitting_fixtures(self) -> None:
        """Given fitting rows, check solutions, residuals, projections and errors."""
        for _, arguments, error, expected, _ in space_rows("least_squares"):
            height, width, entries, rhs = arguments.split(";")
            r, n, a, b = int(height), int(width), integers(entries), integers(rhs)
            with self.subTest(arguments=arguments):
                if error:
                    fixture_error(partial(api.least_squares_exact, a, r, n, b), error)
                    fixture_error(partial(api.projection_matrix, a, r, n), error)
                    continue
                want_x, want_residual, want_norm = expected.split("|")
                x, residual, norm = fractions(want_x), fractions(want_residual), Fraction(want_norm)
                exact(api.least_squares_exact(a, r, n, b), x)
                exact(api.residual_exact(a, r, n, b, x), (residual, norm))
                projection = api.projection_matrix(a, r, n)
                exact(projection, expected_projection(a, r, n))
                fitted = [
                    sum((projection[i * r + j] * b[j] for j in range(r)), Fraction(0))
                    for i in range(r)
                ]
                exact(
                    fitted,
                    [Fraction(value) - res for value, res in zip(b, residual, strict=True)],
                )

    def test_spaces_definiteness_fixtures(self) -> None:
        """Given definiteness rows, check exact true and false outcomes."""
        for _, arguments, error, expected, _ in space_rows("positive_definite"):
            assert not error
            size, entries = arguments.split(";")
            with self.subTest(arguments=arguments):
                exact(
                    api.is_positive_definite_exact(integers(entries), int(size)), expected == "true"
                )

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
