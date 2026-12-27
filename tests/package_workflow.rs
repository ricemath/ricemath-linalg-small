//! The platform workflow tests the unpacked crate package in each of its three jobs.
//! This file reads the repository, so it is left out of the package (see `include` in Cargo.toml).

#[cfg(test)]
fn workflow() -> String {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    std::fs::read_to_string(root.join(".github/workflows/platform-tests.yml")).unwrap()
}

#[cfg(test)]
fn job(text: &str, name: &str) -> String {
    let start = text.find(&format!("\n  {name}:\n")).expect("job present");
    let rest = &text[start + 1..];
    let end = rest[1..]
        .find("\n  ")
        .and_then(|_| {
            rest.lines()
                .skip(1)
                .position(|l| l.starts_with("  ") && !l.starts_with("   ") && l.ends_with(':'))
        })
        .map_or(rest.len(), |n| {
            rest.lines().take(n + 1).map(|l| l.len() + 1).sum()
        });
    rest[..end].to_string()
}

#[test]
fn each_job_tests_the_unpacked_package() {
    let text = workflow();
    for name in ["native", "musl", "emulated"] {
        let body = job(&text, name);
        assert!(
            body.contains("cargo package --no-verify --allow-dirty --locked"),
            "{name}"
        );
        assert!(body.contains("tar -xzf"), "{name}");
        assert!(body.contains("package-test"), "{name}");
    }
}

#[test]
fn native_and_alpine_check_for_exactly_one_crate_file() {
    let text = workflow();
    for name in ["native", "musl"] {
        assert!(
            job(&text, name).contains("expected exactly one .crate file"),
            "{name}"
        );
    }
}

#[test]
fn windows_path_goes_through_cygpath() {
    assert!(job(&workflow(), "native").contains("cygpath -u"));
}

#[test]
fn emulated_job_uses_the_cross_config() {
    let text = workflow();
    assert!(job(&text, "emulated").contains("CROSS_CONFIG"));
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    let cross = std::fs::read_to_string(root.join(".github/cross.toml")).unwrap();
    for target in ["s390x-unknown-linux-gnu", "powerpc64le-unknown-linux-gnu"] {
        let table = cross
            .split("[target.")
            .find(|t| t.starts_with(target))
            .unwrap();
        assert!(table.contains("runner = \"native\""), "{target}");
    }
}

#[test]
fn gate_isolates_unpacked_package_from_the_workspace() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    let gate = std::fs::read_to_string(root.join("tools/gate.sh")).unwrap();
    // The unpacked crate is its own workspace root, even when TMPDIR is under target/.
    assert!(gate.contains("[workspace]"));
    // Isolation still rejects python3, node and git, and the checked number crate is used offline.
    assert!(gate.contains("for t in python3 node git; do"));
    assert!(gate.contains("exit 127"));
    assert!(gate.contains("vendor/generated/num-core"));
    assert!(gate.contains("cargo test --offline --config \"$PKG_PATCH\""));
}
