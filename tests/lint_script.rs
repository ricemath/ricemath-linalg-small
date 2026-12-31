//! Tests of `tools/lint.sh` in a temporary git repository with two language folders and a small
//! PATH that holds only fake linters. No real tool is needed.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};

const BASIC_TOOLS: [&str; 14] = [
    "sh", "git", "dirname", "mktemp", "rm", "sort", "cut", "grep", "sed", "tee", "cat", "touch",
    "uniq", "env",
];

fn find_tool(name: &str) -> Option<PathBuf> {
    ["/usr/bin", "/bin"]
        .iter()
        .map(|d| Path::new(d).join(name))
        .find(|p| p.exists())
}

struct Fixture {
    root: PathBuf,
    bin: PathBuf,
}

fn write_tool(bin: &Path, name: &str, body: &str) {
    let path = bin.join(name);
    fs::write(&path, format!("#!/bin/sh\n{body}\n")).expect("write fake tool");
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        fs::set_permissions(&path, fs::Permissions::from_mode(0o755)).expect("chmod");
    }
}

fn git(root: &Path, args: &[&str]) {
    let status = Command::new("git")
        .args(args)
        .current_dir(root)
        .env("GIT_AUTHOR_NAME", "t")
        .env("GIT_AUTHOR_EMAIL", "t@example.com")
        .env("GIT_COMMITTER_NAME", "t")
        .env("GIT_COMMITTER_EMAIL", "t@example.com")
        .status()
        .expect("git runs");
    assert!(status.success(), "git {args:?}");
}

/// Returns the script path, or None when the folder `tools/` is not there (unpacked crate).
fn script() -> Option<PathBuf> {
    let p = Path::new(env!("CARGO_MANIFEST_DIR")).join("tools");
    if !p.is_dir() || find_tool("git").is_none() {
        eprintln!("lint_script: no tools/ folder or no git here; the test passes");
        return None;
    }
    let s = p.join("lint.sh");
    assert!(s.is_file(), "tools/lint.sh is absent");
    Some(s)
}

fn fixture(tag: &str, script: &Path, with_cobc: bool) -> Fixture {
    let root = std::env::temp_dir().join(format!("lint_script_{tag}_{}", std::process::id()));
    let _ = fs::remove_dir_all(&root);
    let bin = root.join("bin");
    fs::create_dir_all(&bin).expect("bin");
    for tool in BASIC_TOOLS {
        if let Some(src) = find_tool(tool) {
            #[cfg(unix)]
            std::os::unix::fs::symlink(src, bin.join(tool)).expect("link");
        }
    }
    // A fake linter exits with the number in the variable FAKE_EXIT.
    for tool in ["cc", "c++"] {
        write_tool(&bin, tool, "exit ${FAKE_EXIT:-0}");
    }
    if with_cobc {
        write_tool(&bin, "cobc", "exit ${FAKE_EXIT:-0}");
    }
    fs::create_dir_all(root.join("tools")).expect("tools");
    fs::copy(script, root.join("tools/lint.sh")).expect("copy script");
    fs::create_dir_all(root.join("capi/include")).expect("capi");
    fs::create_dir_all(root.join("cobol")).expect("cobol");
    fs::write(root.join("capi/a.c"), "int a;\n").expect("a.c");
    fs::write(root.join("cobol/b.cbl"), "x\n").expect("b.cbl");
    git(&root, &["init", "-q"]);
    git(&root, &["add", "-A"]);
    git(&root, &["commit", "-q", "-m", "start"]);
    git(&root, &["update-ref", "refs/remotes/origin/main", "HEAD"]);
    Fixture { root, bin }
}

fn run(f: &Fixture, args: &[&str], fake_exit: &str) -> Output {
    Command::new("sh")
        .arg("tools/lint.sh")
        .args(args)
        .current_dir(&f.root)
        .env_clear()
        .env("PATH", &f.bin)
        .env("HOME", &f.root)
        .env("FAKE_EXIT", fake_exit)
        .output()
        .expect("script runs")
}

fn text(o: &Output) -> String {
    format!(
        "{}{}",
        String::from_utf8_lossy(&o.stdout),
        String::from_utf8_lossy(&o.stderr)
    )
}

#[test]
fn clean_branch_names_no_language() {
    let Some(s) = script() else { return };
    let f = fixture("clean", &s, true);
    let o = run(&f, &[], "0");
    assert!(o.status.success(), "{}", text(&o));
    assert!(!text(&o).contains("lint:"), "{}", text(&o));
}

#[test]
fn new_file_lints_only_its_language() {
    let Some(s) = script() else { return };
    let f = fixture("new", &s, true);
    fs::write(f.root.join("cobol/c.cbl"), "y\n").expect("new file");
    let o = run(&f, &[], "0");
    let t = text(&o);
    assert!(o.status.success(), "{t}");
    assert!(t.contains("lint: cobol is done"), "{t}");
    assert!(!t.contains("capi"), "{t}");
}

#[test]
fn finding_exits_1_and_names_the_language() {
    let Some(s) = script() else { return };
    let f = fixture("red", &s, true);
    let o = run(&f, &["capi"], "1");
    let t = text(&o);
    assert_eq!(o.status.code(), Some(1), "{t}");
    assert!(t.contains("lint: capi has findings"), "{t}");
}

#[test]
fn missing_tool_fails() {
    let Some(s) = script() else { return };
    let f = fixture("missing", &s, false);
    let o = run(&f, &["cobol"], "0");
    let t = text(&o);
    assert_eq!(o.status.code(), Some(1), "{t}");
    assert!(t.contains("lint: cobol has findings"), "{t}");
}
