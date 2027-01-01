"""Write the language line, the footer and the release notes of each user page.

Run: python3 -I tools/gen_user_pages.py (standard library only). The run is safe to repeat.
"""

import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
B = "https://github.com/ricemath/ricemath-linalg-small/blob/main/"
MARK = "<!-- user-page -->"
# (name, folder, page candidates, anchor)
LANGS = [
    ("Blood", "blood", ("blood/README.md",), "blood"),
    ("Rust", ".", ("README.md",), "rust"),
    ("Go", "go", ("go/README.md",), "go"),
    ("Python", "python", ("python/README.md",), "python"),
    ("JavaScript and TypeScript", "wasm/js", ("wasm/js/README.md",), "js"),
    ("C", "capi", ("docs/c-api.md",), "c"),
    ("R", "r", ("r/README.md",), "r"),
    ("Perl", "perl", ("docs/perl.md", "perl/README.md"), "perl"),
    ("Java", "java", ("java/README.md",), "java"),
    ("Ada", "ada", ("docs/ada.md", "ada/README.md"), "ada"),
    ("Kotlin", "kotlin", ("kotlin/README.md",), "kotlin"),
    ("Fortran", "fortran", ("fortran/README.md",), "fortran"),
    ("COBOL", "cobol", ("cobol/README.md",), "cobol"),
    ("MATLAB and Octave", "matlab", ("docs/matlab.md", "matlab/README.md"), "matlab"),
    ("C# and .NET", "csharp", ("csharp/README.md",), "csharp"),
    ("Excel", "excel", ("docs/excel.md", "excel/README.md"), "excel"),
    ("PHP", "php", ("php/README.md",), "php"),
    ("Swift", "swift", ("swift/README.md",), "swift"),
    ("Visual Basic", "vb", ("vb/README.md",), "vb"),
]
WAITING = {
    "kotlin": (
        "Kotlin",
        "a Kotlin package with the same functions as the Java package",
        "the [Java page](java/README.md), which Kotlin code can call",
    ),
    "php": (
        "PHP",
        "a PHP package with the same functions as the C library",
        "the [C page](docs/c-api.md)",
    ),
    "swift": (
        "Swift",
        "a Swift package with the same functions as the C library",
        "the [C page](docs/c-api.md)",
    ),
    "vb": (
        "Visual Basic",
        "a Visual Basic package with the same functions as the .NET package",
        "the [C# and .NET page](csharp/README.md), which Visual Basic code can call",
    ),
}
PAGES = [
    "blood/README.md",
    "README.md",
    "docs/pages/functions.md",
    "docs/pages/under-construction.md",
    "go/README.md",
    "python/README.md",
    "wasm/js/README.md",
    "docs/c-api.md",
    "r/README.md",
    "docs/perl.md",
    "java/README.md",
    "kotlin/README.md",
    "php/README.md",
    "swift/README.md",
    "vb/README.md",
    "docs/ada.md",
    "fortran/README.md",
    "cobol/README.md",
    "docs/matlab.md",
    "csharp/README.md",
    "docs/excel.md",
    "docs/excel-xll.md",
]
FOOTER = (
    "---\n"
    "**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, "
    "who makes this library.\n\n"
    f"Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence]({B}LICENSE-MIT) "
    f"or the [Apache Licence 2.0]({B}LICENSE-APACHE), at your option.\n\n"
    f"{MARK}\n"
)
NOTES = (
    f"## Release notes\n\nThe [change log]({B}CHANGELOG.md) lists what is new in each version.\n"
)


def language_line() -> str:
    """Return the one-line language list."""
    parts = []
    for name, folder, pages, anchor in LANGS:
        if (ROOT / folder).is_dir():
            page = next((p for p in pages if (ROOT / p).is_file()), pages[-1])
            parts.append(f"[{name}]({B}{page})")
        else:
            parts.append(
                f"[{name} (under construction)]({B}docs/pages/under-construction.md#{anchor})"
            )
    return "**Languages:** " + " | ".join(parts)


def under_construction() -> str:
    """Return the text of the under-construction page."""
    out = ["# Under construction", "", "Languages that have no package yet.", ""]
    waiting = 0
    for name, folder, _, anchor in LANGS:
        if not (ROOT / folder).is_dir():
            _, what, use = WAITING[anchor]
            text = f"Under construction. The package will give {what}. Use {use} for now."
            out += [f'<a id="{anchor}"></a>', "", f"## {name}", "", text, ""]
            waiting += 1
    if not waiting:
        out += ["Each language has its own page.", ""]
    return "\n".join(out)


def strip_tail(text: str) -> str:
    """Remove the old footer lines at the end of a page."""
    text = text.replace(FOOTER.removesuffix(f"{MARK}\n"), "")
    lines = text.rstrip("\n").split("\n")
    while lines:
        last = lines[-1].strip()
        if last in ("", MARK, "---") or re.match(
            r"^(Footer: |Help: )?https://justanyone\.com$", last
        ):
            lines.pop()
        else:
            break
    return "\n".join(lines) + "\n"


def fix(name: str) -> None:
    """Rewrite one page."""
    path = ROOT / name
    text = (
        under_construction()
        if name.endswith("under-construction.md")
        else path.read_text(encoding="utf-8")
    )
    lines = text.split("\n")
    line = language_line()
    idx = next((i for i, v in enumerate(lines[:8]) if re.match(r"^(\*\*)?Languages:", v)), None)
    if idx is not None:
        lines[idx] = line
    else:
        lines[1:1] = ["", line]
    text = strip_tail("\n".join(lines))
    if not name.startswith("docs/pages/") and "\n## Release notes" not in text:
        text += "\n" + NOTES
    path.write_text(text + "\n" + FOOTER, encoding="utf-8")


def main() -> None:
    """Fix every page."""
    for name in PAGES:
        fix(name)


main()
