"""Check native Blood package rules and fresh test counts without running Blood."""

import argparse
import re
import shutil
import sys
import tempfile
import tomllib
from pathlib import Path

FORBIDDEN = [
    "exp",
    "exp2",
    "expm1",
    "ln",
    "log1p",
    "log2",
    "log10",
    "pow",
    "sin",
    "cos",
    "sin_cos",
    "tan",
    "asin",
    "acos",
    "atan",
    "atan2",
    "sinh",
    "cosh",
    "tanh",
    "cbrt",
    "hypot",
    "erf",
    "erfc",
]


def code(text: str) -> str:
    """Remove line comments while preserving quoted strings and line positions."""
    return re.sub(
        r'"(?:\\.|[^"\\])*"|//[^\n]*',
        lambda match: "" if match[0].startswith("//") else match[0],
        text,
    )


def tokens(text: str) -> str:
    """Remove strings too when checking identifiers and calls."""
    return re.sub(r'"(?:\\.|[^"\\])*"', '""', code(text))


def validate(root: Path, version: str) -> list[str]:
    """Return file-specific errors for native-only sources and fixed manifests."""
    errors = []
    workspace = root / "workspace.blood"
    expected = (
        'Workspace { members: ["linalg_small", "check", "example", "bench"], '
        'toolchain: "0.0.25" }'
    )
    if code(workspace.read_text()).strip() != expected:
        errors.append(f"{workspace}: incorrect workspace members or compiler pin")
    library = root / "linalg_small/package.blood"
    expected = (
        f'Package {{ name: "ricemath_linalg_small", version: "{version}", caps: [] }}'
    )
    if code(library.read_text()).strip() != expected:
        errors.append(f"{library}: version, capabilities or dependencies differ")
    check = root / "check/package.blood"
    text = code(check.read_text())
    for field in (
        'entry: "check.main"',
        'deps: [Dep { name: "ricemath_linalg_small" }]',
        "caps: [.Env, .Fs, .Stdio]",
    ):
        if field not in text:
            errors.extend([f"{check}: missing {field}"])
    expected_check = (
        'Package { name: "check" entry: "check.main" '
        'deps: [Dep { name: "ricemath_linalg_small" }] caps: [.Env, .Fs, .Stdio] }'
    )
    if re.sub(r"\s+", "", text) != re.sub(r"\s+", "", expected_check):
        errors.append(f"{check}: foreign linkage or unexpected manifest fields")
    example = root / "example/package.blood"
    expected_example = (
        'Package { name: "example" entry: "example.main" '
        'deps: [Dep { name: "ricemath_linalg_small" }] caps: [.Stdio] }'
    )
    if re.sub(r"\s+", "", code(example.read_text())) != re.sub(
        r"\s+", "", expected_example
    ):
        errors.append(f"{example}: foreign linkage or unexpected manifest fields")
    bench = root / "bench/package.blood"
    expected_bench = (
        'Package { name: "bench" '
        'deps: [Dep { name: "ricemath_linalg_small" }] caps: [] }'
    )
    if re.sub(r"\s+", "", code(bench.read_text())) != re.sub(
        r"\s+", "", expected_bench
    ):
        errors.append(f"{bench}: foreign linkage or unexpected manifest fields")
    allowed = {library, check, example, bench}
    errors.extend(
        f"{manifest}: unexpected package manifest"
        for manifest in root.rglob("package.blood")
        if ".blood" not in manifest.relative_to(root).parts and manifest not in allowed
    )
    errors.extend(source_errors(root))
    return errors


def page_errors(root: Path, sources: Path, output: str | None = None) -> list[str]:
    """Match the complete example and account for every public Rust function."""
    page = (root / "README.md").read_text()
    errors = []
    blocks = re.findall(r"^```blood\n(.*?)^```$", page, re.MULTILINE | re.DOTALL)
    expected = [
        (root / f"example/{name}").read_text()
        for name in ("package.blood", "main.blood")
    ]
    if blocks != expected:
        errors.append(
            "Blood page: example code or manifest differs from blood/example/"
        )
    outputs = re.findall(r"^```text\n(.*?)^```$", page, re.MULTILINE | re.DOTALL)
    if len(outputs) != 1 or (output is not None and outputs != [output]):
        errors.append("Blood page: example output differs from the page")
    rust_names = set()
    native_names = set()
    not_lines = re.findall(r"^Not in this language: (.*)\.$", page, re.MULTILINE)
    for path in sources.rglob("*.rs"):
        rust_names.update(
            re.findall(
                r"^pub\s+(?:const\s+|async\s+)?fn\s+(\w+)",
                code(path.read_text()),
                re.MULTILINE,
            )
        )
    for path in (root / "linalg_small").rglob("*.blood"):
        source = path.read_text()
        native_names.update(re.findall(r"^pub fn (\w+)\(", code(source), re.MULTILINE))
        for name, reason in re.findall(
            r"^// Not ported: (\w+): (.+)$", source, re.MULTILINE
        ):
            if not any(
                re.search(rf"`{name}`[^\n]*{re.escape(reason)}", line)
                for line in not_lines
            ):
                errors.append(f"Blood page: missing omission and reason for {name}")
    omitted = {name for line in not_lines for name in re.findall(r"`(\w+)`", line)}
    errors.extend(
        f"Blood page: public Rust function {name} has no Blood twin or omission"
        for name in sorted(rust_names - native_names - omitted)
    )
    errors.extend(
        f"Blood page: missing shared-number omission {suffix}"
        for suffix in ("_ratio", "_i64", "_u", "_propagate")
        if suffix not in omitted
    )
    return errors


