//! The C archive workflow: pinned actions, current runners, tag-only publish, library names.

#[cfg(test)]
fn root() -> &'static std::path::Path {
    std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
}

#[cfg(test)]
fn workflow() -> String {
    std::fs::read_to_string(root().join(".github/workflows/c-release.yml")).unwrap()
}

#[test]
fn actions_have_full_commit_ids_and_no_retired_runner() {
    // Given c-release.yml, when read, then each action has a full commit id and no runner is retired.
    let text = workflow();
    let mut uses = 0;
    for line in text.lines().filter(|l| l.contains("uses:")) {
        uses += 1;
        let id = line
            .split('@')
            .nth(1)
            .unwrap()
            .split_whitespace()
            .next()
            .unwrap();
        assert!(
            id.len() == 40 && id.bytes().all(|b| b.is_ascii_hexdigit()),
            "{line}"
        );
        assert!(!line.contains("ricemath/"));
    }
    assert!(uses >= 4);
    assert!(!text.contains("macos-13"));
    assert!(!text.contains("macos-14"));
}

#[test]
fn only_a_tag_publishes_and_names_match_cargo() {
    // Given c-release.yml, when read, then a tag publishes and the names are those of Cargo.toml.
    let text = workflow();
    assert!(text.contains("    tags: ['v*', 'c-v*']\n"));
    assert!(text.contains("  workflow_dispatch:\n"));
    assert!(
        text.contains(
            "    if: github.event_name == 'push' && (startsWith(github.ref, 'refs/tags/v')"
        )
    );
    let capi = std::fs::read_to_string(root().join("capi/Cargo.toml")).unwrap();
    assert!(capi.contains("name = \"ricemath-linalg-small-capi\""));
    assert!(capi.contains("name = \"ricemath_linalg_small_capi\""));
    assert!(text.contains("  LIB_CAPI_PACKAGE: ricemath-linalg-small-capi\n"));
    assert!(text.contains("  LIB_CAPI_FILE: ricemath_linalg_small_capi\n"));
    assert!(text.contains("  LIB_HEADER: ricemath_linalg_small.h\n"));
    assert!(root().join("capi/include/ricemath_linalg_small.h").exists());
    for target in [
        "x86_64-unknown-linux-gnu",
        "aarch64-unknown-linux-gnu",
        "x86_64-apple-darwin",
        "aarch64-apple-darwin",
        "x86_64-pc-windows-msvc",
        "aarch64-pc-windows-msvc",
    ] {
        assert!(text.contains(&format!("- target: {target}\n")), "{target}");
    }
}

#[test]
fn c_api_page_has_download_steps_and_platforms() {
    // Given docs/c-api.md, when read, then it has the download steps and the platforms.
    let page = std::fs::read_to_string(root().join("docs/c-api.md")).unwrap();
    assert!(page.contains("## Prebuilt archives"));
    assert!(page.contains("SHA256SUMS.txt"));
    assert!(page.contains("aarch64-pc-windows-msvc"));
}

#[test]
fn matrix_has_arm_windows_levels_and_flags() {
    // Given the matrix of c-release.yml, when read, then ARM Windows and levels v3 and v4 are there.
    let text = workflow();
    assert!(text.contains("- target: aarch64-pc-windows-msvc\n            os: windows-11-arm\n"));
    assert_eq!(text.matches("level: baseline\n").count(), 6);
    for level in ["x86-64-v3", "x86-64-v4"] {
        assert_eq!(
            text.matches(&format!("level: {level}\n")).count(),
            2,
            "{level}"
        );
        let flags = format!("rustflags: -C target-cpu={level} -C target-feature=-fma\n");
        assert_eq!(text.matches(&flags).count(), 2, "{level}");
    }
    assert!(!text.contains("target-cpu=native"));
    assert!(
        text.contains("if [[ \"$LEVEL\" != baseline ]]; then package=\"${package}-${LEVEL}\"; fi")
    );
    assert!(text.contains("arm64' } else { 'x64'"));
    assert!(text.contains("-eq 10"));
}
