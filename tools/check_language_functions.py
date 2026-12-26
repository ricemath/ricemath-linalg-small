"""Check that each language folder has each function of the C header.

python3 -I tools/check_language_functions.py [--self-test | --report | --open=LANG,LANG]
(standard library only).

The names come from capi/include/*.h (no fixed count). Each language folder is searched in its
source files (README files only for cobol/).
Exceptions are in the table of docs/language-coverage.md.
"""

import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HEADER_DIR = "capi/include"
COVERAGE = "docs/language-coverage.md"

# --- The one table of naming rules -------------------------------------------------------------
# Prefixes of the header names (removed, longest first).
HEADER_PREFIXES = ("rm_linalgsmall_", "rm_python_", "rm_")
# Prefixes a language can add to a name (compared without `_` and case).
LANGUAGE_PREFIXES = ("rmlinalgsmall", "rmpython", "rmc", "linalgsmall", "python", "rm")
# Endings a language can add to a name. A form with an uncertainty is compared apart.
ENDINGS = ("f32", "u", "propagate", "with", "batch", "detail")
# Functions that a user does not call: they have no entry in a language.
NOT_USER_CALLED = ("status_text", "error_kind", "work_length", "struct_size")
# Source files that count for each language folder; `readme` is True where a README counts.
LANGUAGES: dict[str, tuple[tuple[str, ...], bool]] = {
    "go": ((".go",), False),
    "python": ((".py", ".pyi"), False),
    "wasm": ((".rs", ".js", ".mjs", ".ts"), False),
    "r": ((".R", ".c", ".Rd"), False),
    "perl": ((".pm", ".pl", ".t"), False),
    "java": ((".java",), False),
    "csharp": ((".cs",), False),
    "ada": ((".ads", ".adb"), False),
    "fortran": ((".f90",), False),
    "matlab": ((".m", ".c", ".h"), False),
    "excel": ((".ts", ".json"), False),
    "excel-xll": ((".c", ".h"), False),
    "cobol": ((".cob", ".cpy", ".c"), True),
}
SKIP_DIRS = {"node_modules", "target", ".git", "obj", "bin"}
BAD_REASONS = ("not written yet", "todo", "tbd", "later", "not yet", "missing")
IDENT = re.compile(r"[A-Za-z][A-Za-z0-9_]*")


def squash(name: str) -> str:
    """Name in lower case without `_`."""
    return name.replace("_", "").lower()


def header_functions(root: Path) -> list[str]:
    """Return the function names of the headers, without the header prefix."""
    names: list[str] = []
    for h in sorted((root / HEADER_DIR).glob("*.h")):
        for raw in re.findall(r"^[\w\s\*]+?\b(rm_\w+)\s*\(", h.read_text(), re.MULTILINE):
            n = raw
            for p in HEADER_PREFIXES:
                if raw.startswith(p):
                    n = raw[len(p) :]
                    break
            if n not in names and n not in NOT_USER_CALLED:
                names.append(n)
    return names


def candidates(ident: str) -> set[str]:
    """Names that one identifier of a source file can stand for."""
    out = set()
    start = squash(ident)
    forms = {start}
    for p in LANGUAGE_PREFIXES:
        if start.startswith(p):
            forms.add(start[len(p) :])
    for form in forms:
        cur = form
        out.add(cur)
        changed = True
        while changed:
            changed = False
            for e in ENDINGS:
                if cur.endswith(e) and len(cur) > len(e):
                    cur = cur[: -len(e)]
                    out.add(cur)
                    changed = True
    return out


def language_names(root: Path, lang: str) -> set[str]:
    """All names that the source files of one language folder can stand for."""
    exts, readme = LANGUAGES[lang]
    names: set[str] = set()
    for f in sorted((root / lang).rglob("*")):
        if not f.is_file() or SKIP_DIRS & set(f.relative_to(root).parts):
            continue
        is_readme = f.name.lower().startswith("readme")
        if is_readme and not readme:
            continue
        if not is_readme and f.suffix not in exts:
            continue
        in_tests = bool({"tests", "test"} & set(f.relative_to(root / lang).parts))
        if in_tests and not readme:
            continue
        text = f.read_text(errors="replace")
        for ident in IDENT.findall(text):
            names |= candidates(ident)
    return names


def parse_exceptions(text: str) -> list[tuple[str, str, str]]:
    """Rows (language, function, reason) of the table of the coverage page."""
    rows = []
    for line in text.splitlines():
        cells = [c.strip().strip("`") for c in line.strip().strip("|").split("|")]
        head = cells[0]
        is_row = line.startswith("|") and len(cells) >= 3
        if is_row and head not in ("Language", "") and not set(head) <= set("-: "):
            rows.append((cells[0], cells[1], cells[2]))
    return rows


def check_language(
    lang: str, funcs: list[str], have: set[str], excepted: dict[str, str]
) -> tuple[int, list[str], set[str]]:
    """Return (count present, problems, exception keys used) for one language."""
    problems: list[str] = []
    used: set[str] = set()
    count = 0
    for fn in funcs:
        present = squash(fn) in have
        count += present
        wild = "*_f32" in excepted and fn.endswith("_f32")
        key = fn if fn in excepted else ("*_f32" if wild else "")
        if key:
            used.add(key)
            if present:
                problems.append(f"{lang}: exception for `{fn}` is not necessary: it is there")
        elif not present:
            problems.append(f"{lang}: function `{fn}` is absent")
    return count, problems, used


