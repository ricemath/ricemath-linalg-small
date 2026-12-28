"""Make php/src/declarations.h from the C header: gen_php.py [--check]."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HEADER = ROOT / "capi" / "include" / "ricemath_linalg_small.h"
TARGET = ROOT / "php" / "src" / "declarations.h"
STRUCT = re.compile(r"typedef struct \{(.*?)\} (\w+);", re.DOTALL)
FUNCTION = re.compile(r"^[a-z_0-9]+ \**\s*\w+\(.*\);$", re.MULTILINE)
BANNER = "/* Made by tools/gen_php.py from the C header. Do not edit. */\n"


def declarations(text: str) -> str:
    """Return the type and function declarations of the header, with no preprocessor line."""
    seen: dict[str, str] = {}
    for body, name in STRUCT.findall(text):
        lines = [" ".join(line.split()) for line in body.strip().splitlines()]
        seen.setdefault(name, "typedef struct {\n    " + "\n    ".join(lines) + f"\n}} {name};")
    functions = [m.group(0) for m in FUNCTION.finditer(text)]
    if not seen or not functions:
        message = "the header has no types or no functions"
        raise SystemExit(message)
    return BANNER + "\n".join(seen.values()) + "\n" + "\n".join(functions) + "\n"


def main() -> int:
    """Write the file, or with --check compare it; return the exit code."""
    wanted = declarations(HEADER.read_text(encoding="utf-8"))
    if "--check" in sys.argv:
        current = TARGET.read_text(encoding="utf-8") if TARGET.is_file() else ""
        if current != wanted:
            text = "php/src/declarations.h is not current: run python3 tools/gen_php.py\n"
            sys.stderr.write(text)
            return 1
        return 0
    TARGET.write_text(wanted, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