def replay_coverage(root: Path) -> list[str]:
    """Require equal input multisets and fixture inputs for each exact matrix API."""
    errors = []
    repository = Path(__file__).resolve().parent.parent
    rust = (repository / "examples/blood_table/cases.rs").read_text()
    native = (root / "check/cases.blood").read_text()
    rows = re.findall(r'^    "(.*)",$', rust, re.MULTILINE)
    native_rows = re.findall(r'rows.push\("(.*)"\)', native)
    if sorted(rows) != sorted(native_rows):
        errors.append("Blood and Rust replay input multisets differ")
    names = []
    for module in ("echelon", "inverse", "spaces"):
        source = (repository / f"src/{module}.rs").read_text()
        blood = (root / f"linalg_small/{module}.blood").read_text()
        for name in re.findall(r"^pub fn (\w+)\(", source, re.MULTILINE):
            if f"pub fn {name}(" not in blood:
                header = blood.split("pub fn", 1)[0]
                if not re.search(rf"^// Not ported: {name}: .+", header, re.MULTILINE):
                    errors.append(
                        f"{module}: missing port or omission reason for {name}"
                    )
                continue
            names.append(name)
            if sum(row.startswith(name + r"\t") for row in rows) < 3:
                errors.append(f"{name}: fewer than three replay cases")
    errors.extend(fixture_coverage(repository, names, rows))
    return errors


def fixture_coverage(repository: Path, names: list[str], rows: list[str]) -> list[str]:
    """Check embedded matrix inputs against the permitted fixture files."""
    errors = []
    for fixture in ("spaces", "values"):
        for line in (
            (repository / f"tests/fixtures/{fixture}.tsv").read_text().splitlines()
        ):
            fields = line.split("\t")
            name = {
                "positive_definite": "is_positive_definite_exact",
                "least_squares": "least_squares_exact",
            }.get(fields[0], fields[0])
            if name not in names:
                continue
            args = fields[1].split(";")
            # Echelon fixture shape is rows, columns, matrix; inverse is n, matrix.
            if name in ("rank_nullity", "least_squares_exact"):
                descriptor = args[1] + ";"
                if name == "least_squares_exact":
                    descriptor += args[3] + ";"
                key = r"\t".join((name, args[0], args[2], descriptor))
            elif name in (
                "nullspace",
                "nullspace_integer",
                "column_space",
                "row_space",
                "rank",
                "rref",
            ):
                key = r"\t".join((name, args[0], args[2], args[1])) + r"\t"
            else:
                key = r"\t".join((name, args[0], args[1])) + r"\t"
            if not any(row.startswith(key) for row in rows):
                errors.append(f"{name}: missing fixture input {key}")
    return errors


def source_errors(root: Path) -> list[str]:
    """Check declarations, calls and system access in each source."""
    errors = []
    for path in sorted(root.rglob("*.blood")):
        if ".blood" in path.relative_to(root).parts:
            continue
        source = tokens(path.read_text())
        if re.search(r"\bextern\b", source):
            errors.append(f"{path}: foreign declaration")
        if path.name == "package.blood" and re.search(r"\bffi\s*:", source):
            errors.append(f"{path}: ffi entry")
        if "linalg_small" in path.relative_to(root).parts:
            if (
                not path.stem.endswith(("_tests", "_spec"))
                and path.stem != "tests"
                and re.search(r"\bstd\s*\.\s*sys\s*\.", source)
            ):
                errors.append(f"{path}: system access")
            if re.search(r"\b(?:" + "|".join(FORBIDDEN) + r")\s*\(", source):
                errors.append(f"{path}: forbidden math call")
    return errors


