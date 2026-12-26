"""Check the language pages: python3 -I tools/check_pages.py [--self-test] (standard library only).

Each function of docs/pages/functions.md must have a section on each language page (a heading
that names it), with the same words as the Rust page, or its name must be on the line
"Not in this language: `name`, `name`." of that page.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUST_PAGE = "docs/pages/functions.md"
PAGES = [
    "python/README.md",
    "wasm/js/README.md",
    "cobol/README.md",
    "java/README.md",
    "r/README.md",
    "docs/perl.md",
]
LABEL = "**In plain words:** "
NOT_LINE = re.compile(r"^Not in this language: (.*)\.$", re.MULTILINE)


def norm(name: str) -> str:
    """Name without `rmc_`, without `_` and without case."""
    return name.strip().strip("`").lower().replace("_", "").removeprefix("rmc")


def rust_functions(text: str) -> dict[str, str]:
    """Map each function name of the Rust page to its words after 'In plain words'."""
    found = re.findall(r"^### (\w+)\n\n\*\*In plain words:\*\* (.*)$", text, re.MULTILINE)
    return {n: w for n, w in found if n != "Ratio"}


def check_page(page: str, functions: dict[str, str]) -> list[str]:
    """Return the problems of one page text."""
    sections: dict[str, str] = {}
    for m in re.finditer(r"^### ([^\n]*)\n\n([^\n]*)", page, re.MULTILINE):
        head = re.match(r"`?(\w+)", m.group(1))
        if head:
            words = m.group(2)
            sections[norm(head.group(1))] = words.removeprefix(LABEL)
    missing = set()
    for line in NOT_LINE.findall(page):
        missing |= {norm(x) for x in re.findall(r"`([^`]+)`", line)}
    errors = []
    for name, words in functions.items():
        key = norm(name)
        if key in sections:
            if sections[key] != words:
                errors.append(f"{name}: the words after 'In plain words' differ from {RUST_PAGE}")
        elif key not in missing:
            errors.append(f"{name}: no section and not on the line 'Not in this language'")
    return errors


def self_test() -> None:
    """Prove that the check accepts a good page and rejects bad pages."""
    funcs = {"trace": "The sum.", "inverse": "The inverse."}
    good = "### trace\n\n**In plain words:** The sum.\n\nNot in this language: `inverse`.\n"
    assert not check_page(good, funcs)
    assert not check_page("### trace\n\nThe sum.\n\nNot in this language: `inverse`.\n", funcs)
    assert len(check_page("### trace\n\n**In plain words:** The sum.\n", funcs)) == 1
    assert len(check_page(good.replace("The sum.", "A sum.", 1), funcs)) == 1
    renamed = "### rmc_trace(a)\n\nThe sum.\n\nNot in this language: `Inverse`.\n"
    assert not check_page(renamed, funcs)
    assert len(check_page("", funcs)) == 2


def main() -> int:
    """Check every page; return 1 on a problem."""
    if "--self-test" in sys.argv:
        self_test()
        print("check_pages self-test ok")
        return 0
    functions = rust_functions((ROOT / RUST_PAGE).read_text())
    failed = 0
    for page in PAGES:
        for error in check_page((ROOT / page).read_text(), functions):
            print(f"{page}: {error}")
            failed = 1
    if not failed:
        print(f"check_pages: {len(PAGES)} pages ok")
    return failed


if __name__ == "__main__":
    sys.exit(main())
