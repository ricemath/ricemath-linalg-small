"""Check the language pages and each user page: python3 -I tools/check_pages.py [--self-test].

Standard library only.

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
    "blood/README.md",
    "python/README.md",
    "wasm/js/README.md",
    "cobol/README.md",
    "java/README.md",
    "r/README.md",
    "docs/perl.md",
]
LABEL = "**In plain words:** "
NOT_LINE = re.compile(r"^Not in this language: (.*)\.$", re.MULTILINE)

MARK = "<!-- user-page -->"
NEEDED = ("README.md", "docs/pages/functions.md", "docs/pages/under-construction.md")
FOLDERS = {
    "blood": ("blood/README.md",),
    "capi": ("docs/c-api.md",),
    "wasm": ("wasm/js/README.md",),
    "python": ("python/README.md",),
    "go": ("go/README.md",),
    "ada": ("ada/README.md", "docs/ada.md"),
    "r": ("r/README.md",),
    "java": ("java/README.md",),
    "csharp": ("csharp/README.md",),
    "fortran": ("fortran/README.md",),
    "cobol": ("cobol/README.md",),
    "perl": ("perl/README.md", "docs/perl.md"),
    "matlab": ("matlab/README.md", "docs/matlab.md"),
    "excel": ("excel/README.md", "docs/excel.md"),
    "excel-xll": ("excel-xll/README.md", "docs/excel-xll.md"),
    "kotlin": ("kotlin/README.md",),
    "php": ("php/README.md",),
    "swift": ("swift/README.md",),
    "vb": ("vb/README.md",),
}
PREP = "<!-- package: in preparation -->"
NEW_LANGS = ("kotlin/README.md", "php/README.md", "swift/README.md", "vb/README.md")
PARTS = ("**Languages:**", "justanyone.com", "LICENSE-MIT", "LICENSE-APACHE")
BANNED = re.compile(r"factory-progress|\bdev-0\d\d\b|PLAN\.md|/home/")


def faults(label: str, text: str) -> list[str]:
    """Return the faults of one user page."""
    out = [f"{label}: missing: {part}" for part in (MARK, *PARTS) if part not in text]
    out += [f"{label}: not for a user page: {m}" for m in sorted(set(BANNED.findall(text)))]
    if not label.startswith("docs/pages/") and "\n## Release notes" not in text:
        out.append(f"{label}: missing: ## Release notes")
    return out


def prep_faults(label: str, text: str, functions: dict[str, str]) -> list[str]:
    """Return the faults of a page that has no preparation line."""
    if PREP in text:
        return []
    return [f"{label}: {e}" for e in check_page(text, functions)]


def check_user_pages() -> list[str]:
    """Check the needed pages and the page of each language folder."""
    pages = list(NEEDED)
    out = []
    for folder, names in FOLDERS.items():
        if (ROOT / folder).is_dir():
            here = [name for name in names if (ROOT / name).is_file()]
            pages += here[:1]
            if not here:
                out.append(f"{names[0]}: missing: the page of {folder}/")
    for name in pages:
        path = ROOT / name
        if path.is_file():
            text = path.read_text(encoding="utf-8")
            out += faults(name, text)
            if not re.search(
                r"^\*\*Languages:\*\* [^\n]*\[Blood\]\([^\n)]*/blood/README\.md\)",
                text,
                re.MULTILINE,
            ):
                out.append(f"{name}: missing Blood in the Languages line")
            if name in NEW_LANGS:
                out += prep_faults(name, text, rust_functions((ROOT / RUST_PAGE).read_text()))
        else:
            out.append(f"{name}: missing")
    if not out:
        print(f"user pages: ok, {len(pages)} pages")
    return out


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
    body = "**Languages:** x\n\n## Release notes\n\njustanyone.com LICENSE-MIT LICENSE-APACHE"
    page = f"# T\n\n{body}\n{MARK}\n"
    assert not faults("a.md", page)
    bad = faults("b.md", page.replace("justanyone.com ", ""))
    assert len(bad) == 1
    assert bad[0].startswith("b.md: missing: justanyone.com")
    assert faults("c.md", page + "PLAN.md")
    assert not prep_faults("k.md", f"{page}\n{PREP}\n", funcs)
    assert len(prep_faults("k.md", page, funcs)) == 2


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
    for error in check_user_pages():
        print(error)
        failed = 1
    if not failed:
        print(f"check_pages: {len(PAGES)} pages ok")
    return failed


if __name__ == "__main__":
    sys.exit(main())
