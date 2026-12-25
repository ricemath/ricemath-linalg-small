"""Bibliography register: python3 -I tools/bibliography.py (--check | --write) [--root DIR].

Standard library only. Reads docs/bibliography/works.toml and functions.toml, the gap list
docs/missing-citations.txt and docs/bibliography/first-gaps.txt. --write makes the generated
files; --check fails, with the name and what to write, when the register is wrong or when a
generated file differs from what --write gives. See docs/bibliography/README.md.
"""

import re
import sys
import tomllib
from collections.abc import Callable
from pathlib import Path

KINDS = {"published", "textbook", "derived", "definition", "algorithm", "constants", "same-as"}
READS = {"direct": 2, "via": 1, "none": 0}
ROLES = {"formula", "algorithm", "constants", "range", "see-also"}
WORK_KINDS = {"paper", "book", "standard", "report", "dataset", "web", "code"}
ENTRY_KEYS = {"kind", "method", "refs", "note", "of"}
REF_KEYS = {"work", "locator", "read", "via", "role"}
README_LINE = re.compile(r"^Sources: .*$", re.MULTILINE)


def public_functions(root: Path) -> tuple[set[str], set[str]]:
    """Return the public function names of src/ ("name" or "Type::method") and the types."""
    names: set[str] = set()
    types: set[str] = set()
    for path in sorted((root / "src").glob("*.rs")):
        owner = None
        for line in path.read_text().splitlines():
            impl = re.match(r"impl(?:<[^>]*>)?\s+(\w+)\s*\{", line)
            if impl:
                owner = impl.group(1)
                types.add(owner)
            elif line.startswith(("impl", "}")):
                owner = None
            top = re.match(r"pub (?:const )?fn (\w+)", line)
            inner = re.match(r"    pub (?:const )?fn (\w+)", line)
            if top:
                names.add(top.group(1))
            elif inner and owner:
                names.add(f"{owner}::{inner.group(1)}")
    return names, types


def slugs(text: str) -> set[str]:
    """Return the anchors of the headings of a Markdown text."""
    out = set()
    for m in re.finditer(r"^#+\s+(.*?)\s*$", text, re.MULTILINE):
        out.add(re.sub(r"[^\w\- ]", "", m.group(1).lower()).replace(" ", "-"))
    return out


def section(root: Path, method: str) -> str | None:
    """Return the body of the section that `method` (file#heading) names, or None."""
    file, _, anchor = method.partition("#")
    path = root / file
    if not path.is_file():
        return None
    text = path.read_text()
    if anchor not in slugs(text):
        return None
    parts = re.split(r"^(#+\s+.*)$", text, flags=re.MULTILINE)
    for head, body in zip(parts[1::2], parts[2::2], strict=True):
        if slugs(head) == {anchor}:
            return body
    return None


def load(root: Path) -> dict:
    """Read every input file of the register."""
    bib = root / "docs" / "bibliography"

    def lines(path: Path) -> list[str]:
        return path.read_text().splitlines() if path.is_file() else []

    gaps = {}
    for line in lines(root / "docs" / "missing-citations.txt"):
        name, _, reason = line.partition("\t")
        if name.strip():
            gaps[name.strip()] = reason.strip()
    return {
        "works": tomllib.loads((bib / "works.toml").read_text()),
        "functions": tomllib.loads((bib / "functions.toml").read_text()),
        "gaps": gaps,
        "first": {x.strip() for x in lines(bib / "first-gaps.txt") if x.strip()},
    }


def is_complete(root: Path, name: str, data: dict, seen: frozenset = frozenset()) -> bool:
    """Tell if the entry of `name` meets the rule of a complete function."""
    entry = data["functions"].get(name)
    if entry is None or name in seen:
        return False
    kind = entry.get("kind")
    if kind == "same-as":
        return is_complete(root, entry.get("of", ""), data, seen | {name})
    body = section(root, entry.get("method", ""))
    if kind in ("definition", "derived"):
        used = len([x for x in (body or "").splitlines() if x.strip()])
        return body is not None and used >= (1 if kind == "definition" else 3)
    return any(
        r.get("read") in ("direct", "via") and r.get("locator", "missing") not in ("", "missing")
        for r in entry.get("refs", [])
    )


