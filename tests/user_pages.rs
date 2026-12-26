//! The user pages: mark, language line, footer and release notes.

use std::path::Path;
use std::process::Command;

#[cfg(test)]
fn root() -> &'static Path {
    Path::new(env!("CARGO_MANIFEST_DIR"))
}

#[cfg(test)]
fn run(args: &[&str]) -> (bool, String) {
    let out = Command::new("python3")
        .current_dir(root())
        .args(["-I", "tools/check_pages.py"])
        .args(args)
        .output()
        .unwrap();
    (
        out.status.success(),
        String::from_utf8_lossy(&out.stdout).into_owned(),
    )
}

#[test]
fn check_passes_and_counts_the_pages() {
    // Given the repository, when the check runs, then it exits 0 and has checked the language pages.
    let (ok, text) = run(&[]);
    assert!(ok, "{text}");
    assert!(text.contains("user pages: ok, "), "{text}");
}

#[test]
fn check_fails_for_a_page_without_the_footer() {
    // Given a page without the footer, when the check runs in its self-test, then it fails and names the page.
    let (ok, text) = run(&["--self-test"]);
    assert!(ok, "{text}");
}

#[test]
fn readme_has_its_sections_and_no_work_text() {
    // Given README.md, when read, then it has the four sections and no text about the work.
    let text = std::fs::read_to_string(root().join("README.md")).unwrap();
    assert!(text.starts_with("# ricemath-linalg-small\n"));
    for part in [
        "\n## Install",
        "\n## Quick start",
        "\n## Functions",
        "\n## Release notes",
    ] {
        assert!(text.contains(part), "{part}");
    }
    assert!(!text.contains("PLAN.md") && !text.contains("\n## Status"));
}
