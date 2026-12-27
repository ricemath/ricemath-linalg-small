"""Write tests/sverif/generated/fresh_points.tsv: oracle points that are not in tests/fixtures/.

Run: python3 -I tools/sverif/fresh_points.py [--upstream-src PATH]
The oracle module of tools/oracle/ gives the methods (Leibniz sums, Python `Fraction`
elimination); this script reads it and does not change it. The crate has no upstream code
(PROVENANCE.md), so the upstream column holds `-` unless `--upstream-src` names a source.
Columns: function, rows, columns, a, b, error, oracle, upstream. A list has commas.
The values are exact integers or fractions: there is no rounding, so the "17 digits" of a float
oracle do not apply. mpmath only gives the version in the first line.
"""

import argparse
import importlib
import itertools
import math
import sys
from collections.abc import Iterable
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "oracle"))
oracle = importlib.import_module("gen_fixtures")  # the module only defines functions
spaces = importlib.import_module("gen_spaces")

OUT = ROOT / "tests" / "sverif" / "generated" / "fresh_points.tsv"
I128 = 2**127
DATE = "2026-12-26"
Row = tuple[str, int, int, list[int], list[int], str, object]


class Lcg:
    """A fixed-seed generator, so the file is the same at each run (not for secrets)."""

    def __init__(self, seed: int) -> None:
        """Start from a seed."""
        self.state = seed

    def randint(self, low: int, high: int) -> int:
        """Give an integer from low to high, both included."""
        self.state = (self.state * 6364136223846793005 + 1442695040888963407) % 2**64
        return low + (self.state >> 11) % (high - low + 1)


def text(items: Iterable) -> str:
    """Give a list with commas."""
    return ",".join(str(x) for x in items)


def flat(mat: Iterable) -> str:
    """Give the entries of a matrix, row by row, as one text."""
    return text(fstr(q) for q in itertools.chain.from_iterable(mat))


def fits(v: int) -> bool:
    """Tell if an integer fits in i128."""
    return -I128 <= v < I128


class Sink:
    """The rows to write, and the inputs that are fixtures or already written."""

    def __init__(self) -> None:
        """Read the inputs of the fixtures."""
        self.seen: set[tuple[str, str]] = set()
        for name in ("values.tsv", "spaces.tsv"):
            for line in (ROOT / "tests" / "fixtures" / name).read_text().splitlines()[2:]:
                c = line.split("\t")
                parts = c[1].split(";")
                self.seen.add((c[0], parts[-2] if c[0] == "solve" else parts[-1]))
        self.rows: list[str] = []

    def add(self, row: Row) -> None:
        """Add one row unless its input is known."""
        fn, r, c, a, b, err, val = row
        if (fn, text(a)) in self.seen:
            return
        self.seen.add((fn, text(a)))
        v = text(val) if isinstance(val, list) else str(val)
        self.rows.append("\t".join([fn, str(r), str(c), text(a), text(b), err, v, "-"]))


def split(a: list[int], r: int, c: int) -> list[list[int]]:
    """Give the rows of a flat matrix."""
    return [a[i * c : (i + 1) * c] for i in range(r)]


def minors(m: list[list[int]]) -> list[int]:
    """Give the adjugate by Leibniz minors."""
    n = len(m)
    return [
        (-1) ** (i + j)
        * oracle.leibniz([[m[r][c] for c in range(n) if c != i] for r in range(n) if r != j])
        for i in range(n)
        for j in range(n)
    ]


def coefficients(m: list[list[int]]) -> list[int]:
    """Give the characteristic polynomial by sums of principal minors."""
    n = len(m)
    return [
        (-1) ** k
        * sum(
            oracle.leibniz([[m[r][c] for c in keep] for r in keep])
            for keep in itertools.combinations(range(n), k)
        )
        for k in range(n + 1)
    ]