def check_entry(root: Path, name: str, entry: dict, data: dict) -> list[str]:
    """Return the problems of one function entry."""
    errors = [f"{name}: unknown key '{key}'; remove it" for key in set(entry) - ENTRY_KEYS]
    if entry.get("kind") not in KINDS:
        errors.append(f"{name}: kind must be one of {sorted(KINDS)}")
    if entry.get("kind") == "same-as":
        if entry.get("refs"):
            errors.append(f"{name}: a same-as entry has no refs; remove them")
        if entry.get("of") not in data["functions"]:
            errors.append(f"{name}: 'of' must name a function with an entry")
        return errors
    if section(root, entry.get("method", "")) is None:
        errors.append(f"{name}: write a section for method '{entry.get('method', '')}'")
    for ref in entry.get("refs", []):
        errors += check_ref(name, ref, data)
    return errors


def check_ref(name: str, ref: dict, data: dict) -> list[str]:
    """Return the problems of one ref of a function entry."""
    errors = [f"{name}: unknown ref key '{key}'; remove it" for key in set(ref) - REF_KEYS]
    work, read = ref.get("work"), ref.get("read")
    if work not in data["works"]:
        errors.append(f"{name}: ref names no work '{work}'; add it to works.toml")
    if read not in READS:
        errors.append(f"{name}: read must be direct, via or none")
    if ref.get("role") not in ROLES:
        errors.append(f"{name}: role must be one of {sorted(ROLES)}")
    if read == "via" and ref.get("via") not in data["works"]:
        errors.append(f"{name}: read is via; write 'via' = the key of the work that was read")
    if read in ("direct", "via") and ref.get("locator", "missing") in ("", "missing"):
        errors.append(f"{name}: a {read} ref to '{work}' needs a locator (page, section)")
    return errors


def check_specs(root: Path, data: dict) -> list[str]:
    """Return the spec citations that claim more reading than the register."""
    errors = []
    best: dict[str, int] = {}
    for entry in data["functions"].values():
        for ref in entry.get("refs", []):
            best[ref.get("work", "")] = max(
                best.get(ref.get("work", ""), 0), READS.get(ref.get("read", "none"), 0)
            )
    for path in sorted((root / "spec").glob("*.yaml")) if (root / "spec").is_dir() else []:
        for m in re.finditer(
            r"^\s+work: (\S+)\n(?:\s+locator: .*\n)?\s+read: (\w+)", path.read_text(), re.MULTILINE
        ):
            work, read = m.groups()
            if work not in data["works"]:
                errors.append(f"{path.name}: citation names no work '{work}'")
            elif READS.get(read, 0) > best.get(work, 0):
                errors.append(f"{path.name}: read '{read}' of '{work}' is more than the register")
    return errors


def check_works(data: dict) -> list[str]:
    """Return the problems of the works table."""
    errors = []
    for key, work in data["works"].items():
        if work.get("kind") not in WORK_KINDS or not work.get("title") or not work.get("authors"):
            errors.append(f"{key}: a work needs kind, authors and title")
        if "checked" not in work:
            errors.append(f"{key}: write 'checked' (where and when, or \"no\")")
    return errors


def check_missing(names: set[str], data: dict) -> list[str]:
    """Return the public functions that have no entry and are not in the gap list."""
    entries, gaps = data["functions"], data["gaps"]
    return [
        f"{name}: no entry; write one in functions.toml, or a gap line"
        for name in sorted(names)
        if name not in entries and name not in gaps and f"{name.split('::')[0]}::*" not in entries
    ]


def check_gaps(data: dict, exists: Callable[[str], bool]) -> list[str]:
    """Return the problems of the gap list."""
    errors = []
    for name in data["gaps"]:
        if name not in data["first"]:
            errors.append(
                f"{name}: a gap that is not in first-gaps.txt; the list only gets shorter"
            )
        if not exists(name):
            errors.append(f"{name}: gap name is not a public function of src/; remove the line")
    return errors