def check_rows(
    rows: list[tuple[str, str, str]], funcs: list[str], used: set[tuple[str, str]]
) -> list[str]:
    """Problems of the exception rows themselves."""
    problems: list[str] = []
    for lg, f, r in rows:
        if lg not in LANGUAGES:
            problems.append(f"{COVERAGE}: unknown language `{lg}`")
        elif any(b in r.lower() for b in BAD_REASONS) or not r.strip():
            problems.append(f"{lg}: exception for `{f}` has no real reason: {r!r}")
        elif f != "*_f32" and f not in funcs:
            problems.append(f"{lg}: exception names `{f}`, which is not in the header")
        elif (lg, f) not in used and f == "*_f32":
            problems.append(f"{lg}: exception `*_f32` is not necessary: no such function")
    return problems


def check(root: Path) -> tuple[list[str], list[str]]:
    """Return (report lines, problems)."""
    funcs = header_functions(root)
    if not funcs:
        return [], [f"no function name found in {HEADER_DIR}"]
    page = root / COVERAGE
    problems: list[str] = [] if page.exists() else [f"{COVERAGE} is missing"]
    rows = parse_exceptions(page.read_text()) if page.exists() else []
    report: list[str] = []
    used: set[tuple[str, str]] = set()
    for lang in LANGUAGES:
        if not (root / lang).is_dir():
            problems.append(f"{lang}: folder is missing")
            continue
        excepted = {f: r for (lg, f, r) in rows if lg == lang}
        count, probs, keys = check_language(lang, funcs, language_names(root, lang), excepted)
        problems += probs
        used |= {(lang, k) for k in keys}
        report.append(f"{lang}: {count} of {len(funcs)} functions")
    return report, problems + check_rows(rows, funcs, used)


def blocking(problems: list[str], open_langs: tuple[str, ...]) -> list[str]:
    """Return the problems that stop the gate: all, except those of a folder that is still open."""
    return [p for p in problems if p.split(":", 1)[0] not in open_langs]


def run(root: Path, *, report_only: bool = False, open_langs: tuple[str, ...] = ()) -> int:
    """Print the report and the problems; return the exit code.

    With --report the code is 0. With --open=a,b an absent function in a folder that is not
    named is an error; the problems of the named folders are listed and do not stop the gate.
    """
    report, problems = check(root)
    for line in report:
        print(line)
    fatal = 0
    for p in problems:
        print(f"PROBLEM: {p}")
    return 1 if blocking(problems, open_langs) and not report_only else 0


def _copy_tree(tree: Path, lang: str) -> None:
    """Copy the header folder, docs and every language folder into tree."""
    tree.mkdir()
    names = {HEADER_DIR.split("/", 1)[0], "docs", lang, *LANGUAGES}
    for d in sorted(names):
        if (ROOT / d).is_dir():
            shutil.copytree(ROOT / d, tree / d, ignore=shutil.ignore_patterns(*SKIP_DIRS))


def _extra_cases(tree: Path, lang: str, funcs: list[str], known: set[str]) -> str:
    """Bad exceptions and the open list; return an error text or an empty string."""
    page = tree / COVERAGE
    base = page.read_text()
    cases = (
        (f"| {lang} | {funcs[0]} | not written yet |", "bad reason"),
        (f"| go | {funcs[1]} | other name |", "not necessary"),
    )
    for row, why in cases:
        page.write_text(base + "\n" + row + "\n")
        if not set(check(tree)[1]) - known:
            return f"{why} did not fail"
    sample = ["java: function `inverse` is absent", "matlab: function `trace` is absent"]
    if blocking(sample, ("matlab",)) != sample[:1] or blocking(sample, ()) != sample:
        return "the open list does not work"
    return ""


def self_test() -> int:
    """Copy the tree, remove one function from one folder: the check must name it."""
    funcs = header_functions(ROOT)
    if not funcs:
        print("self-test: no functions")
        return 1
    lang, fn = "go", funcs[0]
    with tempfile.TemporaryDirectory() as tmp:
        tree = Path(tmp) / "tree"
        _copy_tree(tree, lang)
        known = set(check(tree)[1])  # gaps that exist before the removal are not the test
        pat = re.compile(re.escape(fn).replace("_", "_?"), re.IGNORECASE)
        for f in (tree / lang).rglob("*"):
            if f.is_file() and f.suffix in LANGUAGES[lang][0]:
                f.write_text(pat.sub("removed", f.read_text(errors="replace")))
        if f"{lang}: function `{fn}` is absent" not in set(check(tree)[1]) - known:
            print(f"self-test: the check did not name {fn} in {lang}")
            return 1
        err = _extra_cases(tree, lang, funcs, known)
        if err:
            print(f"self-test: {err}")
            return 1
    print("self-test: ok")
    return 0


def open_option(args: list[str]) -> tuple[str, ...]:
    """Return the folder names of --open=a,b (empty without the option)."""
    for a in args:
        if a.startswith("--open="):
            return tuple(x for x in a.removeprefix("--open=").split(",") if x)
    return ()


if __name__ == "__main__":
    sys.exit(
        self_test()
        if "--self-test" in sys.argv[1:]
        else run(
            ROOT,
            report_only="--report" in sys.argv[1:],
            open_langs=open_option(sys.argv[1:]),
        )
    )