def square_rows(sink: Sink, a: list[int], n: int, rng: Lcg) -> None:
    """Add the rows of the square functions for one matrix."""
    m = split(a, n, n)
    d = oracle.leibniz(m)
    sink.add(("determinant", n, n, a, [], "" if fits(d) else "overflow", d if fits(d) else ""))
    if n <= 5 and max(abs(x) for x in a) <= 2**40:
        adj = minors(m)
        if all(fits(x) for x in adj):
            sink.add(("adjugate", n, n, a, [], "", adj))
        coeffs = coefficients(m)
        if all(fits(x) for x in coeffs):
            sink.add(("characteristic_polynomial", n, n, a, [], "", coeffs))
    rect_rows(sink, a, n, n)
    if n <= 4 and max(abs(x) for x in a) <= 100:
        inv = spaces.inverse(m)
        if inv is not None:
            sink.add(("inverse", n, n, a, [], "", [str(x) for row in inv for x in row]))
        sink.add(("trace", n, n, a, [], "", sum(m[i][i] for i in range(n))))
        transposed = [m[j][i] for i in range(n) for j in range(n)]
        sink.add(("transpose", n, n, a, [], "", transposed))
        sink.add(("is_symmetric", n, n, a, [], "", int(a == transposed)))
        positive = a == transposed and all(
            oracle.leibniz([row[:k] for row in m[:k]]) > 0 for k in range(1, n + 1)
        )
        sink.add(("is_positive_definite_exact", n, n, a, [], "", int(positive)))
    b = [rng.randint(-50, 50) for _ in range(n)]
    if d != 0:
        full, _ = oracle.reduce_rows([[*r, x] for r, x in zip(m, b, strict=True)])
        x = [r[-1] for r in full]
        den = math.lcm(*(v.denominator for v in x))
        sol = [int(v * den) for v in x] + [den]
        if all(fits(v) for v in sol):
            sink.add(("solve", n, n, a, b, "", sol))
    elif n >= 2:
        sink.add(("solve", n, n, a, b, "singular", ""))


def rect_rows(sink: Sink, a: list[int], r: int, c: int) -> None:
    """Add the rank and rref rows for one rectangular matrix."""
    red, piv = oracle.reduce_rows(split(a, r, c))
    sink.add(("rank", r, c, a, [], "", len(piv)))
    sink.add(("rref", r, c, a, [], "", [str(x) for row in red for x in row]))


def main_range(sink: Sink, rng: Lcg) -> None:
    """Add points inside the range and near the ends of the entry range."""
    for n in range(1, 8):
        for size in (2, 9, 100, 10**6, 2**40, 2**62):
            for _ in range(2):
                a = [rng.randint(-size, size) for _ in range(n * n)]
                square_rows(sink, a, n, rng)


def regime_change(sink: Sink, rng: Lcg) -> None:
    """Add a matrix with a dependent row, next to the full-rank ones above."""
    for n in range(2, 8):
        m = split([rng.randint(-9, 9) for _ in range(n * n)], n, n)
        if n > 2:
            m[-1] = [x + y for x, y in zip(m[0], m[1], strict=True)]
        else:
            m[-1] = [2 * x for x in m[0]]
        square_rows(sink, list(itertools.chain.from_iterable(m)), n, rng)


def rectangular(sink: Sink, rng: Lcg) -> None:
    """Add rectangular matrices."""
    for r, c in ((1, 5), (5, 1), (2, 6), (6, 2), (3, 7), (7, 3), (4, 4), (7, 7)):
        for size in (1, 5, 1000):
            rect_rows(sink, [rng.randint(-size, size) for _ in range(r * c)], r, c)


def range_ends(sink: Sink) -> None:
    """Add diagonal matrices at the end of the i128 range."""
    sink.add(("determinant", 3, 3, [2**62, 0, 0, 0, 2**62, 0, 0, 0, 2**62], [], "overflow", ""))
    sink.add(("determinant", 2, 2, [2**62, 0, 0, 2**62], [], "", 2**124))
    sink.add(("determinant", 2, 2, [2**63 - 1, 0, 0, -(2**63)], [], "", -((2**63 - 1) * 2**63)))


