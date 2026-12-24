"""Check spec/*.yaml against src/: python3 -I tools/check_specs.py (standard library only).

Fails when a public function is in no spec, when a spec names a function that does not exist,
when a required key is missing, or when a validation test file does not exist.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KEYS = [
    "name",
    "module",
    "status",
    "functions",
    "signatures",
    "summary",
    "fixture",
    "formula",
    "range_note",
    "citations",
    "validation",
    "types",
]


def public_functions() -> set[str]:
    """Return the names of the `pub fn` items at the top level of the files of src/."""
    found: set[str] = set()
    for path in sorted((ROOT / "src").glob("*.rs")):
        found.update(
            re.findall(r"^pub (?:const )?fn (\w+)", path.read_text(), re.MULTILINE)
        )
    return found


def check_spec(path: Path, known: set[str], named: set[str]) -> list[str]:
    """Return the problems of one spec file."""
    problems: list[str] = []
    text = path.read_text()
    problems.extend(
        f"{path.name}: key {key} is missing"
        for key in KEYS
        if not re.search(rf"^{key}:", text, re.MULTILINE)
    )
    block = re.search(r"^functions:\n((?:[ ]+- .*\n)+)", text, re.MULTILINE)
    names = re.findall(r"^[ ]+- (\S+)", block.group(1), re.MULTILINE) if block else []
    if not names:
        problems.append(f"{path.name}: the list functions is empty")
    named.update(names)
    problems.extend(
        f"{path.name}: function {fn} does not exist" for fn in names if fn not in known
    )
    tests = re.findall(r"^[ ]+test: (\S+)", text, re.MULTILINE)
    problems.extend(
        f"{path.name}: test file {t} does not exist"
        for t in tests
        if not (ROOT / t).is_file()
    )
    return problems


def main() -> int:
    """Run all checks; print the problems."""
    known = public_functions()
    named: set[str] = set()
    problems: list[str] = []
    specs = sorted((ROOT / "spec").glob("*.yaml"))
    if not specs:
        problems.append("spec/ has no file")
    for path in specs:
        problems += check_spec(path, known, named)
    problems += [f"public function {fn} is in no spec" for fn in sorted(known - named)]
    for line in problems:
        print(line)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
