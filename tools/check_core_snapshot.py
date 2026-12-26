"""Check the vendored number crate against its SNAPSHOT file (standard library only).

Usage: check_core_snapshot.py [folder]   (default: vendor/generated/num-core)
       check_core_snapshot.py --self-test

Each `file <sha256> <path>` line of SNAPSHOT must match one regular file. A missing, extra,
changed or linked file fails the check and the message names the file.
"""

import hashlib
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT = ROOT / "vendor" / "generated" / "num-core"


def listed(folder: Path) -> list[tuple[str, str]]:
    """Return the (digest, path) pairs of the SNAPSHOT file."""
    pairs = []
    for line in (folder / "SNAPSHOT").read_text(encoding="utf-8").splitlines():
        parts = line.split(" ", 2)
        if parts[0] == "file" and len(parts) == 3:
            pairs.append((parts[1], parts[2]))
    return pairs


def present(folder: Path) -> set[str]:
    """Return every path below the folder, except SNAPSHOT, relative to the folder."""
    found = {
        str(full.relative_to(folder))
        for full in folder.rglob("*")
        if full.is_symlink() or not full.is_dir()
    }
    found.discard("SNAPSHOT")
    return found


def check(folder: Path) -> list[str]:
    """Return the problems of the folder; the list is empty when it matches."""
    problems: list[str] = []
    try:
        pairs = listed(folder)
    except OSError as error:
        return [f"SNAPSHOT: cannot read ({error})"]
    names = set()
    for digest, path in pairs:
        names.add(path)
        full = folder / path
        if full.is_symlink():
            problems.append(f"{path}: is a link")
        elif not full.is_file():
            problems.append(f"{path}: missing")
        elif hashlib.sha256(full.read_bytes()).hexdigest() != digest:
            problems.append(f"{path}: changed")
    problems.extend(f"{path}: extra" for path in sorted(present(folder) - names))
    return problems


def self_test() -> str:
    """Run the check on copies below target/; return an error text or an empty text."""
    base = ROOT / "target" / "check_core_snapshot_selftest"
    shutil.rmtree(base, ignore_errors=True)

    def fresh(name: str) -> Path:
        copy = base / name
        shutil.copytree(DEFAULT, copy)
        return copy

    result = ""
    if check(fresh("good")):
        result = "a good copy failed"
    changed = fresh("changed")
    with (changed / "src" / "fraction.rs").open("ab") as handle:
        handle.write(b" ")
    if check(changed) != ["src/fraction.rs: changed"]:
        result = "a changed byte was not named"
    missing = fresh("missing")
    (missing / "NOTICE").unlink()
    if check(missing) != ["NOTICE: missing"]:
        result = "a missing file was not named"
    extra = fresh("extra")
    (extra / "src" / "new.rs").write_text("x", encoding="utf-8")
    if check(extra) != ["src/new.rs: extra"]:
        result = "an extra file was not named"
    linked = fresh("linked")
    (linked / "NOTICE").unlink()
    (linked / "NOTICE").symlink_to(linked / "LICENSE-MIT")
    if check(linked) != ["NOTICE: is a link"]:
        result = "a link was not named"
    shutil.rmtree(base, ignore_errors=True)
    return result


def main(argv: list[str]) -> int:
    """Run the check or the self-test; return the exit code."""
    if argv[1:] == ["--self-test"]:
        error = self_test()
        if error:
            sys.stdout.write(f"self-test failed: {error}\n")
            return 1
        sys.stdout.write("check_core_snapshot self-test ok\n")
        return 0
    folder = Path(argv[1]) if len(argv) > 1 else DEFAULT
    problems = check(folder)
    for problem in problems:
        sys.stdout.write(problem + "\n")
    if problems:
        return 1
    sys.stdout.write("vendor snapshot ok\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