def fstr(x: Fraction) -> str:
    """Give an integer or a reduced fraction as text."""
    return str(x.numerator) if x.denominator == 1 else f"{x.numerator}/{x.denominator}"


def put(sink: Sink, fn: str, m: list[list[int]], b: list[int], tail: tuple[str, str]) -> None:
    """Add a spaces row; the key is the matrix and the right side."""
    key = (fn, text([*itertools.chain.from_iterable(m), "|", *b]))
    if key in sink.seen:
        return
    sink.seen.add(key)
    a = list(itertools.chain.from_iterable(m))
    err, val = tail
    sink.rows.append("\t".join([fn, str(len(m)), str(len(m[0])), text(a), text(b), err, val, "-"]))


def fresh_spaces(sink: Sink, rng: Lcg) -> None:
    """Add column space, row space, null space, general solution, least squares, projection."""
    for r, c in ((2, 2), (3, 3), (2, 4), (4, 2), (3, 5), (5, 3), (4, 4), (1, 3), (3, 1), (5, 5)):
        for size in (2, 6):
            m = [[rng.randint(-size, size) for _ in range(c)] for _ in range(r)]
            if size == 2 and r >= 2 and c >= 2:
                m[-1] = [x + y for x, y in zip(m[0], m[1 if r > 2 else 0], strict=True)]
            red, piv = spaces.rref(spaces.fr(m))
            cols = [m[i][j] for j in piv for i in range(r)]
            put(sink, "sv_colspace", m, [], ("", text(cols)))
            rows_ = [fstr(x) for x in itertools.chain.from_iterable(red[: len(piv)])]
            put(sink, "sv_rowspace", m, [], ("", text(rows_)))
            null = list(itertools.chain.from_iterable(spaces.nullspace_int(m)))
            put(sink, "sv_nullspace", m, [], ("", text(null)))
            b = [rng.randint(-9, 9) for _ in range(r)]
            if size == 6:
                x0 = [rng.randint(-3, 3) for _ in range(c)]
                b = [sum(m[i][j] * x0[j] for j in range(c)) for i in range(r)]
            rows_b = zip(m, b, strict=True)
            aug, apiv = spaces.rref([[*map(Fraction, row), Fraction(bi)] for row, bi in rows_b])
            if c in apiv:
                put(sink, "sv_general", m, b, ("inconsistent", ""))
            else:
                part = [Fraction(0)] * c
                for i, pc in enumerate(apiv):
                    part[pc] = aug[i][-1]
                basis = spaces.nullspace_int(m)
                val = text(fstr(x) for x in part) + "|" + text(itertools.chain.from_iterable(basis))
                put(sink, "sv_general", m, b, ("", val))
            if r >= c and len(piv) == c:
                fm = spaces.fr(m)
                at = [[fm[i][j] for i in range(r)] for j in range(c)]
                gram_inv = spaces.inverse([[int(x) for x in row] for row in spaces.matmul(at, fm)])
                if gram_inv is None:
                    continue
                atb = [sum((at[j][i] * b[i] for i in range(r)), Fraction(0)) for j in range(c)]
                dot = [zip(gi, atb, strict=True) for gi in gram_inv]
                x = [sum((g * t for g, t in pairs), Fraction(0)) for pairs in dot]
                ax = [sum((fm[i][j] * x[j] for j in range(c)), Fraction(0)) for i in range(r)]
                res = [Fraction(b[i]) - ax[i] for i in range(r)]
                norm = sum((q * q for q in res), Fraction(0))
                lsq = "|".join([text(map(fstr, x)), text(map(fstr, res)), fstr(norm)])
                put(sink, "sv_lsq", m, b, ("", lsq))
                proj = spaces.matmul(spaces.matmul(fm, gram_inv), at)
                put(sink, "sv_proj", m, [], ("", flat(proj)))
            elif r >= c:
                put(sink, "sv_proj", m, [], ("rank_deficient", ""))
                put(sink, "sv_lsq", m, b, ("rank_deficient", ""))


