"""Compile and run each complete C program of a page, and compare the output block after it.

Usage: check_c_page.py PAGE WORK_DIR | check_c_page.py --compare WORK_DIR
The gate step compiles and runs each pageN.c, and writes its output to pageN.out.
A complete program is a ```c block with `int main`. The next ```text block is its output.
"""

import re
import sys
from pathlib import Path

BLOCK = re.compile(r"```c\n(.*?)```(.*?)(?=\n```c\n|\Z)", re.DOTALL)
OUTPUT = re.compile(r"```text\n(.*?)```", re.DOTALL)


def programs(text: str) -> list[tuple[str, str | None]]:
    """Return each complete program with the output block that follows it."""
    found = []
    for code, after in BLOCK.findall(text):
        if "int main" in code:
            match = OUTPUT.search(after)
            found.append((code, match.group(1) if match else None))
    return found


def split(page: str, work: Path) -> int:
    """Write each program as pageN.c and its page output as pageN.expected; return the count."""
    found = programs(Path(page).read_text(encoding="utf-8"))
    if not found:
        sys.exit(f"{page}: no complete C program")
    work.mkdir(parents=True, exist_ok=True)
    for number, (code, expected) in enumerate(found):
        (work / f"page{number}.c").write_text(code, encoding="utf-8")
        (work / f"page{number}.expected").write_text(expected or "\0", encoding="utf-8")
    return len(found)


def compare(work: Path) -> int:
    """Compare pageN.out (made by the gate) with pageN.expected; return the count."""
    names = sorted(work.glob("page*.expected"))
    errors = []
    for path in names:
        out = path.with_suffix(".out")
        got = out.read_text(encoding="utf-8") if out.is_file() else None
        want = path.read_text(encoding="utf-8")
        if got != want:
            errors.append(f"{path.stem}: output {got!r}, page {want!r}")
    if errors or not names:
        sys.exit("\n".join(errors) or "no program was run")
    return len(names)


def main() -> None:
    """Split the page (`PAGE WORK`) or compare the outputs (`--compare WORK`)."""
    if sys.argv[1] == "--compare":
        print(f"C page: good, {compare(Path(sys.argv[2]))} programs")
    else:
        print(f"C page: {split(sys.argv[1], Path(sys.argv[2]))} programs written")


if __name__ == "__main__":
    main()
