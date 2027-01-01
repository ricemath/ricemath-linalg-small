#!/usr/bin/env python3
"""Check user pages for install text that becomes false after release."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PAGE_DIRS = (
    "blood",
    "docs",
    "csharp",
    "vb",
    "java",
    "kotlin",
    "perl",
    "wasm",
    "python",
    "excel",
    "ada",
    "go",
    "matlab",
    "php",
    "swift",
    "r",
    "fortran",
    "cobol",
)
REGISTRIES = r"(?:NuGet|Maven\s+Central|npm|CPAN|PyPI|crates\.io|Alire)"
BAD = re.compile(
    rf"(?:\bnot\s+(?:yet\s+)?(?:on|in)\s+{REGISTRIES}\b"
    rf"|\b(?:nothing|no\s+package)\s+is\s+published\b"
    rf"|\b(?:package|crate|module|release)\b[^.\n]{{0,100}}\bnot\s+published\b"
    rf"|\bafter\s+(?:the\s+)?(?:package|release)\b[^.\n]{{0,100}}\b(?:uploaded|published)\b)",
    re.IGNORECASE,
)


def page_paths() -> list[Path]:
    """Return Markdown user pages in the repository."""
    pages = [ROOT / "README.md"]
    for name in PAGE_DIRS:
        folder = ROOT / name
        if folder.is_dir():
            pages.extend(sorted(folder.rglob("*.md")))
    return sorted(set(pages))


def violations(text: str, name: str) -> list[str]:
    """Return registry availability claims with page and line."""
    return [
        f"{name}:{text.count(chr(10), 0, match.start()) + 1}: "
        "registry availability claim"
        for match in BAD.finditer(text)
    ]


def self_test() -> None:
    """Check detection and reporting of a stale registry claim."""
    sample = "The package is not on NuGet yet."
    found = violations(sample, "sample.md")
    assert found == ["sample.md:1: registry availability claim"]
    install = "Install with dotnet add package Example. Build from source if needed."
    assert not violations(install, "sample.md")


def main() -> int:
    """Run self-test or scan user pages."""
    if sys.argv[1:] == ["--self-test"]:
        self_test()
        print("install text self-test: ok")
        return 0
    errors = [
        error
        for path in page_paths()
        for error in violations(
            path.read_text(encoding="utf-8"), path.relative_to(ROOT).as_posix()
        )
    ]
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print("install texts: ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
