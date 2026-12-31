//! The final names and data of the Go module and the Ada package.

use std::path::Path;

#[cfg(test)]
fn root() -> &'static Path {
    Path::new(env!("CARGO_MANIFEST_DIR"))
}

/// Returns the text of a file, or None when its folder is not in this copy.
/// When the folder is there, a missing file is a failure.
#[cfg(test)]
fn folder_text(folder: &str, name: &str) -> Option<String> {
    if !root().join(folder).is_dir() {
        eprintln!("{folder}/ is not in this copy: check skipped");
        return None;
    }
    let path = root().join(folder).join(name);
    Some(std::fs::read_to_string(&path).unwrap_or_else(|e| panic!("{}: {e}", path.display())))
}

#[test]
fn go_module_has_its_final_path() {
    // Given go/go.mod, when read, then the module path is ricemath.com/linalg-small.
    let Some(text) = folder_text("go", "go.mod") else {
        return;
    };
    assert!(
        text.starts_with("module ricemath.com/linalg-small\n"),
        "{text}"
    );
}

#[test]
fn go_package_comment_names_the_package_and_its_example() {
    // Given go/doc.go, when read, then it names the package, the module path and one example.
    let Some(text) = folder_text("go", "doc.go") else {
        return;
    };
    assert!(text.contains("// Package linalgsmall "), "{text}");
    assert!(text.contains("ricemath.com/linalg-small"), "{text}");
    assert!(text.contains("linalgsmall.Determinant("), "{text}");
}

#[test]
fn ada_package_has_its_final_data() {
    // Given ada/alire.toml, when read, then the name, authors, licence and website are the final ones.
    let Some(text) = folder_text("ada", "alire.toml") else {
        return;
    };
    for want in [
        "name = \"ricemath_linalg_small\"\n",
        "authors = [\"Kevin J. Rice\"]\n",
        "licenses = \"MIT OR Apache-2.0\"\n",
        "website = \"https://ricemath.com/linalg-small\"\n",
    ] {
        assert!(text.contains(want), "missing {want:?}");
    }
}
