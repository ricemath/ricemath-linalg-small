//! `NuGet` packaging and release contract.

fn read(path: &str) -> String {
    std::fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR"))).unwrap()
}

#[test]
fn nuget_workflow_uploads_the_artifact_and_has_no_publish_step_or_key() {
    // Given nuget.yml, when read, then it uploads nuget-package, publishes nothing, holds no key,
    // and every action has a full commit id.
    let text = read(".github/workflows/nuget.yml");
    assert!(text.contains("tags: ['v*']"));
    assert!(text.contains("workflow_dispatch:"));
    assert!(text.contains("name: nuget-package\n"));
    assert!(text.contains("bash csharp/pack.sh target/csharp/native"));
    for forbidden in [
        "nuget push",
        "secrets.",
        "environment:",
        "NUGET_API_KEY",
        "id-token",
    ] {
        assert!(!text.contains(forbidden), "{forbidden}");
    }
    let mut uses = 0;
    for line in text.lines().filter(|line| line.contains("uses:")) {
        uses += 1;
        let (action, suffix) = line.split_once('@').unwrap();
        let pin = suffix.split_whitespace().next().unwrap();
        assert!(!action.contains("ricemath/"));
        assert!(pin.len() == 40 && pin.bytes().all(|byte| byte.is_ascii_hexdigit()));
    }
    assert!(uses > 0);
    for rid in [
        "linux-x64",
        "linux-arm64",
        "osx-x64",
        "osx-arm64",
        "win-x64",
    ] {
        assert!(text.contains(&format!("rid: {rid}\n")));
    }
}

#[test]
fn pack_script_packs_checks_and_replays_from_a_local_folder() {
    // Given csharp/pack.sh, when read, then it packs, checks the package and replays the fixtures.
    let script = read("csharp/pack.sh");
    assert!(script.contains("dotnet pack csharp/src"));
    assert!(script.contains("dotnet restore \"$out/pkgtest\" --source \"$out/pkg\""));
    assert!(script.contains("PackageReplay.dll"));
    let gate = read("tools/gate.sh");
    assert!(gate.contains("bash csharp/pack.sh\n"));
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
    let script = read("csharp/pack.sh");
    assert!(script.contains("need(f\"<version>{version}</version>\" in spec"));
}
