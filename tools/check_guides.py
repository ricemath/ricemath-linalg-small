"""Check the guides.

Usage: python3 -I tools/check_guides.py [--self-test] [--outputs DIR] [--python WHEEL].

Standard library only. Each page docs/guide/*.md (not index.md) has a line
`<!-- example: NAME -->` with a rust block and a text block, and a line
`<!-- python-example: NAME -->` with a python block and a text block.
The rust block equals examples/NAME.rs. With --outputs DIR the text block equals DIR/NAME.txt,
the output of the run of that example. With --python WHEEL the python block runs against the
wheel and its output equals the text block. A page with a wrong result fails.
"""

import contextlib
import io
import re
import runpy
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GUIDE = ROOT / "docs/guide"
MINIMUM = 4
MAX_LINES = 85
RUST = re.compile(
    r"<!-- example: (\w+) -->\n+```rust\n(.*?)```\n+Output:\n+```text\n(.*?)```", re.DOTALL
)
PYTHON = re.compile(
    r"<!-- python-example: (\w+) -->\n+```python\n(.*?)```\n+Output:\n+```text\n(.*?)```", re.DOTALL
)
HEADINGS = [
    "## Example in Rust",
    "## The same call in Python",
    "## Inputs",
    "## Errors",
    "## Pitfalls",
    "## Related",
]


def page_problems(name: str, text: str, sources: dict[str, str]) -> list[str]:
    """Return the faults of one page, without a run."""
    out = []
    if not text.startswith("# "):
        out.append(f"{name}: no title")
    if len(text.splitlines()) > MAX_LINES:
        out.append(f"{name}: more than {MAX_LINES} lines")
    out += [f"{name}: no section {h!r}" for h in HEADINGS if h not in text]
    rust, python = RUST.findall(text), PYTHON.findall(text)
    if len(rust) != 1 or len(python) != 1:
        out.append(f"{name}: needs one rust and one python example")
    for ex, code, _ in rust:
        if sources.get(ex) != code:
            out.append(f"{name}: the rust block differs from examples/{ex}.rs")
    return out


def index_problems(index: str, pages: set[str]) -> list[str]:
    """Return the faults of the index."""
    links = set(re.findall(r"\]\(([\w-]+\.md)\)", index))
    out = [f"index: link to {p} missing" for p in sorted(pages - links)]
    out += [f"index: link to {p} has no page" for p in sorted(links - pages)]
    if len(pages) < MINIMUM:
        out.append(f"index: {len(pages)} guides, at least {MINIMUM} needed")
    if "## Which function do I need?" not in index:
        out.append("index: no section 'Which function do I need?'")
    return out


def run_python(text: str, wheel: Path) -> list[str]:
    """Run the python blocks of a page against an unpacked wheel; return the faults."""
    out = []
    with tempfile.TemporaryDirectory() as folder:
        with zipfile.ZipFile(wheel) as z:
            z.extractall(folder)
        sys.path.insert(0, folder)
        try:
            for ex, code, expected in PYTHON.findall(text):
                shown = io.StringIO()
                script = Path(folder) / f"{ex}.py"
                script.write_text(code, encoding="utf-8")
                with contextlib.redirect_stdout(shown):
                    runpy.run_path(str(script))
                if shown.getvalue().strip() != expected.strip():
                    out.append(f"{ex}: python output differs from the page")
        finally:
            sys.path.remove(folder)
    return out


def self_test() -> None:
    """Prove that the check accepts a good page and rejects bad ones."""
    page = (
        "# T\n\n"
        + "\n".join(HEADINGS)
        + "\n\n<!-- example: e -->\n\n```rust\nfn main() {}\n```\n\nOutput:\n\n```text\n1\n```\n\n"
    )
    page += "<!-- python-example: e -->\n\n```python\nprint(1)\n```\n\nOutput:\n\n```text\n1\n```\n"
    assert not page_problems("p", page, {"e": "fn main() {}\n"})
    assert page_problems("p", page, {"e": "fn main() { }\n"})
    assert page_problems("p", page.replace("## Pitfalls", ""), {"e": "fn main() {}\n"})
    assert page_problems("p", page + "x\n" * 100, {"e": "fn main() {}\n"})
    idx = "## Which function do I need?\n" + "".join(f"[a](g{i}.md)\n" for i in range(4))
    assert not index_problems(idx, {f"g{i}.md" for i in range(4)})
    assert index_problems(idx, {f"g{i}.md" for i in range(5)})
    assert index_problems("", {"g.md"})


def main() -> int:
    """Run the check."""
    args = sys.argv[1:]
    if args == ["--self-test"]:
        self_test()
        print("check_guides self-test: ok")
        return 0
    pages = {
        p.name: p.read_text(encoding="utf-8") for p in GUIDE.glob("*.md") if p.name != "index.md"
    }
    sources = {p.stem: p.read_text(encoding="utf-8") for p in (ROOT / "examples").glob("*.rs")}
    found = index_problems((GUIDE / "index.md").read_text(encoding="utf-8"), set(pages))
    for name, text in pages.items():
        found += page_problems(name, text, sources)
        if "--outputs" in args:
            folder = Path(args[args.index("--outputs") + 1])
            for ex, _, shown in RUST.findall(text):
                ran = folder / f"{ex}.txt"
                if not ran.is_file() or ran.read_text(encoding="utf-8") != shown:
                    found.append(f"{ex}: the output of the run differs from the page")
        if "--python" in args:
            found += run_python(text, Path(args[args.index("--python") + 1]))
    for line in found:
        print(line)
    if not found:
        print(f"guides: ok, {len(pages)} pages")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
