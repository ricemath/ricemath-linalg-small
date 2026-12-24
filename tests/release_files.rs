//! The first-release files: workflows, Go licence files and the release page.

#[cfg(test)]
fn read(path: &str) -> String {
    std::fs::read_to_string(std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join(path)).unwrap()
}

#[test]
fn workflows_have_no_registry_secret_and_publish_for_their_own_tag() {
    // Given the three workflows, when read, then none has a registry token secret and each tag is its own.
    let release = read(".github/workflows/release.yml");
    let npm = read(".github/workflows/npm.yml");
    let cpan = read(".github/workflows/cpan.yml");
    for text in [&release, &npm] {
        assert!(!text.contains("secrets."));
    }
    assert!(!cpan.contains("secrets.NPM") && !cpan.contains("CARGO_REGISTRY_TOKEN"));
    assert!(release.contains(r#"tags: ["v*"]"#));
    assert!(npm.contains("tags: ['npm-v*']"));
    assert!(cpan.contains(r#"tags: ["perl-v*"]"#));
    assert!(npm.contains("startsWith(github.ref_name, 'npm-v')"));
    assert!(cpan.contains("startsWith(github.ref, 'refs/tags/perl-v')"));
    for text in [&release, &npm, &cpan] {
        for line in text.lines().filter(|l| l.contains("uses:")) {
            let id = line
                .split('@')
                .nth(1)
                .unwrap()
                .split_whitespace()
                .next()
                .unwrap();
            assert_eq!(id.len(), 40, "{line}");
        }
    }
}

#[test]
fn release_page_names_each_registry_tag_and_check() {
    // Given docs/release-first.md, when read, then each registry has its tag and a check.
    let text = read("docs/release-first.md");
    for want in [
        "crates.io",
        "v<version>",
        "npm-v<version>",
        "perl-v<version>",
        "go/v<version>",
        "go list -m",
        "npm view",
        "metacpan.org",
    ] {
        assert!(text.contains(want), "{want}");
    }
}

#[test]
fn go_has_the_licence_files_and_module_path() {
    // Given go/, when read, then the licence files equal the root files and go.mod has the path.
    for name in ["LICENSE-MIT", "LICENSE-APACHE", "NOTICE"] {
        assert_eq!(read(name), read(&format!("go/{name}")));
    }
    assert!(read("go/go.mod").starts_with("module ricemath.com/linalg-small\n"));
}
