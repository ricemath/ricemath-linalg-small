"""Write tests/fixtures/values.tsv and its MANIFEST: python3 -I tools/oracle/gen_fixtures.py.

The generator sums over all permutations (the definition of the determinant) and eliminates with
Python `Fraction`. The seed uses another method: Bareiss.
Columns: function, args, error, value, scale. Arguments are separated by a semicolon and list
items by a comma. No route calls the crate.
"""

import hashlib
import itertools
import math
import platform
import random
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "tests" / "fixtures" / "values.tsv"
ROWS: list[str] = []


def text(value: object) -> str:
    """Give the text of an argument: a list becomes items with commas."""
    if isinstance(value, (list, tuple)):
        return ",".join(text(v) for v in value)
    if isinstance(value, float):
        return repr(value)
    return str(value)


def row(name: str, args: list[object], value: object, *, error: str = "", scale: str = "") -> None:
    """Add one fixture row."""
    joined = ";".join(text(a) for a in args)
    ROWS.append("\t".join([name, joined, error, text(value), scale]))


Matrix = list[list[Fraction]]


def sample() -> list[list[list[int]]]:
    """Give square test matrices: fixed ones and random ones, some without an inverse."""
    chance = random.Random(20261222)
    found = [[[0]], [[7]], [[0, 1], [1, 0]], [[1, 2], [2, 4]], [[3, 8], [4, 6]]]
    for n in range(1, 7):
        for size in (3, 50, 10**6 if n <= 3 else 1000):
            for _ in range(4):
                m = [[chance.randint(-size, size) for _ in range(n)] for _ in range(n)]
                found.append(m)
        if n > 2:
            m = [[chance.randint(-9, 9) for _ in range(n)] for _ in range(n)]
            m[-1] = [a + b for a, b in zip(m[0], m[1], strict=True)]
            found.append(m)
    return found


def flat(m: list[list[int]]) -> list[int]:
    """Give the items row by row."""
    return [x for r in m for x in r]


def leibniz(m: list[list[int]]) -> int:
    """Sum over all permutations: the definition of the determinant."""
    n, total = len(m), 0
    for p in itertools.permutations(range(n)):
        swaps = sum(p[i] > p[j] for i, j in itertools.combinations(range(n), 2))
        total += (-1) ** swaps * math.prod(m[i][p[i]] for i in range(n))
    return total


def reduce_rows(m: list[list[int]]) -> tuple[Matrix, list[int]]:
    """Give the reduced row echelon form over the rationals, and the pivot columns."""
    a = [[Fraction(x) for x in r] for r in m]
    pivots: list[int] = []
    for c in range(len(a[0])):
        r = len(pivots)
        found = next((i for i in range(r, len(a)) if a[i][c]), None)
        if found is None:
            continue
        a[r], a[found] = a[found], a[r]
        a[r] = [x / a[r][c] for x in a[r]]
        for i in range(len(a)):
            if i != r:
                a[i] = [x - a[i][c] * y for x, y in zip(a[i], a[r], strict=True)]
        pivots.append(c)
    return a, pivots


def square() -> None:
    """Give the determinant, adjugate and characteristic polynomial from sums over permutations."""
    for m in sample():
        n = len(m)
        row("determinant", [n, flat(m)], leibniz(m))
        if n <= 5:
            minors = [
                (-1) ** (i + j)
                * leibniz([[m[r][c] for c in range(n) if c != i] for r in range(n) if r != j])
                for i in range(n)
                for j in range(n)
            ]
            row("adjugate", [n, flat(m)], minors)
            sums = [
                (-1) ** k
                * sum(
                    leibniz([[m[r][c] for c in keep] for r in keep])
                    for keep in itertools.combinations(range(n), k)
                )
                for k in range(n + 1)
            ]
            row("characteristic_polynomial", [n, flat(m)], sums)
    big = [[2**62 if i == j else 1 for j in range(6)] for i in range(6)]
    row("determinant", [6, flat(big)], "", error="overflow")


def systems() -> None:
    """Give the rank, the reduced form and the solution over one common denominator."""
    chance = random.Random(7)
    for m in sample():
        n = len(m)
        reduced, pivots = reduce_rows(m)
        row("rank", [n, n, flat(m)], len(pivots))
        row("rref", [n, n, flat(m)], [x for r in reduced for x in r])
        b = [chance.randint(-20, 20) for _ in range(n)]
        if len(pivots) < n:
            row("solve", [n, flat(m), b], "", error="singular")
            continue
        full, _ = reduce_rows([[*r, x] for r, x in zip(m, b, strict=True)])
        x = [r[-1] for r in full]
        under = math.lcm(*(v.denominator for v in x))
        row("solve", [n, flat(m), b], [*(int(v * under) for v in x), under])
    for r, c in ((2, 4), (4, 2), (3, 5), (5, 3)):
        for _ in range(5):
            m = [[chance.randint(-3, 3) for _ in range(c)] for _ in range(r)]
            reduced, pivots = reduce_rows(m)
            row("rank", [r, c, flat(m)], len(pivots))
            row("rref", [r, c, flat(m)], [x for line in reduced for x in line])


GROUPS = (square, systems)


def main() -> None:
    """Make every group of rows and write the two files."""
    for group in GROUPS:
        group()
    made_with = f"Python {platform.python_version()}"
    head = [
        f"# generator: tools/oracle/gen_fixtures.py ({made_with})",
        "function\targs\terror\tvalue\tscale",
    ]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(head + ROWS) + "\n", encoding="utf-8")
    lines = ["# sha256, data rows, file"]
    for path, count in ((OUT, len(ROWS)), (Path(__file__).resolve(), 0)):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"{digest} {count} {path.relative_to(ROOT)}")
    (OUT.parent / "MANIFEST").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