def problems(root: Path) -> list[str]:
    """All faults of the register, without the generated files."""
    data = load(root)
    names, types = public_functions(root)
    errors: list[str] = []
    entries, gaps = data["functions"], data["gaps"]

    def exists(name: str) -> bool:
        return name in names or (name.endswith("::*") and name[:-3] in types)

    errors += check_missing(names, data)
    for name, entry in entries.items():
        if not exists(name):
            errors.append(f"{name}: not a public function of src/; remove the entry")
        errors += check_entry(root, name, entry, data)
        done = is_complete(root, name, data)
        if done and name in gaps:
            errors.append(f"{name}: complete; remove it from docs/missing-citations.txt")
        if not done and name not in gaps:
            errors.append(f"{name}: incomplete; write 'name<TAB>reason' in missing-citations.txt")
    return errors + check_gaps(data, exists) + check_works(data) + check_specs(root, data)


def ref_text(r: dict) -> str:
    """Return one ref in plain words."""
    via = f" via {r['via']}" if r.get("via") else ""
    return f"Work {r['work']} ({r['role']}, locator {r['locator']}, read {r['read']}{via})."


def refs_text(name: str, data: dict) -> list[str]:
    """Plain lines about the sources of one function."""
    entry = data["functions"][name]
    if entry["kind"] == "same-as":
        return [f"Same as `{entry['of']}`."]
    out = [f"Method: `{entry['method']}`."]
    out += [ref_text(r) for r in entry.get("refs", [])]
    return out


def status(root: Path, name: str, data: dict) -> str:
    """Return the state of one function in plain words."""
    if is_complete(root, name, data):
        return "complete"
    return "gap: " + data["gaps"].get(name, "no reason")


def render_doc(text: str, names: dict[str, list[str]]) -> str:
    """Write the `# References` part into the doc comment of each function in a source text."""
    lines = text.split("\n")
    for name, items in names.items():
        fn = name.split("::")[-1]
        idx = next(
            (i for i, x in enumerate(lines) if re.match(rf"\s*pub (const )?fn {fn}\b", x)), None
        )
        if idx is None:
            continue
        indent = lines[idx][: len(lines[idx]) - len(lines[idx].lstrip())]
        start = idx
        while start > 0 and re.match(rf"{indent}(///|#\[)", lines[start - 1]):
            start -= 1
        doc = [i for i in range(start, idx) if lines[i].startswith(f"{indent}///")]
        marker = f"{indent}/// # References"
        old = next((i for i in doc if lines[i] == marker), None)
        if old is not None:
            blank = f"{indent}///"
            end = old + 1
            end += lines[end] == blank
            while lines[end].startswith(f"{blank} - "):
                end += 1
            end += lines[end] == blank
            del lines[old:end]
            idx -= end - old
            doc = [i for i in doc if i < old]
        where = next((i for i in range(start, idx) if lines[i] == f"{indent}/// # Examples"), idx)
        block = [marker, f"{indent}///"] + [f"{indent}/// - {x}" for x in items] + [f"{indent}///"]
        lines[where:where] = block
    return "\n".join(lines)


def bib_entry(key: str, w: dict) -> str:
    """One BibTeX entry."""
    kind = {"paper": "article", "book": "book", "report": "techreport"}.get(w["kind"], "misc")
    fields = {
        "author": " and ".join(w["authors"]),
        "title": w["title"],
        "year": w.get("year"),
        "journal" if kind == "article" else "howpublished": w.get("container"),
        "volume": w.get("volume"),
        "number": w.get("issue"),
        "pages": w.get("pages"),
        "publisher": w.get("publisher"),
        "edition": w.get("edition"),
        "doi": w.get("doi"),
        "url": w.get("url"),
    }
    body = ",\n".join(f"  {k} = {{{v}}}" for k, v in fields.items() if v)
    return f"@{kind}{{{key},\n{body}\n}}\n"


READ_WORDS = {
    "direct": "The text was read.",
    "via": "The text was read through another work.",
    "none": "The text was not read.",
}


