#!/usr/bin/env python3
"""Check the vendored number crate against its SNAPSHOT file (standard library only).

Usage: check_core_snapshot.py [folder]   (default: vendor/generated/num-core)
       check_core_snapshot.py --self-test

Each `file <sha256> <path>` line of SNAPSHOT must match one regular file. A missing, extra,
changed or linked file fails the check and the message names the file.
"""
import hashlib
import os
import shutil
import sys

DEFAULT = "vendor/generated/num-core"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def listed(folder):
    """The (digest, path) pairs of the SNAPSHOT file."""
    pairs = []
    with open(os.path.join(folder, "SNAPSHOT"), encoding="utf-8") as handle:
        for line in handle:
            parts = line.rstrip("\n").split(" ", 2)
            if parts[0] == "file" and len(parts) == 3:
                pairs.append((parts[1], parts[2]))
    return pairs


def present(folder):
    """Every path below the folder, except SNAPSHOT, as a relative path."""
    found = set()
    for here, dirs, files in os.walk(folder):
        for name in dirs + files:
            full = os.path.join(here, name)
            if os.path.islink(full) or not os.path.isdir(full):
                found.add(os.path.relpath(full, folder))
    found.discard("SNAPSHOT")
    return found


def check(folder):
    """The list of problems; empty when the folder matches."""
    problems = []
    try:
        pairs = listed(folder)
    except OSError as error:
        return [f"SNAPSHOT: cannot read ({error})"]
    names = set()
    for digest, path in pairs:
        names.add(path)
        full = os.path.join(folder, path)
        if os.path.islink(full):
            problems.append(f"{path}: is a link")
        elif not os.path.isfile(full):
            problems.append(f"{path}: missing")
        else:
            with open(full, "rb") as handle:
                if hashlib.sha256(handle.read()).hexdigest() != digest:
                    problems.append(f"{path}: changed")
    for path in sorted(present(folder) - names):
        problems.append(f"{path}: extra")
    return problems


def self_test():
    """Run the check on copies below target/."""
    base = os.path.join(ROOT, "target", "check_core_snapshot_selftest")
    shutil.rmtree(base, ignore_errors=True)
    source = os.path.join(ROOT, DEFAULT)

    def fresh(name):
        copy = os.path.join(base, name)
        shutil.copytree(source, copy)
        return copy

    if check(fresh("good")):
        return "a good copy failed"
    changed = fresh("changed")
    with open(os.path.join(changed, "src", "fraction.rs"), "ab") as handle:
        handle.write(b" ")
    if check(changed) != ["src/fraction.rs: changed"]:
        return "a changed byte was not named"
    missing = fresh("missing")
    os.remove(os.path.join(missing, "NOTICE"))
    if check(missing) != ["NOTICE: missing"]:
        return "a missing file was not named"
    extra = fresh("extra")
    with open(os.path.join(extra, "src", "new.rs"), "w", encoding="utf-8") as handle:
        handle.write("x")
    if check(extra) != ["src/new.rs: extra"]:
        return "an extra file was not named"
    linked = fresh("linked")
    target = os.path.join(linked, "NOTICE")
    os.remove(target)
    os.symlink(os.path.join(linked, "LICENSE-MIT"), target)
    if check(linked) != ["NOTICE: is a link"]:
        return "a link was not named"
    shutil.rmtree(base, ignore_errors=True)
    return ""


def main(argv):
    if argv[1:] == ["--self-test"]:
        error = self_test()
        if error:
            print(f"self-test failed: {error}")
            return 1
        print("check_core_snapshot self-test ok")
        return 0
    folder = argv[1] if len(argv) > 1 else os.path.join(ROOT, DEFAULT)
    problems = check(folder)
    for problem in problems:
        print(problem)
    if problems:
        return 1
    print("vendor snapshot ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
