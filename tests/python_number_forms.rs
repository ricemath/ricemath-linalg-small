//! Replay the Python wheel tests, including integer-only number-form coverage.

#[test]
fn python_wheel_preserves_integer_only_number_forms_and_fixtures() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("python").is_dir() {
        return;
    }
    let build = std::process::Command::new("python3")
        .current_dir(root)
        .args(["-I", "python/build_backend.py", "target/python-wheel"])
        .output()
        .expect("python3 runs");
    assert!(
        build.status.success(),
        "{}{}",
        String::from_utf8_lossy(&build.stdout),
        String::from_utf8_lossy(&build.stderr)
    );
    let output = std::process::Command::new("python3")
        .current_dir(root)
        .args(["-I", "python/tests/check_wheel.py"])
        .output()
        .expect("python3 runs");
    assert!(
        output.status.success(),
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
}
