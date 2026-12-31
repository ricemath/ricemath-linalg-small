"""Compile and run each complete C program of a page, and compare the output block after it.

Usage: check_c_page.py PAGE WORK_DIR INCLUDE_DIR LIBRARY_DIR
A complete program is a ```c block with `int main`. The next ```text block is its output.
"""

import re
import subprocess
import sys
from pathlib import Path

BLOCK = re.compile(r"```c\n(.*?)```(.*?)(?=\n```c\n|\Z)", re.DOTALL)
OUTPUT = re.compile(r"```text\n(.*?)```", re.DOTALL)
LIBRARY = "ricemath_linalg_small_capi"


def programs(text: str) -> list[tuple[str, str | None]]:
    """Return each complete program with the output block that follows it."""
    found = []
    for code, after in BLOCK.findall(text):
        if "int main" in code:
            match = OUTPUT.search(after)
            found.append((code, match.group(1) if match else None))
    return found


def run(code: str, work: Path, include: str, libdir: str, number: int) -> str:
    """Compile a program, link it with the C library, run it and return its output."""
    source, binary = work / f"page{number}.c", work / f"page{number}"
    source.write_text(code, encoding="utf-8")
    cc = ["cc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-pedantic", f"-I{include}", str(source)]
    static = f"{libdir}/lib{LIBRARY}.a"
    subprocess.run([*cc, static, "-ldl", "-lpthread", "-lm", "-o", str(binary)], check=True)  # noqa: S603
    return subprocess.run([str(binary)], capture_output=True, text=True, check=True).stdout  # noqa: S603


def main() -> None:
    """Check the page."""
    page, work, include, libdir = sys.argv[1:5]
    Path(work).mkdir(parents=True, exist_ok=True)
    found = programs(Path(page).read_text(encoding="utf-8"))
    if not found:
        sys.exit(f"{page}: no complete C program")
    errors = []
    for number, (code, expected) in enumerate(found):
        got = run(code, Path(work), include, libdir, number)
        if expected is None or got != expected:
            errors.append(f"{page}: program {number}: output {got!r}, page {expected!r}")
    if errors:
        sys.exit("\n".join(errors))
    print(f"C page: good, {len(found)} programs")


if __name__ == "__main__":
    main()
