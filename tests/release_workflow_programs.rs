//! Workflows of releases: each program is installed, each `$LIB_` name is defined.
use std::path::Path;

/// The workflow files, or None when the folder is absent (unpacked crate file).
fn workflows() -> Option<Vec<(String, String)>> {
    let dir = Path::new(env!("CARGO_MANIFEST_DIR")).join(".github/workflows");
    if !dir.is_dir() {
        println!("no .github/workflows folder here; check skipped");
        return None;
    }
    let mut out = Vec::new();
    for entry in std::fs::read_dir(&dir).unwrap() {
        let path = entry.unwrap().path();
        if path.extension().is_some_and(|e| e == "yml") {
            let name = path.file_name().unwrap().to_string_lossy().into_owned();
            out.push((name, std::fs::read_to_string(&path).unwrap()));
        }
    }
    out.sort();
    Some(out)
}

/// Jobs: (name, text), split at two-space-indented keys under `jobs:`.
fn jobs(text: &str) -> Vec<(String, String)> {
    let Some(start) = text.find("\njobs:\n") else {
        return Vec::new();
    };
    let mut out: Vec<(String, String)> = Vec::new();
    for line in text[start + 7..].lines() {
        let is_key =
            line.starts_with("  ") && !line.starts_with("   ") && line.trim_end().ends_with(':');
        if is_key {
            out.push((line.trim().trim_end_matches(':').to_string(), String::new()));
        } else if let Some(last) = out.last_mut() {
            last.1.push_str(line);
            last.1.push('\n');
        }
    }
    out
}

/// Names `LIB_[A-Z0-9_]+` used in the text.
fn lib_names(text: &str) -> Vec<String> {
    let mut out = Vec::new();
    let bytes = text.as_bytes();
    let mut i = 0;
    while let Some(p) = text[i..].find("LIB_") {
        let s = i + p;
        let before_ok = s == 0 || !(bytes[s - 1].is_ascii_alphanumeric() || bytes[s - 1] == b'_');
        let mut e = s + 4;
        while e < bytes.len()
            && (bytes[e].is_ascii_uppercase() || bytes[e].is_ascii_digit() || bytes[e] == b'_')
        {
            e += 1;
        }
        if before_ok && e > s + 4 {
            out.push(text[s..e].to_string());
        }
        i = e;
    }
    out
}

/// Given a workflow with an undefined `$LIB_` name, then fail and name it.
fn undefined_lib_names(text: &str) -> Vec<String> {
    let mut bad: Vec<String> = lib_names(text)
        .into_iter()
        .filter(|n| !text.contains(&format!("{n}:")) && !text.contains(&format!("{n}=")))
        .collect();
    bad.sort();
    bad.dedup();
    bad
}

#[test]
fn every_lib_name_is_defined() {
    let Some(files) = workflows() else { return };
    for (name, text) in files {
        let bad = undefined_lib_names(&text);
        assert!(bad.is_empty(), "{name}: undefined {bad:?}");
    }
}

#[test]
fn undefined_lib_name_is_found() {
    let text = "env:\n  LIB_A: 1\njobs:\n  x:\n    steps:\n      - run: echo $LIB_A $LIB_B\n";
    assert_eq!(undefined_lib_names(text), vec!["LIB_B".to_string()]);
}

#[test]
fn programs_are_installed_in_the_job() {
    let Some(files) = workflows() else { return };
    for (name, text) in files {
        for (job, body) in jobs(&text) {
            let at = |needle: &str| body.find(needle);
            if let Some(use_at) = at("cpanm --notest") {
                let inst = body
                    .find("apt-get install -y cpanminus")
                    .unwrap_or(usize::MAX);
                assert!(inst < use_at, "{name}:{job}: cpanm not installed first");
                let env_at = body.find("PERL5LIB=").unwrap_or(usize::MAX);
                assert!(
                    env_at < use_at,
                    "{name}:{job}: PERL5LIB not in GITHUB_ENV first"
                );
                assert!(body.contains("GITHUB_ENV"), "{name}:{job}: no GITHUB_ENV");
            }
            if let Some(use_at) = at("pytest") {
                let inst = body.find("pip install").unwrap_or(usize::MAX);
                assert!(inst < use_at, "{name}:{job}: pytest not installed first");
            }
            let uses_java = body.lines().any(|l| {
                let l = l.trim();
                !l.starts_with('#')
                    && (l.starts_with("javac ")
                        || l.starts_with("java ")
                        || l.contains(" mvn ")
                        || l.starts_with("mvn "))
            }) || body.contains("\n            java --")
                || body.contains("\n          javac ");
            if uses_java {
                let setup = body.find("actions/setup-java@").unwrap_or(usize::MAX);
                let first = ["javac ", "mvn ", "java --"]
                    .iter()
                    .filter_map(|n| body.find(n))
                    .min()
                    .unwrap();
                assert!(setup < first, "{name}:{job}: no setup-java before Java use");
            }
        }
    }
}

#[test]
fn maven_uses_only_the_setup_java_home() {
    let Some(files) = workflows() else { return };
    for (name, text) in files.iter().filter(|(n, _)| n == "maven.yml") {
        assert!(
            !text.contains("JAVA_HOME_"),
            "{name}: machine JAVA_HOME name"
        );
        assert!(!text.contains("JAVA_HOME*"), "{name}: JAVA_HOME search");
    }
}
