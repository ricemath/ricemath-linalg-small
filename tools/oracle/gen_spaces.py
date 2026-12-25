"""Make tests/fixtures/spaces.tsv: python3 -I tools/oracle/gen_spaces.py.

Exact reference values for inverse, null space, rank, least squares and definiteness. It
uses Python `fractions.Fraction` and its own elimination code; it does not call the crate.
Standard library only. It also adds its two lines to tests/fixtures/MANIFEST.
"""

import hashlib
import math
import random
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "tests" / "fixtures" / "spaces.tsv"
ROWS: list[str] = []


def num(x: Fraction) -> str:
    """Write a fraction as n or n/d."""
    return str(x.numerator) if x.denominator == 1 else f"{x.numerator}/{x.denominator}"


def row(name: str, args: list[object], value: str, error: str = "") -> None:
    """Add one fixture row."""
    ROWS.append("\t".join([name, ";".join(str(a) for a in args), error, value, ""]))


def flat(m: list[list[int]]) -> str:
    """Flatten a matrix with commas."""
    return ",".join(str(x) for r in m for x in r)


def rref(m: list[list[Fraction]]) -> tuple[list[list[Fraction]], list[int]]:
    """Gauss-Jordan elimination; give the reduced matrix and the pivot columns."""
    m = [r.copy() for r in m]
    pivots: list[int] = []
    r = 0
    for c in range(len(m[0])):
        p = next((i for i in range(r, len(m)) if m[i][c] != 0), None)
        if p is None:
            continue
        m[r], m[p] = m[p], m[r]
        m[r] = [x / m[r][c] for x in m[r]]
        for i in range(len(m)):
            if i != r and m[i][c] != 0:
                f = m[i][c]
                m[i] = [x - f * y for x, y in zip(m[i], m[r], strict=True)]
        pivots.append(c)
        r += 1
        if r == len(m):
            break
    return m, pivots


def fr(m: list[list[int]]) -> list[list[Fraction]]:
    """Convert an integer matrix to fractions."""
    return [[Fraction(x) for x in r] for r in m]