def gate_native_errors(text: str) -> list[str]:
    """Reject foreign builds, linker inputs and library search paths in the Blood step."""
    forbidden = (
        r"\b(?:cc|gcc|g\+\+|clang|clang\+\+|rustc)\b|"
        r"\bcargo\s+(?:build|rustc)\b|"
        r"\b(?:LD_LIBRARY_PATH|DYLD_LIBRARY_PATH|LIBRARY_PATH|RUSTFLAGS)\b|"
        r"\.(?:so|a|dylib|dll)\b|(?:^|\s)-l\S+"
    )
    if re.search(forbidden, text, re.MULTILINE):
        return ["Blood gate: foreign build, linkage or library path"]
    return []


def summary(text: str, count: int) -> bool:
    """Accept only a fresh, positive and complete native test run."""
    matches = re.findall(
        r"picked=(\d+) executed=(\d+) passed=(\d+) failed=(\d+) skipped=(\d+) refused=(\d+)",
        text,
    )
    return (
        count > 0
        and len(matches) == 1
        and tuple(map(int, matches[0]))
        == (
            count,
            count,
            count,
            0,
            0,
            0,
        )
    )


def self_test(root: Path, version: str) -> None:
    """Given isolated invalid copies, reject every breach and accept comments."""
    mutations = [
        ("bench/package.blood", "Package {", "Package { ffi: []"),
        ("bench/package.blood", "Package {", 'Package { link: ["libc"]'),
        ("bench/package.blood", "caps: []", "caps: [.Fs]"),
        ("bench/bench.blood", "namespace bench", "extern service Bad {}"),
        ("bench/bench.blood", "namespace bench", "extern fn bad()"),
        ("workspace.blood", '"0.0.25"', '"0.0.24"'),
        (
            "linalg_small/package.blood",
            'version: "' + version + '"',
            'version: "9.0.0"',
        ),
        ("linalg_small/package.blood", "caps: []", "caps: [.Fs]"),
        ("linalg_small/package.blood", "caps: []", "deps: [], caps: []"),
        ("linalg_small/package.blood", "caps: []", "test_deps: [], caps: []"),
        ("check/package.blood", "Package {", "Package { ffi: []"),
        ("check/package.blood", "Package {", 'Package { link: ["libc"]'),
        ("example/package.blood", "Package {", "Package { ffi: []"),
        ("example/package.blood", "Package {", 'Package { link: ["libc"]'),
        ("example/main.blood", "namespace example", "extern fn bad()"),
        (
            "check/package.blood",
            "Package {",
            'Package { deps: [Dep { name: "foreign" }]',
        ),
        (
            "linalg_small/determinant.blood",
            "namespace ricemath_linalg_small",
            "extern fn bad()",
        ),
        (
            "linalg_small/determinant.blood",
            "namespace ricemath_linalg_small",
            "std.sys.Fs.read()",
        ),
    ]
    mutations.extend(
        (
            "linalg_small/determinant.blood",
            "namespace ricemath_linalg_small",
            f"std.{name} (0)",
        )
        for name in FORBIDDEN
    )
    assert not validate(root, version)
    with tempfile.TemporaryDirectory() as directory:
        copy = Path(directory) / "blood"
        shutil.copytree(root, copy, ignore=shutil.ignore_patterns(".blood"))
        for name, before, after in mutations:
            path = copy / name
            original = path.read_text()
            path.write_text(original.replace(before, after, 1))
            assert any(str(path) in error for error in validate(copy, version)), name
            path.write_text(original)
        path = copy / "linalg_small/determinant.blood"
        path.write_text(path.read_text() + "\n// extern fn ffi: std.sys.Fs exp(0)\n")
        assert not validate(copy, version)
    gate = Path("tools/gate.d/66-blood.sh").read_text()
    assert not gate_native_errors(gate)
    for added in (
        "cc input.c -o library",
        "cargo build --manifest-path capi/Cargo.toml",
        "export LD_LIBRARY_PATH=target",
        "blood build -lm",
        "blood build libnative.a",
    ):
        assert gate_native_errors(gate + "\n" + added)
    coverage_self_test(root)
    page_self_test(root)
    good = "picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0"
    assert summary(good, 3)
    for bad in (
        "",
        "executed=0 cached=3",
        good + good,
        good.replace("executed=3", "executed=0"),
        good.replace("passed=3", "passed=2"),
        good.replace("failed=0", "failed=1"),
        good.replace("skipped=0", "skipped=1"),
        good.replace("refused=0", "refused=1"),
    ):
        assert not summary(bad, 3)
    assert not summary(good, 0)
    print("Blood package and summary self-test: ok")


