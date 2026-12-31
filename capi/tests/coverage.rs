//! Export coverage for the public Rust functions.
#[test]
fn every_public_function_has_an_export() {
    let boundary = include_str!("../src/lib.rs");
    for module in ["determinant", "solve", "echelon", "polynomial"] {
        let source = std::fs::read_to_string(format!("../src/{module}.rs")).unwrap();
        for line in source.lines() {
            if let Some(rest) = line.strip_prefix("pub fn ") {
                let name = rest.split('(').next().unwrap();
                assert!(
                    boundary.contains(&format!("fn rm_linalgsmall_{name}(")),
                    "{name}"
                );
            }
        }
    }
}

#[test]
fn number_forms_follow_the_index_and_document_the_exact_domain() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).parent().unwrap();
    let index = std::fs::read_to_string(root.join("docs/number-forms.tsv")).unwrap();
    let header = include_str!("../include/ricemath_linalg_small.h");
    for row in index.lines().skip(1) {
        let cells: Vec<_> = row.split('\t').collect();
        let name = cells[1];
        let prefix = if matches!(cells[0], "inverse" | "spaces") {
            "rm_python_"
        } else {
            "rm_linalgsmall_"
        };
        assert!(header.contains(&format!("int32_t {prefix}{name}(")), "{name}");
        for (column, suffix) in [(3, "f32"), (5, "ratio"), (6, "i64")] {
            let exported = header.contains(&format!("int32_t {prefix}{name}_{suffix}("));
            assert_eq!(exported, cells[column] != "-", "{name}_{suffix}");
        }
        assert!(!cells[9].is_empty(), "{name}: missing exclusion reason");
    }
    for page in ["docs/c-api.md", "capi/README.md"] {
        let text = std::fs::read_to_string(root.join(page)).unwrap();
        assert!(text.contains("## Number types"), "{page}");
        assert!(text.contains("no floating-point parameter"), "{page}");
        assert!(text.contains("9007199254740993"), "{page}");
    }
}

#[test]
fn the_header_generator_checks_number_form_coverage() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).parent().unwrap();
    let output = std::process::Command::new("python3")
        .current_dir(root)
        .args(["-I", "tools/gen_capi.py", "--check"])
        .output()
        .unwrap();
    assert!(output.status.success(), "{}", String::from_utf8_lossy(&output.stderr));
    assert!(String::from_utf8_lossy(&output.stdout).contains("C number forms: ok"));
}