def bibliography_page(root: Path, data: dict) -> str:
    """Return the text of docs/pages/bibliography.md."""
    out = [
        "# Bibliography",
        "",
        "This page is made by `tools/bibliography.py --write`. Do not edit it by hand.",
        "",
    ]
    for key, w in sorted(data["works"].items()):
        out += [
            f"## {key}",
            "",
            f"{'; '.join(w['authors'])} ({w.get('year', 'n.d.')}). {w['title']}."
            + (f" {w['container']}." if w.get("container") else "")
            + (f" doi: {w['doi']}." if w.get("doi") else ""),
            "",
        ]
        out.append(f"Checked: {w.get('checked', 'no')}.")
        out.append("")
        users = [
            (n, r)
            for n, e in sorted(data["functions"].items())
            for r in e.get("refs", [])
            if r.get("work") == key
        ]
        for n, r in users:
            out.append(f"- `{n}`: {r['role']}, locator {r['locator']}. {READ_WORDS[r['read']]}")
        out.append("")
    out += ["## Functions", ""]
    for n in sorted(data["functions"]):
        e = data["functions"][n]
        out.append(f"- `{n}` ({e['kind']}): {status(root, n, data)}")
    return "\n".join(out) + "\n"


def sources_line(root: Path, name: str, data: dict, text: str) -> str:
    """Return the page text with the Sources line of one function."""
    method = data["functions"][name].get("method", name)
    link = method.replace("docs/", "../", 1)
    line = f"**Sources:** {status(root, name, data)}. Method: [{method}]({link})."
    pattern = (
        rf"(### {re.escape(name)}\n\n\*\*In plain words:\*\* [^\n]*\n)"
        r"(\n\*\*Sources:\*\* [^\n]*\n)?"
    )
    return re.sub(pattern, lambda m: f"{m.group(1)}\n{line}\n", text)


def generated(root: Path) -> dict[Path, str]:
    """Every file that --write makes, with its text."""
    data = load(root)
    files: dict[Path, str] = {
        root / "docs/bibliography/works.bib": "\n".join(
            bib_entry(k, w) for k, w in sorted(data["works"].items())
        ),
        root / "docs/pages/bibliography.md": bibliography_page(root, data),
    }
    by_file: dict[Path, dict[str, list[str]]] = {}
    for path in sorted((root / "src").glob("*.rs")):
        text = path.read_text()
        for name in data["functions"]:
            if re.search(rf"^\s*pub (const )?fn {name.split('::')[-1]}\b", text, re.MULTILINE):
                by_file.setdefault(path, {})[name] = refs_text(name, data)
    for path, names in by_file.items():
        files[path] = render_doc(path.read_text(), names)
    page = root / "docs/pages/functions.md"
    if page.is_file():
        text = page.read_text()
        for name in data["functions"]:
            text = sources_line(root, name, data, text)
        files[page] = text
    readme = root / "README.md"
    if readme.is_file():
        names, _ = public_functions(root)
        done = sum(1 for n in data["functions"] if is_complete(root, n, data))
        line = (
            f"Sources: {done} of {len(names)} public functions have a complete source entry; "
            "see [the bibliography](docs/pages/bibliography.md)."
        )
        text = readme.read_text()
        if README_LINE.search(text):
            text = README_LINE.sub(lambda _: line, text, count=1)
        else:
            text = text.replace("\n## Limits", f"\n{line}\n\n## Limits", 1)
        files[readme] = text
    return files


def main(argv: list[str]) -> int:
    """Run --check or --write."""
    root = Path(__file__).resolve().parent.parent
    if "--root" in argv:
        root = Path(argv[argv.index("--root") + 1]).resolve()
    if "--write" in argv:
        for path, text in generated(root).items():
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        return 0
    errors = problems(root)
    if not errors:
        for path, text in generated(root).items():
            if not path.is_file() or path.read_text() != text:
                errors.append(f"{path.relative_to(root)}: differs from --write; run --write")
    for e in errors:
        print(f"bibliography: {e}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