def powers(sink: Sink, rng: Lcg) -> None:
    """Add powers 0 to 12 of small matrices (the power is in column b), and singular edge cases."""
    for n in range(1, 5):
        for k in range(2):
            m = [[rng.randint(-2, 2) for _ in range(n)] for _ in range(n)]
            if k == 1 and n > 1:
                m[-1] = m[0].copy()
            cur = [[Fraction(int(i == j)) for j in range(n)] for i in range(n)]
            for e in range(13):
                put(sink, "sv_power", m, [e], ("", flat(cur)))
                cur = spaces.matmul(cur, spaces.fr(m))
            inv = spaces.inverse(m)
            if inv is None:
                put(sink, "sv_power", m, [-1], ("singular", ""))
            else:
                sq = spaces.matmul(inv, inv)
                put(sink, "sv_power", m, [-2], ("", flat(sq)))


def i128_edges(sink: Sink) -> None:
    """Add a determinant that is exactly i128::MAX, and one that is out of range."""
    a, b, c = 2**63 - 1, 6, 3074457345618258603
    for x, y, z, err in ((a, b, c, ""), (2**62, 2**62, 8, "overflow")):
        m = [[x, 1, 0], [0, y, 1], [1, 0, z]]
        d = oracle.leibniz(m)
        assert (d == 2**127 - 1) if not err else not fits(d), d
        put(sink, "sv_det_edge", m, [], (err, "" if err else str(d)))


def products(sink: Sink, rng: Lcg) -> None:
    """Add products of non-square shapes (a is r by k, b is k by c) and identity matrices."""
    for r, k, c in ((1, 1, 1), (2, 3, 4), (4, 3, 2), (1, 5, 1), (5, 1, 5), (3, 3, 3), (7, 7, 7)):
        for size in (3, 1000):
            ma = [[rng.randint(-size, size) for _ in range(k)] for _ in range(r)]
            mb = [[rng.randint(-size, size) for _ in range(c)] for _ in range(k)]
            prod = [
                sum(ma[i][t] * mb[t][j] for t in range(k)) for i in range(r) for j in range(c)
            ]
            a, b = list(itertools.chain.from_iterable(ma)), list(itertools.chain.from_iterable(mb))
            sink.add(("sv_multiply", r, c, a, b, "", prod))
    for n in range(1, 8):
        ident = [int(i == j) for i in range(n) for j in range(n)]
        sink.rows.append("\t".join(["sv_identity", str(n), str(n), "", "", "", text(ident), "-"]))


def mpmath_version() -> str:
    """Give the mpmath version, or `none` with a SKIPPED note."""
    try:
        mpmath = importlib.import_module("mpmath")
    except ImportError:
        print("SKIPPED: mpmath missing", file=sys.stderr)
        return "none"
    return str(mpmath.__version__)


def main() -> None:
    """Make the file."""
    parser = argparse.ArgumentParser()
    parser.add_argument("--upstream-src", default=None)
    args = parser.parse_args()
    upstream = "none" if args.upstream_src is None else "given"
    rng, sink = Lcg(20261226), Sink()
    main_range(sink, rng)
    regime_change(sink, rng)
    rectangular(sink, rng)
    range_ends(sink)
    fresh_spaces(sink, rng)
    powers(sink, rng)
    i128_edges(sink)
    products(sink, rng)
    tool = "tools/sverif/fresh_points.py"
    head = f"# generator: {tool} {DATE} mpmath {mpmath_version()} upstream {upstream}"
    cols = "function\trows\tcolumns\ta\tb\terror\toracle\tupstream"
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join([head, cols, *sink.rows]) + "\n", encoding="utf-8")
    print(f"{len(sink.rows)} rows")


if __name__ == "__main__":
    main()
