//! `NuGet` packaging and release contract.

fn read(path: &str) -> String {
    std::fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR"))).unwrap()
}

#[test]
fn nuget_actions_are_pinned_and_publish_is_tag_only() {
    // Given nuget.yml, when read, then only a v* tag publishes, each action has a full
    // commit id, and no uses line names a workflow of another repository.
    let text = read(".github/workflows/nuget.yml");
    assert!(text.contains("tags: ['v*']"));
    assert!(text.contains("workflow_dispatch:"));
    assert!(
        text.contains("if: github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')")
    );
    assert_eq!(text.matches("startsWith(github.ref").count(), 1);
    assert!(text.contains("environment: nuget\n"));
    let mut uses = 0;
    for line in text.lines().filter(|line| line.contains("uses:")) {
        uses += 1;
        let (action, suffix) = line.split_once('@').unwrap();
        let pin = suffix.split_whitespace().next().unwrap();
        assert!(!action.contains("ricemath/"));
        assert!(!action.contains(".github/workflows"));
        assert!(pin.len() == 40 && pin.bytes().all(|byte| byte.is_ascii_hexdigit()));
    }
    assert!(uses > 0);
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
    for rid in [
        "linux-x64",
        "linux-arm64",
        "osx-x64",
        "osx-arm64",
        "win-x64",
        "win-arm64",
    ] {
        assert!(text.contains(&format!("rid: {rid}\n")));
    }
    assert!(text.contains("Missing NuGet secret"));
    assert!(text.contains("Version already on NuGet"));
    assert!(text.contains("-u RICEMATH_LINALG_SMALL_LIB"));
}

#[test]
fn nuget_package_metadata_has_licence_readme_repository_and_cargo_version() {
    // Given the package project and the gate, when read, then the metadata fields exist and
    // the gate takes the version from Cargo.toml.
    let project = read("csharp/src/RiceMath.LinalgSmall.csproj");
    for needle in [
        "<PackageId>RiceMath.LinalgSmall</PackageId>",
        "<PackageLicenseExpression>MIT OR Apache-2.0</PackageLicenseExpression>",
        "<PackageReadmeFile>README.md</PackageReadmeFile>",
        "<RepositoryUrl>https://github.com/ricemath/ricemath-linalg-small</RepositoryUrl>",
        "<PackageProjectUrl>https://ricemath.com</PackageProjectUrl>",
    ] {
        assert!(project.contains(needle), "{needle}");
    }
    assert!(!project.contains("<PackageReference"));
    let cargo = read("Cargo.toml");
    let version = cargo
        .lines()
        .find_map(|line| line.strip_prefix("version = \""))
        .and_then(|rest| rest.strip_suffix('"'))
        .unwrap();
    assert!(project.contains(&format!("<Version>{version}</Version>")));
    let gate = read("tools/gate.sh");
    assert!(gate.contains("dotnet pack csharp/src/RiceMath.LinalgSmall.csproj"));
    assert!(gate.contains("field(\"version\") == version"));
}
