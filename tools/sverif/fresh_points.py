"""Write tests/sverif/generated/fresh_points.tsv: oracle points that are not in tests/fixtures/.

Run: python3 -I tools/sverif/fresh_points.py [--upstream-src PATH]
The oracle modules of tools/oracle/ give the methods (Leibniz sums, Python `Fraction`
elimination); this script reads them and does not change them. The crate has no upstream code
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
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "oracle"))
oracle = importlib.import_module("gen_fixtures")  # the module only defines functions

OUT = ROOT / "tests" / "sverif" / "generated" / "fresh_points.tsv"
I128 = 2**127
DATE = "2026-12-26"


class Lcg:
    """A fixed-seed generator, so the file is the same at each run (not for secrets)."""

    def __init__(self, seed: int) -> None:
        """Start from a seed."""
        self.state = seed

    def randint(self, low: int, high: int) -> int:
        """Give an integer from low to high, both included."""
        self.state = (self.state * 6364136223846793005 + 1442695040888963407) % 2**64
        return low + (self.state >> 11) % (high - low + 1)


def known() -> set[tuple[str, str]]:
    """Give (function, matrix text) of every fixture row, for the equality check."""
    seen: set[tuple[str, str]] = set()
    for name in ("values.tsv", "spaces.tsv"):
        for line in (ROOT / "tests" / "fixtures" / name).read_text().splitlines()[2:]:
            c = line.split("\t")
            parts = c[1].split(";")
            seen.add((c[0], parts[-2] if c[0] == "solve" else parts[-1]))
    return seen


def text(items: list) -> str:
    """Give a list with commas."""
    return ",".join(str(x) for x in items)


def fits(v: int) -> bool:
    """Tell if an integer fits in i128."""
    return -I128 <= v < I128


def draw(rng: Lcg, n: int, size: int) -> list[int]:
    """Draw n*n entries from -size to size."""
    return [rng.randint(-size, size) for _ in range(n * n)]


def main() -> None:
    """Make the file."""
    parser = argparse.ArgumentParser()
    parser.add_argument("--upstream-src", default=None)
    args = parser.parse_args()
    try:
        import mpmath

        mp_version = mpmath.__version__
    except ImportError:
        print("SKIPPED: mpmath missing", file=sys.stderr)
        mp_version = "none"
    upstream = "none" if args.upstream_src is None else "given"
    rng = Lcg(20261226)
    seen = known()
    rows: list[str] = []

    def add(fn: str, r: int, c: int, a: list[int], b: list[int], err: str, val: object) -> None:
        key = (fn, text(a))
        if key in seen:
            return
        seen.add(key)
        v = text(val) if isinstance(val, list) else str(val)
        rows.append("\t".join([fn, str(r), str(c), text(a), text(b), err, v, "-"]))

    # Main range, ends of the entry range, and the singular regime change.
    for n in range(1, 8):
        for size in (2, 9, 100, 10**6, 2**40, 2**62):
            for _ in range(2):
                a = draw(rng, n, size)
                m = [a[i * n:(i + 1) * n] for i in range(n)]
                d = oracle.leibniz(m)
                add("determinant", n, n, a, [], "" if fits(d) else "overflow", d if fits(d) else "")
                if n <= 5 and size <= 2**40:
                    minors = [
                        (-1) ** (i + j)
                        * oracle.leibniz([[m[r][c] for c in range(n) if c != i] for r in range(n) if r != j])
                        for i in range(n)
                        for j in range(n)
                    ]
                    if all(fits(x) for x in minors):
                        add("adjugate", n, n, a, [], "", minors)
                    coeffs = [
                        (-1) ** k
                        * sum(
                            oracle.leibniz([[m[r][c] for c in keep] for r in keep])
                            for keep in itertools.combinations(range(n), k)
                        )
                        for k in range(n + 1)
                    ]
                    if all(fits(x) for x in coeffs):
                        add("characteristic_polynomial", n, n, a, [], "", coeffs)
                red, piv = oracle.reduce_rows(m)
                add("rank", n, n, a, [], "", len(piv))
                add("rref", n, n, a, [], "", [str(x) for row in red for x in row])
                b = [rng.randint(-50, 50) for _ in range(n)]
                if len(piv) == n and d != 0:
                    full, _ = oracle.reduce_rows([[*r, x] for r, x in zip(m, b, strict=True)])
                    x = [r[-1] for r in full]
                    den = math.lcm(*(v.denominator for v in x))
                    sol = [int(v * den) for v in x] + [den]
                    if all(fits(v) for v in sol):
                        add("solve", n, n, a, b, "", sol)
                elif n >= 2:
                    add("solve", n, n, a, b, "singular", "")
        # Regime change: a matrix of full rank next to one with a dependent row.
        a = draw(rng, n, 9)
        if n >= 2:
            m = [a[i * n:(i + 1) * n] for i in range(n)]
            if n > 2:
                m[-1] = [x + y for x, y in zip(m[0], m[1], strict=True)]
            else:
                m[-1] = [2 * x for x in m[0]]
            flat = [x for r in m for x in r]
            add("determinant", n, n, flat, [], "", oracle.leibniz(m))
            red, piv = oracle.reduce_rows(m)
            add("rank", n, n, flat, [], "", len(piv))
            add("rref", n, n, flat, [], "", [str(x) for row in red for x in row])
            add("solve", n, n, flat, [rng.randint(-9, 9) for _ in range(n)], "singular", "")
    # Rectangular matrices.
    for r, c in ((1, 5), (5, 1), (2, 6), (6, 2), (3, 7), (7, 3), (4, 4), (7, 7)):
        for size in (1, 5, 1000):
            a = [rng.randint(-size, size) for _ in range(r * c)]
            m = [a[i * c:(i + 1) * c] for i in range(r)]
            red, piv = oracle.reduce_rows(m)
            add("rank", r, c, a, [], "", len(piv))
            add("rref", r, c, a, [], "", [str(x) for row in red for x in row])
    # Overflow end: a diagonal matrix with product above 2^127 and one at 2^124.
    add("determinant", 3, 3, [2**62, 0, 0, 0, 2**62, 0, 0, 0, 2**62], [], "overflow", "")
    add("determinant", 2, 2, [2**62, 0, 0, 2**62], [], "", 2**124)
    add("determinant", 2, 2, [2**63 - 1, 0, 0, -(2**63)], [], "", -((2**63 - 1) * 2**63))

    head = f"# generator: tools/sverif/fresh_points.py {DATE} mpmath {mp_version} upstream {upstream}"
    cols = "function\trows\tcolumns\ta\tb\terror\toracle\tupstream"
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join([head, cols, *rows]) + "\n", encoding="utf-8")
    print(f"{len(rows)} rows")


if __name__ == "__main__":
    main()
