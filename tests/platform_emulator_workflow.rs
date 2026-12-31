//! Alpine crate lookup with star expansion, and the emulator step order in platform-tests.yml.
#![cfg(unix)]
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

#[cfg(test)]
fn run_binfmt_version_step(docker_body: &str, tag: &str) -> (i32, String) {
    // Given a docker stand-in with the given body, when the version step runs, then its exit code and stdout are returned.
    let dir = std::env::temp_dir().join(format!("linalgsmall-binfmt-{}-{tag}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let docker = dir.join("docker");
    std::fs::write(&docker, format!("#!/bin/sh\n{docker_body}\n")).unwrap();
    let mut perms = std::fs::metadata(&docker).unwrap().permissions();
    std::os::unix::fs::PermissionsExt::set_mode(&mut perms, 0o755);
    std::fs::set_permissions(&docker, perms).unwrap();
    let text = workflow_text();
    let begin = text.find("# BEGIN binfmt-version\n").unwrap();
    let end = text.find("# END binfmt-version\n").unwrap();
    let script = text[begin..end].to_owned();
    let path = format!(
        "{}:{}",
        dir.display(),
        std::env::var("PATH").unwrap_or_default()
    );
    let output = Command::new("bash")
        .args(["-e", "-c", &script])
        .env("PATH", path)
        .output()
        .unwrap();
    std::fs::remove_dir_all(&dir).unwrap();
    (
        output.status.code().unwrap(),
        String::from_utf8_lossy(&output.stdout).into_owned(),
    )
}

#[test]
fn binfmt_version_is_read_from_standard_error() {
    // Given a docker that writes the version to standard error only, when the step runs, then it exits 0 and reports 8.0.0.
    let (code, stdout) = run_binfmt_version_step("echo 'binfmt version v8.0.0' >&2", "stderr");
    assert_eq!(code, 0);
    assert!(stdout.contains("binfmt version 8.0.0"), "{stdout}");
}

#[test]
fn binfmt_version_step_fails_when_no_version_is_written() {
    // Given a docker that writes nothing, when the step runs, then it exits 1.
    let (code, _stdout) = run_binfmt_version_step("true", "empty");
    assert_eq!(code, 1);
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

#[test]
fn emulated_cross_test_uses_the_number_crate_copy_in_the_unpacked_folder() {
    // Given the emulated job, when its cross step is read, then the crate is copied inside the unpacked folder and cross gets the relative path.
    let text = workflow_text();
    let copy = text
        .find("cp -r \"$GITHUB_WORKSPACE/vendor/generated/num-core\" \"$pkg_dir/vendor/generated/num-core\"")
        .unwrap();
    let cross = text.find("cross test --release --target").unwrap();
    assert!(copy < cross);
    assert!(
        text.contains(
            "--config 'patch.crates-io.ricemath-core.path=\"vendor/generated/num-core\"'"
        )
    );
}
