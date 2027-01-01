//! Static acceptance checks. Native arithmetic tests run only in the Blood verification step.
//! These checks read repository files and are excluded from the Rust crate archive.

use std::fs;
use std::path::Path;

#[cfg(test)]
fn read(name: &str) -> String {
    fs::read_to_string(Path::new(env!("CARGO_MANIFEST_DIR")).join(name)).unwrap()
}

#[test]
fn workspace_manifests() {
    if !Path::new(env!("CARGO_MANIFEST_DIR")).join("blood").is_dir() {
        eprintln!("Blood repository sources are absent");
        return;
    }
    // Given the workspace, when read, then its four members and capability limits match the port.
    let workspace = read("blood/workspace.blood");
    assert!(workspace.contains("members: [\"linalg_small\", \"check\", \"example\", \"bench\"]"));
    assert!(workspace.contains("toolchain: \"0.0.25\""));
    let package = read("blood/linalg_small/package.blood");
    assert_eq!(
        package.trim(),
        "Package { name: \"ricemath_linalg_small\", version: \"0.1.0\", caps: [] }"
    );
    assert!(read("Cargo.toml").contains("version = \"0.1.0\""));
    let check = read("blood/check/package.blood");
    for field in [
        "entry: \"check.main\"",
        "deps: [Dep { name: \"ricemath_linalg_small\" }]",
        "caps: [.Env, .Fs, .Stdio]",
    ] {
        assert!(check.contains(field), "{field}");
    }
    assert!(!check.contains("ffi"));
    let ignore = read(".gitignore");
    assert!(ignore.contains("blood/.blood/\n") && ignore.contains("blood/*/.blood/\n"));
    assert!(read("blood/check/main.blood").contains("ERROR: the Blood functions and the table"));
}

#[test]
fn library_has_only_native_blood_and_private_arithmetic() {
    if !Path::new(env!("CARGO_MANIFEST_DIR")).join("blood").is_dir() {
        eprintln!("Blood repository sources are absent");
        return;
    }
    // Given the library files, when inspected, then no host or foreign linkage is used.
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("blood/linalg_small");
    for entry in fs::read_dir(folder).unwrap() {
        let path = entry.unwrap().path();
        assert_eq!(path.extension().unwrap(), "blood");
        if path.file_name().unwrap() == "package.blood" {
            continue;
        }
        let source = fs::read_to_string(&path).unwrap();
        assert!(source.starts_with("namespace ricemath_linalg_small\n"));
        for line in source.lines().filter(|line| !line.trim().starts_with("//")) {
            for forbidden in ["extern ", "ffi", "std.sys."] {
                assert!(!line.contains(forbidden), "{}: {line}", path.display());
            }
            for name in [
                "exp", "exp2", "expm1", "ln", "log1p", "log2", "log10", "pow", "sin", "cos",
                "sin_cos", "tan", "asin", "acos", "atan", "atan2", "sinh", "cosh", "tanh", "cbrt",
                "hypot", "erf", "erfc",
            ] {
                assert!(!line.contains(&format!(".{name}(")), "{line}");
            }
        }
    }
    let wide = read("blood/linalg_small/wide.blood");
    assert!(!wide.contains("pub "));
    assert!(wide.contains("priv struct Word { high: u64, low: u64 }"));
}

#[test]
fn compiler_fault_record() {
    if !Path::new(env!("CARGO_MANIFEST_DIR")).join("blood").is_dir() {
        eprintln!("Blood repository sources are absent");
        return;
    }
    // Given the developer record, when read, then it has its purpose and reproducibility outline.
    let record = read("blood/COMPILER-BUGS.md");
    assert!(record.starts_with("# Blood compiler and tool faults\n\nBlood developers"));
    assert!(!record.contains("<!-- user-page -->"));
    for part in [
        "small complete program",
        "package.blood",
        "Exact commands",
        "blood --version",
        "OS version",
        "processor architecture",
        "Expected output",
        "actual output with full messages",
        "Workaround",
        "sizes tried",
    ] {
        assert!(record.contains(part), "{part}");
    }
}

#[test]
fn verification_uses_fresh_offline_work_copy() {
    if !Path::new(env!("CARGO_MANIFEST_DIR")).join("blood").is_dir() {
        eprintln!("Blood repository sources are absent");
        return;
    }
    // Given the verification step, when inspected, then Blood runs only in its fresh work copy.
    let step = read("tools/gate.d/66-blood.sh");
    for part in [
        "shutil.rmtree(work)",
        "ignore=shutil.ignore_patterns('.blood')",
        "cd target/blood/work",
        "ulimit -v 8388608",
        "BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1",
        "nice -n 10 blood check",
        "nice -n 10 blood test",
        "nice -n 10 blood lint",
        "MISSING TOOL: blood",
    ] {
        assert!(step.contains(part), "{part}");
    }
    assert!(step.contains("cargo run --offline --locked --quiet --example blood_table"));
}

