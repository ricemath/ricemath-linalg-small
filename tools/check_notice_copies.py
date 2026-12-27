"""Check that each copy of LICENSE-MIT, LICENSE-APACHE and NOTICE equals the root file.

Usage: python3 -I tools/check_notice_copies.py [WHEEL ...]
The npm package folder and python/ are checked. A wheel given on the command line must carry
the three files in its .dist-info/licenses folder with the same bytes.
"""

import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAMES = ("LICENSE-MIT", "LICENSE-APACHE", "NOTICE")
FOLDERS = (ROOT / "go", ROOT / "wasm" / "js", ROOT / "python")


def mismatches(wheel: Path) -> list[str]:
    """Return one message for each licence file of the wheel that differs from the root."""
    problems = []
    with zipfile.ZipFile(wheel) as archive:
        members = archive.namelist()
        for name in NAMES:
            suffix = f".dist-info/licenses/{name}"
            found = [m for m in members if m.endswith(suffix)]
            if len(found) != 1:
                problems.append(f"{wheel.name}: {name} is in {len(found)} places, expected 1")
            elif archive.read(found[0]) != (ROOT / name).read_bytes():
                problems.append(f"{wheel.name}: {found[0]} differs from the root {name}")
    return problems


def main() -> int:
    """Check the folder copies and each wheel named on the command line."""
    problems = []
    for folder in FOLDERS:
        for name in NAMES:
            copy = folder / name
            if not copy.is_file():
                problems.append(f"{copy.relative_to(ROOT)} is missing")
            elif copy.read_bytes() != (ROOT / name).read_bytes():
                problems.append(f"{copy.relative_to(ROOT)} differs from the root {name}")
    for wheel in sys.argv[1:]:
        problems.extend(mismatches(Path(wheel)))
    for problem in problems:
        print(problem)
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
