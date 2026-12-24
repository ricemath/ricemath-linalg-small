//! Shared workflow inputs and checkout portability.
use std::process::{Command, Output};

#[cfg(test)]
fn repository() -> &'static std::path::Path {
    std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
}

#[cfg(test)]
fn tool_output(tool: &str, args: &[&str]) -> Option<Output> {
    match Command::new(tool)
        .args(args)
        .current_dir(repository())
        .output()
    {
        Ok(output) => Some(output),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => {
            eprintln!("SKIPPED: repository tool check needs {tool}; it is not installed");
            None
        }
        Err(error) => panic!("cannot start {tool}: {error}"),
    }
}

#[cfg(test)]
fn assert_trigger_and_publish(file: &str, text: &str) {
    if file == "wheels.yml" {
        assert!(text.contains("    tags: ['py-v*']\n"));
        assert!(!text.contains("'v*'"));
        assert!(text.contains("  publish:\n    name: publish\n    needs: platform-wheels\n"));
        assert!(text.contains("    if: startsWith(github.ref, 'refs/tags/py-v')\n"));
        assert!(text.contains("    environment: pypi\n"));
        assert!(text.contains("      id-token: write\n"));
    } else {
        assert!(text.contains("    tags: ['v*']\n"));
        assert!(!text.contains("publish"));
        assert!(!text.contains("    steps:"));
    }
}

#[test]
fn release_and_wheels_call_own_workflows() {
    // Given the packages in the base, when callers are read, then their inputs match.
    for (file, workflow, inputs) in [
        (
            "release-ci.yml",
            "platform-tests.yml",
            vec![
                ("crate-name", "ricemath-linalg-small", "Cargo.toml"),
                (
                    "c-library-package",
                    "ricemath-linalg-small-capi",
                    "capi/Cargo.toml",
                ),
                (
                    "wasm-package",
                    "ricemath-linalg-small-wasm",
                    "wasm/Cargo.toml",
                ),
            ],
        ),
        (
            "wheels.yml",
            "platform-wheels.yml",
            vec![
                (
                    "python-package",
                    "pyrmathlinalgsmall",
                    "python/pyproject.toml",
                ),
                (
                    "c-library-package",
                    "ricemath-linalg-small-capi",
                    "capi/Cargo.toml",
                ),
                ("replay-package", "ricemath-linalg-small", "Cargo.toml"),
            ],
        ),
    ] {
        let text =
            std::fs::read_to_string(repository().join(".github/workflows").join(file)).unwrap();
        assert!(text.contains(&format!("    uses: ./.github/workflows/{workflow}\n")));
        for (input, name, manifest) in inputs {
            let package = std::fs::read_to_string(repository().join(manifest)).unwrap();
            assert!(package.contains(&format!("name = \"{name}\"")));
            assert!(text.contains(&format!("      {input}: {name}\n")));
        }
        assert_trigger_and_publish(file, &text);
        assert!(text.contains("  workflow_dispatch:\n"));
        assert!(!text.contains("macos-13"));
        assert!(!text.contains("macos-14"));
    }
    let wheels =
        std::fs::read_to_string(repository().join(".github/workflows/wheels.yml")).unwrap();
    assert!(wheels.contains("      package-kind: ctypes\n"));
    assert!(wheels.contains("      c-library-dir: capi\n"));
    assert!(wheels.contains("      library-stem: ricemath_linalg_small_capi\n"));
    assert!(wheels.contains("      replay-results-variable: LINALGSMALL_REPLAY_RESULTS\n"));
    assert!(wheels.contains(
        "      test-command: python -m unittest discover -s python/tests -p test_package.py -v\n"
    ));
    let capi = std::fs::read_to_string(repository().join("capi/Cargo.toml")).unwrap();
    assert!(capi.contains("name = \"ricemath_linalg_small_capi\""));
}

#[test]
fn text_checkout_uses_lf_even_with_windows_git_settings() {
    // Given text attributes, when Git applies Windows checkout filters, then it keeps LF.
    let Some(attributes) = tool_output(
        "git",
        &[
            "check-attr",
            "text",
            "eol",
            "--",
            "README.md",
            "wasm/js/linalg_small.wasm",
        ],
    ) else {
        return;
    };
    assert!(attributes.status.success(), "{:?}", attributes.stderr);
    let attributes = String::from_utf8(attributes.stdout).unwrap();
    assert!(attributes.contains("README.md: text: auto"));
    assert!(attributes.contains("README.md: eol: lf"));
    assert!(attributes.contains("wasm/js/linalg_small.wasm: text: unset"));
    let checkout = tool_output(
        "git",
        &[
            "-c",
            "core.autocrlf=true",
            "cat-file",
            "--filters",
            "HEAD:README.md",
        ],
    )
    .unwrap();
    assert!(checkout.status.success(), "{:?}", checkout.stderr);
    assert!(checkout.stdout.contains(&b'\n'));
    assert!(!checkout.stdout.contains(&b'\r'));
}

#[test]
fn generated_header_is_current_when_python_is_available() {
    // Given Python, when the header generator checks the repository, then the header is current.
    let Some(output) = tool_output("python3", &["-I", "tools/gen_capi.py", "--check"]) else {
        return;
    };
    assert!(output.status.success(), "{:?}", output.stderr);
}

#[test]
fn repository_checks_skip_with_reasons_when_tools_are_missing() {
    // Given no tools on PATH, when repository checks run, then they report each skip.
    for (test, tool) in [
        (
            "text_checkout_uses_lf_even_with_windows_git_settings",
            "git",
        ),
        (
            "generated_header_is_current_when_python_is_available",
            "python3",
        ),
    ] {
        let output = Command::new(std::env::current_exe().unwrap())
            .args(["--exact", test, "--nocapture"])
            .env("PATH", "")
            .current_dir(repository())
            .output()
            .unwrap();
        assert!(output.status.success(), "{:?}", output.stderr);
        let reason = String::from_utf8(output.stderr).unwrap();
        assert!(reason.contains(&format!(
            "SKIPPED: repository tool check needs {tool}; it is not installed"
        )));
    }
}

#[test]
fn every_uses_line_is_local_or_pinned_to_a_commit() {
    // Given the workflow files, when each `uses:` line is read, then it is local or has a 40-hex commit id.
    let dir = repository().join(".github/workflows");
    let mut seen = 0;
    for entry in std::fs::read_dir(dir).unwrap() {
        let path = entry.unwrap().path();
        if path.extension().and_then(|e| e.to_str()) != Some("yml") {
            continue;
        }
        let text = std::fs::read_to_string(&path).unwrap();
        for line in text.lines() {
            let trimmed = line.trim_start().trim_start_matches("- ");
            let Some(target) = trimmed.strip_prefix("uses:") else {
                continue;
            };
            let target = target.split('#').next().unwrap().trim();
            seen += 1;
            assert!(!target.contains("ricemath"), "{path:?}: {line}");
            if target.starts_with("./") {
                continue;
            }
            let id = target.rsplit_once('@').map_or("", |(_, id)| id);
            assert!(
                id.len() == 40 && id.bytes().all(|b| b.is_ascii_hexdigit()),
                "{path:?}: {line}"
            );
        }
    }
    assert!(seen > 0);
}