#[test]
fn repository_acceptance_checks_are_not_packaged() {
    if !Path::new(env!("CARGO_MANIFEST_DIR")).join("blood").is_dir() {
        eprintln!("Blood repository sources are absent");
        return;
    }
    // Given the Rust package, when its file policy is read, then repository-only Blood checks are excluded.
    let manifest = read("Cargo.toml");
    assert!(manifest.contains("\"!/tests/blood_foundation.rs\""));
}

#[test]
fn exact_modules_keep_integer_signatures_and_native_boundaries() {
    if !Path::new(env!("CARGO_MANIFEST_DIR")).join("blood").is_dir() {
        eprintln!("Blood repository sources are absent");
        return;
    }
    // Given these integer Rust APIs, when inspected, then no floating twins or excluded forms exist.
    let modules = [
        ("determinant", "determinant"),
        ("polynomial", "characteristic_polynomial"),
        ("solve", "solve"),
        ("solve", "adjugate"),
    ];
    for (module, name) in modules {
        let source = read(&format!("blood/linalg_small/{module}.blood"));
        assert!(source.contains(&format!("pub fn {name}(a: [i64], n: u64,")));
        assert!(source.contains("mut work: [Word]"));
        assert!(source.contains("fails { Error }"));
        for suffix in ["_f32", "_ratio", "_i64", "_u", "_propagate"] {
            assert!(!source.contains(&format!("fn {name}{suffix}(")));
        }
        assert!(!source.contains("struct Word"));
        assert!(!source.contains("needs {"));
        assert!(!source.contains("f64") && !source.contains("f32"));
        let tests = read(&format!("blood/linalg_small/{module}_tests.blood"));
        assert!(tests.contains("test \"") && tests.contains(".Err(Error."));
        assert!(tests.contains("18446744073709551615"));
    }
    // Given the numerical modules, when their helpers are read, then they use the existing wide step.
    assert!(read("blood/linalg_small/determinant.blood").contains("module_value(step("));
    let solve = read("blood/linalg_small/solve.blood");
    assert!(solve.contains("module_value(step("));
    assert!(solve.contains("word_gcd("));
    assert!(solve.contains("bareiss_in_place(mut work, last, function)?"));
    let polynomial = read("blood/linalg_small/polynomial.blood");
    assert!(polynomial.contains("signed_mul(aik,"));
    assert!(polynomial.contains("signed_add("));
}

#[test]
fn replay_inputs_cover_fixtures_and_match_the_native_multiset() {
    // Given embedded inputs, all fixture inputs must occur in both native and Rust case sets.
    if !Path::new(env!("CARGO_MANIFEST_DIR")).join("blood").is_dir() {
        eprintln!("Blood repository sources are absent");
        return;
    }
    let rust = read("examples/blood_table/cases.rs");
    let blood = read("blood/check/cases.blood");
    let inputs: Vec<_> = rust
        .lines()
        .filter_map(|line| {
            line.trim()
                .strip_prefix('"')
                .and_then(|s| s.strip_suffix("\","))
        })
        .collect();
    assert_eq!(inputs.len(), blood.matches("rows.push(").count());
    for input in &inputs {
        assert!(blood.contains(&format!("rows.push(\"{input}\")")));
    }
    let names = [
        "determinant",
        "adjugate",
        "characteristic_polynomial",
        "solve",
    ];
    for name in names {
        assert!(
            inputs
                .iter()
                .filter(|row| row.starts_with(&format!("{name}\\t")))
                .count()
                >= 3
        );
    }
    for fixture in ["tests/fixtures/values.tsv", "tests/fixtures/spaces.tsv"] {
        for row in read(fixture).lines() {
            let fields: Vec<_> = row.split('\t').collect();
            if !names.contains(&fields[0]) {
                continue;
            }
            let args: Vec<_> = fields[1].split(';').collect();
            let b = args.get(2).copied().unwrap_or("");
            let key = format!("{}\\t{}\\t{}\\t{}\\t", fields[0], args[0], args[1], b);
            assert!(inputs.iter().any(|input| input.starts_with(&key)), "{key}");
        }
    }
    let example = read("examples/blood_table.rs");
    assert!(!example.contains("read_to_string") && !example.contains("include_str!"));
    assert!(example.contains("Error::Write") && example.contains("Error::RankDeficient"));
}
