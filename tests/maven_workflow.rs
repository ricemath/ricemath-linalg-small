//! Maven packaging and release contract.

#[test]
fn maven_actions_are_pinned_and_publish_is_tag_only() {
    // Given the workflow, when read, then only a version tag can publish.
    let text = std::fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/.github/workflows/maven.yml"
    ))
    .unwrap();
    assert!(text.contains("tags: ['v*']"));
    assert!(text.contains("workflow_dispatch:"));
    assert!(
        text.contains("if: github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')")
    );
    assert!(text.contains("environment: maven-central"));
    for line in text.lines().filter(|line| line.contains("uses:")) {
        let (action, suffix) = line.split_once('@').unwrap();
        let pin = suffix.split_whitespace().next().unwrap();
        assert!(!action.contains("ricemath/"));
        assert!(pin.len() == 40 && pin.bytes().all(|byte| byte.is_ascii_hexdigit()));
    }
    for runner in [
        "ubuntu-24.04",
        "ubuntu-24.04-arm",
        "macos-15-intel",
        "macos-15",
        "windows-2025",
        "windows-11-arm",
    ] {
        assert!(text.contains(&format!("os: {runner}\n")));
    }
    for platform in [
        "linux-x86_64",
        "linux-aarch64",
        "macos-x86_64",
        "macos-aarch64",
        "windows-x86_64",
        "windows-aarch64",
    ] {
        assert!(text.contains(platform));
    }
    assert!(text.contains("Missing Maven Central secrets"));
    assert!(text.contains("Version already on Maven Central"));
    assert!(text.contains("https://repo.maven.apache.org/maven2/"));
    assert!(text.contains("com.ricemath.linalgsmall.BindingTest"));
}
