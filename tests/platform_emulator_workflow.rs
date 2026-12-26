//! Alpine crate lookup with star expansion, and the emulator step order in platform-tests.yml.
#![cfg(test)]
use std::process::Command;

#[cfg(test)]
fn workflow_text() -> String {
    let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
        .join(".github/workflows/platform-tests.yml");
    std::fs::read_to_string(path).unwrap()
}

#[cfg(test)]
fn find_crate_snippet(text: &str) -> String {
    // Given the Alpine script, when the markers are read, then the lines between them are the lookup.
    let begin = text.find("# BEGIN find-crate\n").unwrap();
    let end = text.find("# END find-crate\n").unwrap();
    text[begin..end].to_owned()
}

#[cfg(test)]
fn run_lookup(count: usize) -> i32 {
    let dir = std::env::temp_dir().join(format!(
        "linalgsmall-find-crate-{}-{count}",
        std::process::id()
    ));
    let package = dir.join("target/package");
    std::fs::create_dir_all(&package).unwrap();
    for index in 0..count {
        std::fs::write(
            package.join(format!("ricemath-linalg-small-0.1.{index}.crate")),
            b"crate",
        )
        .unwrap();
    }
    let script = format!("{}\nexit 0\n", find_crate_snippet(&workflow_text()));
    let status = Command::new("sh")
        .args(["-eu", "-c", &script])
        .current_dir(&dir)
        .env("CRATE_NAME", "ricemath-linalg-small")
        .env_remove("CARGO_TARGET_DIR")
        .status()
        .unwrap();
    std::fs::remove_dir_all(&dir).unwrap();
    status.code().unwrap()
}

#[test]
fn alpine_lookup_finds_exactly_one_crate_with_star_expansion() {
    // Given zero, one and two .crate files, when the Alpine lookup runs, then it exits 1, 0 and 1.
    assert_eq!(run_lookup(0), 1);
    assert_eq!(run_lookup(1), 0);
    assert_eq!(run_lookup(2), 1);
}

#[test]
fn emulator_step_runs_before_the_cross_test_step() {
    // Given the emulated job, when its steps are read, then the binfmt install comes first.
    let text = workflow_text();
    let install = text.find("tonistiigi/binfmt --install all").unwrap();
    let cross_run = text.find("cross test --release").unwrap();
    assert!(install < cross_run);
    assert!(text.contains("docker run --rm --privileged tonistiigi/binfmt --version"));
}
