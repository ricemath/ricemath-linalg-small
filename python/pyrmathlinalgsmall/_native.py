"""Private ctypes layouts for the C99 boundary."""

from __future__ import annotations

import ctypes as ct
from pathlib import Path
from typing import TYPE_CHECKING, Any

if TYPE_CHECKING:
    from collections.abc import Sequence


class LinalgError(ValueError):
    """An input error with its kind, argument name, and reason."""

    def __init__(self, kind: str, name: str, reason: str) -> None:
        """Store the C error fields and a readable message."""
        self.kind = kind
        self.name = name
        self.reason = reason
        super().__init__(f"{name}: {reason}")


class LinalgOverflowError(LinalgError, OverflowError):
    """An exact result, intermediate value, or input exceeds its integer range."""


class Integer(ct.Structure):
    """A signed 128-bit integer, in two words."""

    _fields_ = [("low", ct.c_uint64), ("high", ct.c_int64)]

    def value(self) -> int:
        """Decode a two's complement integer."""
        return int(self.high) * (1 << 64) + int(self.low)


class Rational(ct.Structure):
    """A reduced numerator and positive denominator."""

    _fields_ = [("numerator", Integer), ("denominator", Integer)]


class Matrix(ct.Structure):
    """A borrowed row-major matrix."""

    _fields_ = [
        ("data", ct.POINTER(ct.c_int64)),
        ("len", ct.c_size_t),
        ("rows", ct.c_size_t),
        ("columns", ct.c_size_t),
    ]


class Input(ct.Structure):
    """A borrowed right-hand side."""

    _fields_ = [("data", ct.POINTER(ct.c_int64)), ("len", ct.c_size_t)]


class Buffer(ct.Structure):
    """Private scratch bytes."""

    _fields_ = [("data", ct.POINTER(ct.c_uint8)), ("len", ct.c_size_t)]


class Integers(ct.Structure):
    """Private integer output."""

    _fields_ = [("data", ct.POINTER(Integer)), ("len", ct.c_size_t)]


class Rationals(ct.Structure):
    """Private rational output."""

    _fields_ = [("data", ct.POINTER(Rational)), ("len", ct.c_size_t)]


class Detail(ct.Structure):
    """Fixed-size UTF-8 error fields."""

    _fields_ = [("kind", ct.c_int32), ("argument", ct.c_char * 32), ("reason", ct.c_char * 96)]


def _load() -> ct.CDLL:
    """Load the packaged library, first from _lib/, then beside this module."""
    folder = Path(__file__).resolve().parent
    names = (
        "libricemath_linalg_small_capi.so",
        "libricemath_linalg_small_capi.dylib",
        "ricemath_linalg_small_capi.dll",
    )
    for path in (base / name for base in (folder / "_lib", folder) for name in names):
        if path.is_file():
            library = ct.CDLL(str(path))
            break
    else:
        message = "Packaged C library is missing. Build the wheel from the repository."
        raise ImportError(message)
    detail = ct.POINTER(Detail)
    scalar = ct.POINTER(Integer)
    count = ct.POINTER(ct.c_size_t)
    ratios = Rationals
    general: list[Any] = [Matrix, Input, ratios, ct.c_int64, ratios, count, detail]
    signatures: dict[str, list[Any]] = {
        "determinant": [Matrix, Buffer, scalar, detail],
        "solve": [Matrix, Input, Buffer, Integers, scalar, detail],
        "adjugate": [Matrix, Buffer, Integers, detail],
        "rank": [Matrix, Buffer, count, detail],
        "rref": [Matrix, Buffer, Rationals, count, detail],
        "characteristic_polynomial": [Matrix, Buffer, Integers, detail],
    }
    for name in (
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
    ):
        signatures[name] = general
    for name, arguments in signatures.items():
        symbol = ("rm_python_" if arguments is general else "rm_linalgsmall_") + name
        prototype = ct.CFUNCTYPE(ct.c_int32, *arguments)
        setattr(library, symbol, prototype((symbol, library)))
    return library


LIBRARY = _load()
SIZE_MAX = (1 << (8 * ct.sizeof(ct.c_size_t))) - 1


def dimension(value: int, name: str) -> int:
    """Reject dimensions before ctypes can wrap them."""
    if not isinstance(value, int) or isinstance(value, bool) or value < 0:
        msg = "input"
        raise fault(msg, name, "must be a nonnegative integer")
    if value > SIZE_MAX:
        msg = "overflow"
        raise fault(msg, name, "dimension does not fit size_t")
    return value


def entries(values: Sequence[int], name: str) -> ct.Array[ct.c_int64]:
    """Copy checked signed 64-bit entries into private memory."""
    copied = list(values)
    for value in copied:
        if not isinstance(value, int) or isinstance(value, bool):
            msg = "input"
            raise fault(msg, name, "entries must be integers")
        if not -(1 << 63) <= value < (1 << 63):
            msg = "overflow"
            raise fault(msg, name, "entry does not fit i64")
    return (ct.c_int64 * len(copied))(*copied)


def integer(value: int) -> Integer:
    """Encode a signed 128-bit integer; reject a value that does not fit."""
    if not -(1 << 127) <= value < (1 << 127):
        msg = "overflow"
        raise fault(msg, "x", "entry does not fit i128")
    return Integer(value & ((1 << 64) - 1), value >> 64)


def check(status: int, detail: Detail) -> None:
    """Raise the native detail without shared error state."""
    if status:
        kind = {1: "input", 2: "length", 3: "overflow", 4: "null", 5: "internal"}[status]
        error = LinalgOverflowError if status == 3 else LinalgError
        raise error(kind, detail.argument.decode(), detail.reason.decode())


def fault(kind: str, name: str, reason: str) -> LinalgError:
    """Construct structured errors for checks before a native call."""
    error = LinalgOverflowError if kind == "overflow" else LinalgError
    return error(kind, name, reason)
