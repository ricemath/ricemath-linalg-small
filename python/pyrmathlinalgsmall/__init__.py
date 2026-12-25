"""Exact linear algebra over dimensionless signed 64-bit integer entries.

Matrices use flat row-major lists. Results are exact up to signed 128-bit
intermediate values. Invalid inputs raise LinalgError; range errors raise
LinalgOverflowError. No caller buffers or runtime dependencies are required.
"""

import ctypes as ct
from collections.abc import Sequence
from fractions import Fraction

from . import _native as native
from ._native import LinalgError, LinalgOverflowError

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


_NEW_NAMES = [
    "inverse",
    "inverse_with_determinant",
    "matrix_power",
    "trace",
    "transpose",
    "multiply",
    "identity",
    "is_symmetric",
    "is_positive_definite_exact",
    "nullspace",
    "nullspace_integer",
    "column_space",
    "row_space",
    "rank_nullity",
    "solve_general",
    "least_squares_exact",
    "residual_exact",
    "projection_matrix",
]
__all__ += _NEW_NAMES
_LIMIT = 1 << 26


def _call(
    name: str,
    shape: tuple[Sequence[int], int, int],
    capacity: int,
    extra: tuple[Sequence[int], Sequence[Fraction], int] = ((), (), 0),
) -> tuple[list[Fraction], int]:
    """Call one exact C entry point; return its rationals and its primary count."""
    a, rows, columns = shape
    b, x, param = extra
    matrix = _matrix(a, rows, columns)
    rhs = native.entries(b, "b")
    if capacity > _LIMIT:
        msg = "overflow"
        raise native.fault(msg, "out", "result too large")
    xs = (native.Rational * len(x))(
        *[native.Rational(native.integer(v.numerator), native.integer(v.denominator)) for v in x]
    )
    out = (native.Rational * capacity)()
    counts, detail = (ct.c_size_t * 2)(), native.Detail()
    function = getattr(native.LIBRARY, "rm_linalgsmall_" + name)
    native.check(
        function(
            matrix,
            native.Input(rhs, len(rhs)),
            native.Rationals(xs, len(xs)),
            param,
            native.Rationals(out, capacity),
            counts,
            ct.byref(detail),
        ),
        detail,
    )
    values = [
        Fraction(v.numerator.value(), v.denominator.value()) for v in list(out)[: counts[1]]
    ]
    return values, counts[0]


def _whole(values: Sequence[Fraction]) -> list[int]:
    return [v.numerator for v in values]


def _rows(values: Sequence[Fraction], count: int, width: int) -> list[list[Fraction]]:
    return [list(values[i * width : (i + 1) * width]) for i in range(count)]


def _fill(target: list[Fraction] | None, values: list[Fraction]) -> None:
    if target is not None:
        target[:] = values


def inverse(a: Sequence[int], n: int) -> list[Fraction]:
    """Return the exact row-major inverse of the dimensionless n by n matrix a.

    Raise LinalgError when a is singular, not square, empty or of wrong length, and
    LinalgOverflowError on overflow.

    >>> inverse([2, 1, 5, 3], n=2)
    [Fraction(3, 1), Fraction(-1, 1), Fraction(-5, 1), Fraction(2, 1)]
    """
    return _call("inverse", (a, n, n), n * n)[0]


def inverse_with_determinant(
    a: Sequence[int], n: int, det_work: list[int] | None = None
) -> tuple[list[Fraction], int]:
    """Return the exact inverse of a and det(a); det_work is accepted and ignored.

    Errors are those of inverse.

    >>> inverse_with_determinant([2, 1, 5, 3], n=2)[1]
    1
    """
    del det_work
    values, _ = _call("inverse_with_determinant", (a, n, n), n * n + 1)
    return values[:-1], values[-1].numerator


