"""Check the examples page: python3 -I tools/check_examples.py [--self-test] [OUTPUT_DIR].

Standard library only. Each example of docs/pages/examples.md has a line
`<!-- example: NAME -->` that is followed by a text block with its output. The gate runs the
example NAME and writes its output to OUTPUT_DIR/NAME.txt; this check compares the two.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAGE = ROOT / "docs/pages/examples.md"
BLOCK = re.compile(r"<!-- example: (\w+) -->\n+```text\n(.*?)```", re.DOTALL)
MINIMUM = 3


def expected(text: str) -> dict[str, str]:
    """Map each example name to the output that the page shows."""
    return {name: body for name, body in BLOCK.findall(text)}


def problems(text: str, outputs: dict[str, str], source_names: set[str]) -> list[str]:
    """Return the faults of the page against the real outputs."""
    shown = expected(text)
    out = []
    if len(shown) < MINIMUM:
        out.append(f"examples page: {len(shown)} examples, at least {MINIMUM} needed")
    for name, body in shown.items():
        if name not in source_names:
            out.append(f"{name}: no file examples/{name}.rs")
        elif outputs.get(name) != body:
            out.append(f"{name}: the output of the run differs from the page")
    return out


def self_test() -> None:
    """Prove that the check accepts a good page and rejects bad ones."""
    page = "".join(f"<!-- example: e{i} -->\n\n```text\nx{i}\n```\n" for i in range(3))
    names = {"e0", "e1", "e2"}
    good = {f"e{i}": f"x{i}\n" for i in range(3)}
    assert not problems(page, good, names)
    assert problems(page, {**good, "e1": "y\n"}, names)
    assert problems(page, good, {"e0", "e1"})
    assert problems("", {}, set())


def main() -> int:
    """Run the check."""
    if sys.argv[1:2] == ["--self-test"]:
        self_test()
        print("check_examples self-test: ok")
        return 0
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "target/examples-out"
    outputs = {p.stem: p.read_text(encoding="utf-8") for p in folder.glob("*.txt")}
    names = {p.stem for p in (ROOT / "examples").glob("*.rs")}
    found = problems(PAGE.read_text(encoding="utf-8"), outputs, names)
    for line in found:
        print(line)
    if not found:
        print(f"examples page: ok, {len(expected(PAGE.read_text(encoding='utf-8')))} examples")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
