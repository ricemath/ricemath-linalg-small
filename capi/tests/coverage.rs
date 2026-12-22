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
