"""Check that text a user can read holds no words from the work on the library.

A user cannot look up task names, plan rows or names of private files.
This check fails, with file and line, on:
  - "plan row" and "plan rows";
  - a task name: LINALGSMALL- and at least three more capital words joined by "-";
  - "Row " or "task " before a task name.

Run:  python3 -I tools/check_user_text.py
Self-test:  python3 -I tools/check_user_text.py --self-test
"""

import re
import sys
from collections.abc import Iterator
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

PATTERNS = [
    ("plan row", re.compile(r"\bplan rows?\b", re.IGNORECASE)),
    ("task name", re.compile(r"\bLINALGSMALL-[A-Z0-9]+(?:-[A-Z0-9]+){2,}")),
    ("task before name", re.compile(r"\b(?:Row|task) LINALGSMALL-")),
]

CITATION_KEYS = ("source", "via", "read", "locator", "note")
CITATION_RE = re.compile(r"^\s*-?\s*(?:" + "|".join(CITATION_KEYS) + r"):")

# Work notes in docs/ that no page links to. Each entry: path -> reason.
# None found when this check was written; add an entry only with a reason.
WORK_NOTES: dict[str, str] = {}


def scan_lines(
    lines: list[str], *, citations_only: bool = False, doc_comments_only: bool = False
) -> list[tuple[int, str, str]]:
    """Return (line_number, label, text) for each forbidden match."""
    hits: list[tuple[int, str, str]] = []
    in_fence = False
    for number, line in enumerate(lines, start=1):
        if line.lstrip().startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        if citations_only and not CITATION_RE.match(line):
            continue
        if doc_comments_only and not line.lstrip().startswith(("///", "//!")):
            continue
        for label, pattern in PATTERNS:
            if pattern.search(line):
                hits.append((number, label, line.strip()))
    return hits


def user_files() -> Iterator[tuple[Path, str]]:
    """Yield (path, mode) for every file that a user page can show."""
    seen: set[Path] = set()

    def add(path: Path, mode: str) -> tuple[Path, str] | None:
        if path.is_file() and path not in seen and path.name not in WORK_NOTES:
            seen.add(path)
            return (path, mode)
        return None

    fixed = [ROOT / "README.md", ROOT / "CHANGELOG.md"]
    globs = [
        (ROOT.glob("*/README.md"), "text"),
        (ROOT.glob("docs/*.md"), "text"),
        (ROOT.glob("docs/pages/**/*"), "text"),
        (ROOT.glob("docs/guide/**/*"), "text"),
        (ROOT.glob("docs/validation/**/*"), "text"),
        (ROOT.glob("spec/**/*.yaml"), "citations"),
        (ROOT.glob("src/**/*.rs"), "doc"),
    ]
    for path in fixed:
        item = add(path, "text")
        if item:
            yield item
    for paths, mode in globs:
        for path in sorted(paths):
            item = add(path, mode)
            if item:
                yield item


def check_repo() -> list[str]:
    """Return one message per forbidden match in the user files."""
    failures: list[str] = []
    for path, mode in user_files():
        lines = path.read_text(encoding="utf-8").splitlines()
        hits = scan_lines(
            lines,
            citations_only=(mode == "citations"),
            doc_comments_only=(mode == "doc"),
        )
        rel = path.relative_to(ROOT)
        for number, label, text in hits:
            failures.append(f"{rel}:{number}: {label}: {text}")
    return failures


def self_test() -> bool:
    """Check that the scanner fails and passes the cases it must."""
    cases = [
        ("the plan row X names", "plan row", True),
        ("see the plan rows", "plan row", True),
        ("read: via LINALGSMALL-INVERSE-NULLSPACE-RS", "task name", True),
        ("Row LINALGSMALL-ABC-DEF-GHI", "task before name", True),
        ("task LINALGSMALL-ABC", "task before name", True),
        ("RM-SORT-OK is a COBOL name", None, False),
        ("RM-PLAN-ROW-OK is a COBOL name", None, False),
        ("Row 3 of the table", None, False),
    ]
    ok = True
    for text, expected, should_fail in cases:
        hits = scan_lines([text])
        labels = [label for _, label, _ in hits]
        if should_fail:
            if expected not in labels:
                print(f"self-test FAIL: expected {expected!r} for {text!r}, got {labels}")
                ok = False
        elif hits:
            print(f"self-test FAIL: expected no hit for {text!r}, got {labels}")
            ok = False
    if scan_lines(["```", "plan row", "```"]):
        print("self-test FAIL: fenced code was checked")
        ok = False
    if ok:
        print("self-test OK")
    return ok


def main(argv: list[str]) -> int:
    """Run the self-test and the repository check; return the exit code."""
    if "--self-test" in argv:
        return 0 if self_test() else 1
    if not self_test():
        return 1
    failures = check_repo()
    for line in failures:
        print(line)
    if failures:
        print(f"check_user_text: {len(failures)} forbidden word(s) in user text")
        return 1
    print("check_user_text: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
