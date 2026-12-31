//! The bibliography check fails, and names the function, on each fault of a small sample.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

/// Write a sample register in a new folder and give its path.
#[cfg(test)]
fn sample(tag: &str, functions: &str, gaps: &str, first: &str) -> PathBuf {
    let root = std::env::temp_dir().join(format!("bibliography-{}-{tag}", std::process::id()));
    drop(fs::remove_dir_all(&root));
    for dir in ["src", "docs/bibliography", "docs/methods"] {
        fs::create_dir_all(root.join(dir)).unwrap();
    }
    fs::write(
        root.join("src/m.rs"),
        "/// Doc.\n///\n/// # Examples\n/// x\npub fn alpha() {}\n\n/// Doc.\n///\n/// # Examples\n/// x\npub fn beta() {}\n",
    )
    .unwrap();
    let works = "[bareiss1968]\nkind = \"paper\"\nauthors = [\"Bareiss\"]\ntitle = \"T\"\nyear = 1968\nchecked = \"no\"\n";
    fs::write(root.join("docs/bibliography/works.toml"), works).unwrap();
    fs::write(root.join("docs/bibliography/functions.toml"), functions).unwrap();
    fs::write(root.join("docs/missing-citations.txt"), gaps).unwrap();
    fs::write(root.join("docs/bibliography/first-gaps.txt"), first).unwrap();
    fs::write(
        root.join("docs/methods/m.md"),
        "## alpha\n\nIt does a thing.\nStep one.\nStep two.\n\n## beta\n\nIt does a thing.\nStep one.\nStep two.\n",
    )
    .unwrap();
    root
}

/// Run the tool: the success flag and its output.
#[cfg(test)]
fn run(root: &Path, flag: &str) -> (bool, String) {
    let tool = Path::new(env!("CARGO_MANIFEST_DIR")).join("tools/bibliography.py");
    let out = Command::new("python3")
        .arg("-I")
        .arg(tool)
        .arg(flag)
        .arg("--root")
        .arg(root)
        .output()
        .unwrap();
    (
        out.status.success(),
        String::from_utf8_lossy(&out.stdout).into_owned(),
    )
}

#[cfg(test)]
fn tool_folder_available() -> bool {
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("tools");
    if !folder.is_dir() {
        println!("bibliography check skipped: tools/ folder is absent");
        false
    } else {
        assert!(
            folder.join("bibliography.py").is_file(),
            "tools/ exists but bibliography.py is absent"
        );
        true
    }
}

#[cfg(test)]
const ALPHA: &str =
    "[\"alpha\"]\nkind = \"derived\"\nmethod = \"docs/methods/m.md#alpha\"\nrefs = []\n";
#[cfg(test)]
const BETA: &str =
    "[\"beta\"]\nkind = \"derived\"\nmethod = \"docs/methods/m.md#beta\"\nrefs = []\n";

/// A good sample passes after `--write`.
#[test]
fn a_good_register_passes() {
    if !tool_folder_available() {
        return;
    }
    let root = sample("good", &format!("{ALPHA}\n{BETA}"), "", "");
    assert!(run(&root, "--write").0);
    let (ok, text) = run(&root, "--check");
    assert!(ok, "{text}");
}

/// A public function with no entry fails and is named.
#[test]
fn a_function_with_no_entry_fails() {
    if !tool_folder_available() {
        return;
    }
    let root = sample("noentry", ALPHA, "", "");
    let (ok, text) = run(&root, "--check");
    assert!(!ok);
    assert!(text.contains("beta: no entry"), "{text}");
}

/// A function with only a `read: none` ref must be in the gap list.
#[test]
fn an_incomplete_function_must_be_in_the_gap_list() {
    if !tool_folder_available() {
        return;
    }
    let none = "[\"beta\"]\nkind = \"algorithm\"\nmethod = \"docs/methods/m.md#beta\"\nrefs = [{ work = \"bareiss1968\", locator = \"missing\", read = \"none\", role = \"algorithm\" }]\n";
    let root = sample("gap", &format!("{ALPHA}\n{none}"), "", "");
    let (ok, text) = run(&root, "--check");
    assert!(!ok && text.contains("beta: incomplete"), "{text}");
    let root = sample(
        "gap2",
        &format!("{ALPHA}\n{none}"),
        "beta\tno text read\n",
        "beta\n",
    );
    assert!(run(&root, "--write").0);
    assert!(run(&root, "--check").0);
}

