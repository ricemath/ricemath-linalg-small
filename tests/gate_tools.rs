//! The gate stops at once when a tool is missing, and names every missing tool.
//! The crate package has no tools/ folder, so the tests pass with a message when the script is not there.

use std::path::Path;
use std::process::{Command, Output};

/// Run `tools/gate.sh --require-tools NAMES` with a PATH that holds only the folders given.
fn run(names: &[&str], path: &str) -> Option<Output> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("tools/gate.sh").is_file() {
        println!("not run: tools/gate.sh is not in this package");
        return None;
    }
    let bash = ["/bin/bash", "/usr/bin/bash"]
        .into_iter()
        .find(|p| Path::new(p).is_file())?;
    Some(
        Command::new(bash)
            .arg("tools/gate.sh")
            .arg("--require-tools")
            .args(names)
            .env("PATH", path)
            .current_dir(root)
            .output()
            .expect("run tools/gate.sh --require-tools"),
    )
}

/// Given a PATH without a tool, when the check runs, then it exits 1 and names each missing tool.
#[test]
fn missing_tools_stop_the_check_and_are_named() {
    let Some(out) = run(&["no-such-tool-one", "no-such-tool-two"], "") else {
        return;
    };
    assert_eq!(out.status.code(), Some(1));
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(text.contains("MISSING TOOL: no-such-tool-one"), "{text}");
    assert!(text.contains("MISSING TOOL: no-such-tool-two"), "{text}");
}

/// Given a PATH with every tool, when the check runs, then it exits 0 and prints nothing.
#[test]
fn present_tools_pass_the_check() {
    let Some(out) = run(&["bash"], "/bin:/usr/bin") else {
        return;
    };
    assert_eq!(out.status.code(), Some(0));
    assert_eq!(String::from_utf8_lossy(&out.stdout), "");
}

/// Given the gate scripts, when they are read, then no line prints SKIPPED for a missing tool.
#[test]
fn gate_scripts_do_not_skip_a_missing_tool() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let gate = root.join("tools/gate.sh");
    if !gate.is_file() {
        println!("not run: tools/gate.sh is not in this package");
        return;
    }
    let mut files = vec![gate];
    if let Ok(dir) = std::fs::read_dir(root.join("tools/gate.d")) {
        files.extend(dir.map(|e| e.expect("entry").path()));
    }
    for file in files {
        let text = std::fs::read_to_string(&file).expect("read script");
        assert!(!text.contains("SKIPPED"), "{}", file.display());
    }
}
