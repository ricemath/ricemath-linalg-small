//! The guides in docs/guide/: the page check and its self-test pass. The crate package has no
//! docs/guide/ or tools/ folder, so the test passes with a message when they are not there.

use std::path::Path;
use std::process::Command;

/// Run the check script with the given arguments; `None` when the folder or python3 is absent.
#[cfg(test)]
fn check(args: &[&str]) -> Option<(bool, String)> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("docs/guide").is_dir() || !root.join("tools/check_guides.py").is_file() {
        println!("skipped: docs/guide or tools/check_guides.py is not in this package");
        return None;
    }
    let out = Command::new("python3")
        .current_dir(root)
        .args(["-I", "tools/check_guides.py"])
        .args(args)
        .output()
        .ok()?;
    Some((
        out.status.success(),
        String::from_utf8_lossy(&out.stdout).into_owned(),
    ))
}

#[test]
fn guides_pass_the_static_check() {
    // Given the guides, when the check runs, then it exits 0 and counts at least four pages.
    if let Some((ok, text)) = check(&[]) {
        assert!(ok, "{text}");
        assert!(text.contains("guides: ok, "), "{text}");
    }
}

#[test]
fn check_rejects_bad_pages_in_its_self_test() {
    // Given a wrong page or index, when the self-test runs, then the check fails for it.
    if let Some((ok, text)) = check(&["--self-test"]) {
        assert!(ok, "{text}");
    }
}

#[test]
fn readme_links_the_guide_index() {
    // Given README.md, when read, then it links docs/guide/index.md after the install section.
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let Ok(text) = std::fs::read_to_string(root.join("README.md")) else {
        println!("skipped: README.md is not in this package");
        return;
    };
    let link = text
        .find("](docs/guide/index.md)")
        .expect("link to the guide index");
    assert!(link > text.find("\n## Install").expect("install section"));
}