def page_self_test(root: Path) -> None:
    """Reject changed code, output, unlisted functions and missing omission reasons."""
    sources = Path("src")
    assert not page_errors(root, sources)
    with tempfile.TemporaryDirectory() as directory:
        copy = Path(directory) / "blood"
        shutil.copytree(root, copy, ignore=shutil.ignore_patterns(".blood"))
        page = copy / "README.md"
        original = page.read_text()
        for before, after in (
            ("namespace example", "namespace different"),
            ('name: "example"', 'name: "different"'),
        ):
            page.write_text(original.replace(before, after, 1))
            assert any("code or manifest" in e for e in page_errors(copy, sources))
        page.write_text(original)
        match = re.search(r"^```text\n(.*?)^```$", original, re.MULTILINE | re.DOTALL)
        assert match is not None
        output = match[1]
        assert not page_errors(copy, sources, output)
        assert any(
            "output differs" in e
            for e in page_errors(copy, sources, output + "extra\n")
        )
        page.write_text(original.replace("determinant: -14", "determinant: 0", 1))
        assert any("output differs" in e for e in page_errors(copy, sources, output))
        page.write_text(original)
        fake_sources = Path(directory) / "src"
        fake_sources.mkdir()
        (fake_sources / "new.rs").write_text("pub fn unlisted_function() {}\n")
        assert any("unlisted_function" in e for e in page_errors(copy, fake_sources))
        page.write_text(
            original.replace(
                "Not in this language: ",
                "Not in this language: `unlisted_function`, ",
                1,
            )
        )
        assert not page_errors(copy, fake_sources)
        path = copy / "linalg_small/determinant.blood"
        path.write_text(
            "// Not ported: unlisted_function: compiler limitation\n" + path.read_text()
        )
        assert any("omission and reason" in e for e in page_errors(copy, fake_sources))
        page.write_text(
            page.read_text().replace(
                "`unlisted_function`,", "`unlisted_function` (compiler limitation),", 1
            )
        )
        assert not page_errors(copy, fake_sources)
    print("Blood page code, output and public-name self-test: ok")


def coverage_self_test(root: Path) -> None:
    """Reject absent input rows and a public API without its port or omission reason."""
    with tempfile.TemporaryDirectory() as directory:
        copy = Path(directory) / "blood"
        shutil.copytree(root, copy, ignore=shutil.ignore_patterns(".blood"))
        assert not replay_coverage(copy)
        path = copy / "check/cases.blood"
        original = path.read_text()
        remaining = [
            line
            for line in original.splitlines()
            if not line.startswith('    rows.push("trace')
        ]
        path.write_text("\n".join(remaining))
        assert replay_coverage(copy)
        path.write_text(original)
        path = copy / "linalg_small/inverse.blood"
        path.write_text(path.read_text().replace("pub fn trace(", "priv fn trace("))
        assert any("trace" in error for error in replay_coverage(copy))
        path.write_text(path.read_text().replace("priv fn trace(", "pub fn trace("))
        path = copy / "linalg_small/spaces.blood"
        original = path.read_text()
        for name in (
            "rank_nullity",
            "solve_general",
            "least_squares_exact",
            "residual_exact",
            "projection_matrix",
        ):
            path.write_text(original.replace(f"pub fn {name}(", f"priv fn {name}("))
            assert any(name in error for error in replay_coverage(copy)), name
        path.write_text(original)


def main() -> int:
    """Check the source tree, a captured test summary, or isolated mutations."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path("blood"))
    parser.add_argument("--summary", type=Path)
    parser.add_argument("--example-output", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    version = tomllib.loads(Path("Cargo.toml").read_text())["package"]["version"]
    errors = validate(args.root, version)
    errors.extend(replay_coverage(args.root))
    output = args.example_output.read_text() if args.example_output else None
    errors.extend(page_errors(args.root, Path("src"), output))
    errors.extend(gate_native_errors(Path("tools/gate.d/66-blood.sh").read_text()))
    if args.summary:
        count = sum(
            len(re.findall(r'^\s*test "', code(path.read_text()), re.MULTILINE))
            for path in args.root.rglob("*.blood")
            if ".blood" not in path.parts
        )
        output = (
            sys.stdin.read() if str(args.summary) == "-" else args.summary.read_text()
        )
        print(output, end="")
        if not summary(output, count):
            errors.append(f"{args.summary}: expected {count} fresh executed tests")
    for error in errors:
        print(error)
    if errors:
        return 1
    if args.self_test:
        self_test(args.root, version)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
