"""Exact linear algebra over dimensionless signed 64-bit integer entries.

Matrices use flat row-major lists. Results are exact up to signed 128-bit
intermediate values. Invalid inputs raise LinalgError; range errors raise
LinalgOverflowError. No caller buffers or runtime dependencies are required.
"""

from __future__ import annotations

import ctypes as ct
from fractions import Fraction
from typing import TYPE_CHECKING

from . import _native as native
from ._native import LinalgError, LinalgOverflowError

if TYPE_CHECKING:
    from collections.abc import Sequence

__all__ = [
    "LinalgError",
    "LinalgOverflowError",
    "adjugate",
    "characteristic_polynomial",
    "determinant",
    "rank",
    "rref",
    "solve",
]


def _matrix(a: Sequence[int], rows: int, columns: int) -> native.Matrix:
    rows = native.dimension(rows, "rows")
    columns = native.dimension(columns, "columns")
    if rows * columns > native.SIZE_MAX:
        msg = "overflow"
        raise native.fault(msg, "a", "size overflow")
    data = native.entries(a, "a")
    if len(data) != rows * columns:
        msg = "length"
        raise native.fault(msg, "a", "wrong length")
    # ctypes retains data through the pointer field for the lifetime of the matrix.
    return native.Matrix(data, len(data), rows, columns)


def _square(a: Sequence[int], n: int) -> native.Matrix:
    native.dimension(n, "n")
    return _matrix(a, n, n)


def _scratch(count: int) -> native.Buffer:
    if count > native.SIZE_MAX // 16 - 1:
        msg = "overflow"
        raise native.fault(msg, "work", "size overflow")
    data = (ct.c_uint8 * (16 * count + 15))()
    return native.Buffer(data, len(data))


def determinant(a: Sequence[int], n: int) -> int:
    """Return det(a) for an n by n matrix; all entries are dimensionless.

    Raise LinalgError on invalid input or LinalgOverflowError on overflow.
    The empty determinant is 1.

    >>> determinant([3, 8, 4, 6], n=2)
    -14
    """
    matrix = _square(a, n)
    work = _scratch(matrix.len)
    result, detail = native.Integer(), native.Detail()
    native.check(
        native.LIBRARY.rm_linalgsmall_determinant(matrix, work, ct.byref(result), ct.byref(detail)),
        detail,
    )
    return result.value()


def solve(a: Sequence[int], n: int, b: Sequence[int]) -> list[Fraction]:
    """Return the exact solution of a*x=b; entries have no physical units.

    Raise LinalgError for invalid inputs or a singular matrix, and
    LinalgOverflowError on overflow. Return an empty list for n=0.

    >>> solve([2], n=1, b=[3])
    [Fraction(3, 2)]
    """
    matrix = _square(a, n)
    rhs = native.entries(b, "b")
    if len(rhs) != n:
        msg = "length"
        raise native.fault(msg, "b", "wrong length")
    work = _scratch(n * (n + 1) + n)
    out = (native.Integer * n)()
    result, detail = native.Integer(), native.Detail()
    native.check(
        native.LIBRARY.rm_linalgsmall_solve(
            matrix,
            native.Input(rhs, len(rhs)),
            work,
            native.Integers(out, n),
            ct.byref(result),
            ct.byref(detail),
        ),
        detail,
    )
    return [Fraction(value.value(), result.value()) for value in out]


def _integer_output(matrix: native.Matrix, name: str, count: int) -> list[int]:
    work = _scratch(2 * matrix.len + count)
    out = (native.Integer * count)()
    detail = native.Detail()
    function = getattr(native.LIBRARY, "rm_linalgsmall_" + name)
    native.check(function(matrix, work, native.Integers(out, count), ct.byref(detail)), detail)
    return [value.value() for value in out]


def adjugate(a: Sequence[int], n: int) -> list[int]:
    """Return the row-major adjugate of dimensionless n by n integer matrix a.

    Singular matrices are valid. Raise LinalgError for invalid input and
    LinalgOverflowError on overflow.

    >>> adjugate([3, 8, 4, 6], n=2)
    [6, -8, -4, 3]
    """
    return _integer_output(_square(a, n), "adjugate", n * n)


def characteristic_polynomial(a: Sequence[int], n: int) -> list[int]:
    """Return det(x*I-a) coefficients, highest power first, with no physical units.

    Raise LinalgError for invalid input and LinalgOverflowError on overflow.
    The empty matrix gives [1].

    >>> characteristic_polynomial([3, 8, 4, 6], n=2)
    [1, -9, -14]
    """
    return _integer_output(_square(a, n), "characteristic_polynomial", n + 1)


def rank(a: Sequence[int], rows: int, columns: int) -> int:
    """Return rational rank of row-major a; dimensions count dimensionless entries.

    Raise LinalgError for invalid input and LinalgOverflowError on overflow.
    An empty matrix has rank zero.

    >>> rank([0, 2, 4, 0, 3, 6], rows=2, columns=3)
    1
    """
    matrix = _matrix(a, rows, columns)
    result, detail = ct.c_size_t(), native.Detail()
    native.check(
        native.LIBRARY.rm_linalgsmall_rank(
            matrix, _scratch(matrix.len), ct.byref(result), ct.byref(detail)
        ),
        detail,
    )
    return result.value


def rref(a: Sequence[int], rows: int, columns: int) -> list[Fraction]:
    """Return the row-major reduced row echelon form, with no physical units.

    Raise LinalgError for invalid input and LinalgOverflowError on overflow.
    Each returned Fraction is reduced and has a positive denominator.

    >>> rref([2, 3], rows=1, columns=2)
    [Fraction(1, 1), Fraction(3, 2)]
    """
    matrix = _matrix(a, rows, columns)
    out = (native.Rational * matrix.len)()
    result, detail = ct.c_size_t(), native.Detail()
    native.check(
        native.LIBRARY.rm_linalgsmall_rref(
            matrix,
            _scratch(2 * matrix.len),
            native.Rationals(out, matrix.len),
            ct.byref(result),
            ct.byref(detail),
        ),
        detail,
    )
    return [Fraction(value.numerator.value(), value.denominator.value()) for value in out]