def matrix_power(a: Sequence[int], n: int, power: int) -> list[Fraction]:
    """Return a**power for an n by n dimensionless matrix; a negative power uses the inverse.

    Raise LinalgError for a singular matrix with a negative power and
    LinalgOverflowError on overflow.

    >>> matrix_power([1, 1, 1, 0], n=2, power=10)
    [Fraction(89, 1), Fraction(55, 1), Fraction(55, 1), Fraction(34, 1)]
    """
    return _call("matrix_power", (a, n, n), n * n, ((), (), power))[0]


def trace(a: Sequence[int], n: int) -> int:
    """Return the sum of the diagonal of the dimensionless n by n matrix a.

    >>> trace([1, 2, 3, 4], n=2)
    5
    """
    return _call("trace", (a, n, n), 1)[0][0].numerator


def transpose(a: Sequence[int], rows: int, columns: int) -> list[int]:
    """Return the row-major transpose of the dimensionless rows by columns matrix a.

    >>> transpose([1, 2, 3, 4, 5, 6], rows=2, columns=3)
    [1, 4, 2, 5, 3, 6]
    """
    return _whole(_call("transpose", (a, rows, columns), rows * columns)[0])


def multiply(a: Sequence[Sequence[int]], b: Sequence[Sequence[int]]) -> list[int]:
    """Return the exact row-major product of two matrices given as lists of rows.

    Raise LinalgError for ragged rows or when the inner sizes differ.

    >>> multiply([[1, 2], [3, 4]], [[5], [6]])
    [17, 39]
    """
    r, k = len(a), len(a[0]) if a else 0
    c = len(b[0]) if b else 0
    if any(len(row) != k for row in a) or len(b) != k or any(len(row) != c for row in b):
        msg = "length"
        raise native.fault(msg, "b", "wrong length")
    flat_a = [v for row in a for v in row]
    flat_b = [v for row in b for v in row]
    return _whole(_call("multiply", (flat_a, r, k), r * c, (flat_b, (), c))[0])


def identity(n: int) -> list[int]:
    """Return the row-major n by n identity matrix.

    >>> identity(2)
    [1, 0, 0, 1]
    """
    native.dimension(n, "n")
    return _whole(_call("identity", ((), 0, 0), n * n, ((), (), n))[0])


def is_symmetric(a: Sequence[int], n: int) -> bool:
    """Return whether the n by n matrix a equals its transpose.

    >>> is_symmetric([1, 2, 2, 1], n=2)
    True
    """
    return _call("is_symmetric", (a, n, n), 0)[1] == 1


def is_positive_definite_exact(a: Sequence[int], n: int) -> bool:
    """Return whether the n by n matrix a is symmetric positive definite, exactly.

    >>> is_positive_definite_exact([2, -1, -1, 2], n=2)
    True
    >>> is_positive_definite_exact([1, 2, 2, 1], n=2)
    False
    """
    return _call("is_positive_definite_exact", (a, n, n), 0)[1] == 1


def nullspace(a: Sequence[int], rows: int, columns: int) -> list[list[Fraction]]:
    """Return a basis of the null space of a: one vector for each free column.

    >>> nullspace([1, 2, 3, 2, 4, 6], rows=2, columns=3)[0]
    [Fraction(-2, 1), Fraction(1, 1), Fraction(0, 1)]
    """
    values, count = _call("nullspace", (a, rows, columns), columns * columns)
    return _rows(values, count, columns)


def nullspace_integer(a: Sequence[int], rows: int, columns: int) -> list[list[int]]:
    """Return a null space basis of a with whole-number vectors in lowest terms.

    >>> nullspace_integer([2, 4, 1, 2], rows=2, columns=2)
    [[-2, 1]]
    """
    values, count = _call("nullspace_integer", (a, rows, columns), columns * columns)
    return [_whole(v) for v in _rows(values, count, columns)]


