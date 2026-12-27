//! Linux: the shared library has the SONAME lib<name>.so, and a program linked with its full path
//! records only the short name, so it does not look for the build folder when it starts.
#![cfg(target_os = "linux")]

use std::path::{Path, PathBuf};
use std::process::Command;

const LIB: &str = "libricemath_linalg_small_capi";

fn readelf_dynamic(file: &Path) -> String {
    Command::new("readelf")
        .arg("-d")
        .arg(file)
        .output()
        .map(|out| String::from_utf8_lossy(&out.stdout).into_owned())
        .unwrap_or_default()
}

// The test binary lives in target/<profile>/deps/, and the cdylib in target/<profile>/.
fn shared_library() -> PathBuf {
    let exe = std::env::current_exe().unwrap_or_default();
    let profile_dir = exe
        .parent()
        .and_then(Path::parent)
        .map(Path::to_path_buf)
        .unwrap_or_default();
    profile_dir.join(format!("{LIB}.so"))
}

#[test]
fn shared_library_has_short_soname() {
    let lib = shared_library();
    assert!(lib.is_file(), "missing shared library {}", lib.display());
    let dynamic = readelf_dynamic(&lib);
    assert!(
        dynamic.contains(&format!("Library soname: [{LIB}.so]")),
        "SONAME is not {LIB}.so:\n{dynamic}"
    );
}

#[test]
fn program_linked_by_full_path_needs_only_short_name() {
    let lib = shared_library();
    assert!(lib.is_file(), "missing shared library {}", lib.display());
    let manifest = Path::new(env!("CARGO_MANIFEST_DIR"));
    let dir = std::env::temp_dir().join(format!("capi-soname-{}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap_or_default();
    let program = dir.join("smoke");
    let status = Command::new("cc")
        .args(["-std=c99", "-Wall", "-Wextra", "-Werror", "-pedantic", "-I"])
        .arg(manifest.join("include"))
        .arg(manifest.join("tests/smoke.c"))
        .arg(&lib)
        .args(["-lm", "-ldl", "-lpthread", "-o"])
        .arg(&program)
        .status();
    assert!(matches!(status, Ok(s) if s.success()), "cc failed to link smoke.c");
    let dynamic = readelf_dynamic(&program);
    let _ = std::fs::remove_dir_all(&dir);
    let needed: Vec<&str> = dynamic
        .lines()
        .filter(|line| line.contains("(NEEDED)"))
        .collect();
    assert!(
        needed.iter().any(|line| line.contains(&format!("[{LIB}.so]"))),
        "NEEDED list lacks {LIB}.so:\n{dynamic}"
    );
    assert!(
        needed.iter().all(|line| !line.contains("[/")),
        "NEEDED list has a full path:\n{dynamic}"
    );
}