def nullspace_int(m: list[list[int]]) -> list[list[int]]:
    """Integer null space basis: scale by the lcm of the denominators, divide by the gcd."""
    red, piv = rref(fr(m))
    out = []
    for f in range(len(m[0])):
        if f in piv:
            continue
        v = [Fraction(0)] * len(m[0])
        v[f] = Fraction(1)
        for i, pc in enumerate(piv):
            v[pc] = -red[i][f]
        lcm = math.lcm(*(x.denominator for x in v))
        w = [int(x * lcm) for x in v]
        g = math.gcd(*w)
        out.append([x // g for x in w])
    return out


def inverse(m: list[list[int]]) -> list[list[Fraction]] | None:
    """Invert by Gauss-Jordan on [A | I]; None when singular."""
    n = len(m)
    unit = [[Fraction(int(i == j)) for j in range(n)] for i in range(n)]
    aug = [row_a + row_u for row_a, row_u in zip(fr(m), unit, strict=True)]
    red, piv = rref(aug)
    if piv[:n] != list(range(n)) or len(piv) < n:
        return None
    return [r[n:] for r in red[:n]]


def matmul(a: list[list[Fraction]], b: list[list[Fraction]]) -> list[list[Fraction]]:
    """Multiply two matrices of fractions."""
    cols = list(zip(*b, strict=True))
    return [[sum((x * y for x, y in zip(r, c, strict=True)), Fraction(0)) for c in cols] for r in a]


def rand_matrix(g: random.Random, r: int, c: int, size: int) -> list[list[int]]:
    """Make a random integer matrix."""
    return [[g.randint(-size, size) for _ in range(c)] for _ in range(r)]


def add_matrix_case(m: list[list[int]]) -> None:
    """Add the rank, the null space and (when square) the inverse rows of one matrix."""
    r, c = len(m), len(m[0])
    _, piv = rref(fr(m))
    row("rank_nullity", [r, c, flat(m)], f"{len(piv)},{c - len(piv)}")
    ns = nullspace_int(m)
    row("nullspace_integer", [r, c, flat(m)], "|".join(",".join(map(str, v)) for v in ns))
    if r == c:
        inv = inverse(m)
        if inv is None:
            row("inverse", [r, flat(m)], "", "Singular")
        else:
            row("inverse", [r, flat(m)], ",".join(num(x) for q in inv for x in q))


def matrix_cases(g: random.Random) -> list[list[list[int]]]:
    """Give the matrices of the null space and inverse rows."""
    cases = [rand_matrix(g, n, n, 9) for n in range(1, 9)]
    for n in range(2, 9):  # Hilbert matrices scaled to integers; integer inverse
        scale = math.lcm(*range(1, 2 * n))
        cases.append([[scale // (i + j + 1) for j in range(n)] for i in range(n)])
    shapes = [(2, 3), (3, 2), (2, 5), (5, 2), (3, 6), (6, 3), (4, 7), (7, 4)]
    shapes += [(1, 4), (4, 1), (5, 8), (8, 5)]
    cases += [rand_matrix(g, r, c, 9) for r, c in shapes]
    for r, k, c in ((3, 1, 3), (4, 2, 4), (5, 2, 5), (6, 3, 6), (4, 1, 6), (6, 2, 4), (8, 3, 8)):
        left, right = rand_matrix(g, r, k, 4), rand_matrix(g, k, c, 4)  # rank at most k
        cols = list(zip(*right, strict=True))
        cases.append([[sum(x * y for x, y in zip(a, b, strict=True)) for b in cols] for a in left])
    cases += [[[0, 0, 0], [0, 0, 0]], [[1, 2, 3], [2, 4, 6]]]
    cases += [rand_matrix(g, n, n, 1000) for n in range(2, 7)]
    return cases


def least_squares_cases(g: random.Random) -> None:
    """Add the least squares rows."""
    for r, c in ((3, 2), (4, 2), (5, 3), (6, 2), (4, 3), (7, 3), (3, 1), (8, 4), (5, 2), (6, 4)):
        a = rand_matrix(g, r, c, 9)
        b = [g.randint(-9, 9) for _ in range(r)]
        args = [r, c, flat(a), ",".join(map(str, b))]
        if len(rref(fr(a))[1]) < c:
            row("least_squares", args, "", "RankDeficient")
            continue
        at = [list(col) for col in zip(*a, strict=True)]
        gram = matmul(fr(at), fr(a))
        rhs = matmul(fr(at), [[Fraction(x)] for x in b])
        red, _ = rref([gr + rh for gr, rh in zip(gram, rhs, strict=True)])
        x = [red[i][c] for i in range(c)]
        res = [
            Fraction(b[i]) - sum((a[i][j] * x[j] for j in range(c)), Fraction(0))
            for i in range(r)
        ]
        norm = sum((v * v for v in res), Fraction(0))
        value = [",".join(num(v) for v in x), ",".join(num(v) for v in res), num(norm)]
        row("least_squares", args, "|".join(value))
    row("least_squares", [3, 2, "1,2,2,4,3,6", "1,2,3"], "", "RankDeficient")


def definite_cases(g: random.Random) -> None:
    """Add the positive definite rows: Gram matrices and random symmetric matrices."""
    for _ in range(12):
        n = g.randint(2, 6)
        b = rand_matrix(g, n, n, 4)
        sym = [[sum(b[k][i] * b[k][j] for k in range(n)) for j in range(n)] for i in range(n)]
        row("positive_definite", [n, flat(sym)], str(len(rref(fr(sym))[1]) == n).lower())
        for i in range(n):
            for j in range(i):
                sym[i][j] = sym[j][i] = g.randint(-5, 5)
        good = all(_leading(sym, k) > 0 for k in range(1, n + 1))
        row("positive_definite", [n, flat(sym)], str(good).lower())


def main() -> None:
    """Make the rows and write the fixture file and its MANIFEST lines."""
    g = random.Random(20261225)
    for m in matrix_cases(g):
        add_matrix_case(m)
    least_squares_cases(g)
    definite_cases(g)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    head = ["# generator: tools/oracle/gen_spaces.py", "function\targs\terror\tvalue\tscale"]
    OUT.write_text("\n".join(head + ROWS) + "\n", encoding="utf-8")
    manifest = OUT.parent / "MANIFEST"
    keep = [ln for ln in manifest.read_text().splitlines() if "spaces" not in ln]
    for path, count in ((OUT, len(ROWS)), (Path(__file__).resolve(), 0)):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        keep.append(f"{digest} {count} {path.relative_to(ROOT)}")
    manifest.write_text("\n".join(keep) + "\n", encoding="utf-8")


def _leading(m: list[list[int]], k: int) -> Fraction:
    """Give the leading principal minor of order k, by Fraction elimination."""
    a = [[Fraction(x) for x in r[:k]] for r in m[:k]]
    det = Fraction(1)
    for c in range(k):
        p = next((i for i in range(c, k) if a[i][c] != 0), None)
        if p is None:
            return Fraction(0)
        if p != c:
            a[c], a[p] = a[p], a[c]
            det = -det
        det *= a[c][c]
        for i in range(c + 1, k):
            f = a[i][c] / a[c][c]
            a[i] = [x - f * y for x, y in zip(a[i], a[c], strict=True)]
    return det


if __name__ == "__main__":
    main()