def column_space(a: Sequence[int], rows: int, columns: int) -> list[list[int]]:
    """Return the pivot columns of a itself, a basis of its column space.

    >>> column_space([1, 2, 3, 2, 4, 6], rows=2, columns=3)
    [[1, 2]]
    """
    values, count = _call("column_space", (a, rows, columns), rows * columns)
    return [_whole(v) for v in _rows(values, count, rows)]


def row_space(a: Sequence[int], rows: int, columns: int) -> list[list[Fraction]]:
    """Return the nonzero rows of the reduced row echelon form of a.

    >>> row_space([2, 4, 6, 1, 2, 3], rows=2, columns=3)[0][0]
    Fraction(1, 1)
    """
    values, count = _call("row_space", (a, rows, columns), rows * columns)
    return _rows(values, count, columns)


def rank_nullity(a: Sequence[int], rows: int, columns: int) -> tuple[int, int]:
    """Return (rank, nullity) of the rows by columns matrix a.

    >>> rank_nullity([1, 2, 3, 2, 4, 6], rows=2, columns=3)
    (1, 2)
    """
    values, rank = _call("rank_nullity", (a, rows, columns), 1)
    return rank, values[0].numerator


def solve_general(
    a: Sequence[int],
    rows: int,
    columns: int,
    b: Sequence[int],
    particular: list[Fraction] | None = None,
    basis: list[Fraction] | None = None,
) -> tuple[list[Fraction], list[list[Fraction]]] | None:
    """Return (particular solution, null space basis) of a*x=b, or None if inconsistent.

    The free unknowns of the particular solution are 0. When given, the lists
    particular and basis (flat, vector after vector) are replaced by the result.

    >>> solve_general([1, 2, 3, 2, 4, 6], rows=2, columns=3, b=[6, 12])[0][0]
    Fraction(6, 1)
    >>> solve_general([1, 2, 3, 2, 4, 6], rows=2, columns=3, b=[6, 13]) is None
    True
    """
    rhs = native.entries(b, "b")
    values, count = _call(
        "solve_general", (a, rows, columns), columns + columns * columns, (rhs, (), 0)
    )
    if count == 0:
        return None
    _fill(particular, values[:columns])
    _fill(basis, values[columns:])
    return values[:columns], _rows(values[columns:], count - 1, columns)


def least_squares_exact(
    a: Sequence[int],
    rows: int,
    columns: int,
    b: Sequence[int],
    gram: list[int] | None = None,
) -> list[Fraction]:
    """Return the exact least-squares x of a*x=b; gram is accepted and ignored.

    Raise LinalgError when a has no full column rank.

    >>> least_squares_exact([1, 0, 1, 1, 1, 2], rows=3, columns=2, b=[1, 2, 4])
    [Fraction(5, 6), Fraction(3, 2)]
    """
    del gram
    return _call("least_squares_exact", (a, rows, columns), columns, (b, (), 0))[0]


def residual_exact(
    a: Sequence[int],
    rows: int,
    columns: int,
    b: Sequence[int],
    x: Sequence[Fraction],
) -> tuple[list[Fraction], Fraction]:
    """Return (b - a*x, its squared norm) for the exact vector x.

    >>> residual_exact([1, 0, 1, 1, 1, 2], 3, 2, [1, 2, 4], [Fraction(5, 6), Fraction(3, 2)])[1]
    Fraction(1, 6)
    """
    values, _ = _call("residual_exact", (a, rows, columns), rows + 1, (b, x, 0))
    return values[:-1], values[-1]


def projection_matrix(
    a: Sequence[int], rows: int, columns: int, gram: list[int] | None = None
) -> list[Fraction]:
    """Return the rows by rows projection matrix a*(a'a)^-1*a'; gram is accepted and ignored.

    >>> projection_matrix([1, 1], rows=2, columns=1)
    [Fraction(1, 2), Fraction(1, 2), Fraction(1, 2), Fraction(1, 2)]
    """
    del gram
    return _call("projection_matrix", (a, rows, columns), rows * rows)[0]