/// A gap name that is not in `first-gaps.txt` fails; a complete function in the gap list fails.
#[test]
fn a_gap_outside_the_first_list_fails() {
    if !tool_folder_available() {
        return;
    }
    let root = sample("first", &format!("{ALPHA}\n{BETA}"), "alpha\treason\n", "");
    let (ok, text) = run(&root, "--check");
    assert!(!ok);
    assert!(text.contains("alpha: complete"), "{text}");
    assert!(
        text.contains("alpha: a gap that is not in first-gaps.txt"),
        "{text}"
    );
}

/// A name that is not in `src/`, a ref with no work, a via with no key, a missing heading and a
/// direct ref with no locator each fail.
#[test]
fn bad_refs_and_names_fail() {
    if !tool_folder_available() {
        return;
    }
    let bad = [
        "[\"gamma\"]\nkind = \"derived\"\nmethod = \"docs/methods/m.md#alpha\"\nrefs = []\n",
        "[\"alpha\"]\nkind = \"algorithm\"\nmethod = \"docs/methods/m.md#alpha\"\nrefs = [{ work = \"nobody\", locator = \"p 1\", read = \"direct\", role = \"formula\" }]\n",
        "[\"alpha\"]\nkind = \"algorithm\"\nmethod = \"docs/methods/m.md#alpha\"\nrefs = [{ work = \"bareiss1968\", locator = \"p 1\", read = \"via\", role = \"formula\" }]\n",
        "[\"alpha\"]\nkind = \"derived\"\nmethod = \"docs/methods/m.md#nothing\"\nrefs = []\n",
        "[\"alpha\"]\nkind = \"algorithm\"\nmethod = \"docs/methods/m.md#alpha\"\nrefs = [{ work = \"bareiss1968\", locator = \"missing\", read = \"direct\", role = \"formula\" }]\n",
    ];
    let wants = [
        "gamma: not a public function",
        "ref names no work",
        "write 'via'",
        "write a section",
        "needs a locator",
    ];
    for (i, (entry, want)) in bad.iter().zip(wants).enumerate() {
        let root = sample(&format!("bad{i}"), &format!("{entry}\n{BETA}"), "", "");
        let (ok, text) = run(&root, "--check");
        assert!(!ok && text.contains(want), "{want}: {text}");
    }
}

/// A written file that differs from `--write` fails; the made files are not compared.
#[test]
fn a_changed_generated_file_fails() {
    if !tool_folder_available() {
        return;
    }
    let root = sample("diff", &format!("{ALPHA}\n{BETA}"), "", "");
    assert!(run(&root, "--write").0);
    fs::write(root.join("docs/bibliography/works.bib"), "changed\n").unwrap();
    let (ok, text) = run(&root, "--check");
    assert!(ok, "{text}");
    let source = fs::read_to_string(root.join("src/m.rs")).unwrap();
    fs::write(root.join("src/m.rs"), source.replace("/// - ", "/// * ")).unwrap();
    let (ok, text) = run(&root, "--check");
    assert!(!ok && text.contains("m.rs: differs"), "{text}");
}

/// A spec citation may not read more than the register.
#[test]
fn a_spec_citation_may_not_say_more_than_the_register() {
    if !tool_folder_available() {
        return;
    }
    let root = sample("spec", &format!("{ALPHA}\n{BETA}"), "", "");
    fs::create_dir_all(root.join("spec")).unwrap();
    fs::write(
        root.join("spec/a.yaml"),
        "citations:\n  - source: \"x\"\n    work: bareiss1968\n    locator: \"missing\"\n    read: direct\n",
    )
    .unwrap();
    assert!(run(&root, "--write").0);
    let (ok, text) = run(&root, "--check");
    assert!(!ok && text.contains("is more than the register"), "{text}");
}
