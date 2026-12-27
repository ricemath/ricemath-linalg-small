//! Every test file of capi/tests/ runs in each platform job of platform-tests.yml, or has a
//! "# c-test-exception: <stem>: <reason>" line in that workflow.
use std::path::Path;

const JOBS: [&str; 3] = ["native", "musl", "emulated"];

fn repository() -> &'static Path {
    Path::new(env!("CARGO_MANIFEST_DIR"))
}

fn workflow() -> String {
    std::fs::read_to_string(repository().join(".github/workflows/platform-tests.yml")).unwrap()
}

/// The test file stems of capi/tests/.
fn stems() -> Vec<String> {
    let mut out: Vec<String> = std::fs::read_dir(repository().join("capi/tests"))
        .unwrap()
        .map(|entry| entry.unwrap().path())
        .filter(|path| path.extension().is_some_and(|ext| ext == "rs"))
        .map(|path| path.file_stem().unwrap().to_string_lossy().into_owned())
        .collect();
    out.sort();
    out
}

/// The jobs of the workflow: (name, text of the job).
fn jobs(text: &str) -> Vec<(String, String)> {
    let start = text.find("\njobs:\n").expect("jobs section");
    let mut out: Vec<(String, String)> = Vec::new();
    for line in text[start..].lines() {
        if let Some(name) = line
            .strip_prefix("  ")
            .and_then(|rest| rest.strip_suffix(':'))
        {
            if !name.is_empty() && !name.starts_with(' ') {
                out.push((name.to_string(), String::new()));
                continue;
            }
        }
        if let Some(job) = out.last_mut() {
            job.1.push_str(line);
            job.1.push('\n');
        }
    }
    out
}

/// The (stem, reason) pairs of the "# c-test-exception:" lines.
fn exceptions(text: &str) -> Vec<(String, String)> {
    text.lines()
        .filter_map(|line| line.trim().strip_prefix("# c-test-exception: "))
        .filter_map(|rest| {
            let (stem, reason) = rest.split_once(':')?;
            Some((stem.trim().to_string(), reason.trim().to_string()))
        })
        .collect()
}

/// Ok when every stem runs in every job, or has a reason in the workflow for each job that lacks the run.
fn check(text: &str, stems: &[String]) -> Result<(), String> {
    let jobs = jobs(text);
    let exceptions = exceptions(text);
    for required in JOBS {
        if !jobs.iter().any(|(name, _)| name == required) {
            return Err(format!("job {required} is missing"));
        }
    }
    for (name, job) in jobs
        .iter()
        .filter(|(name, _)| JOBS.contains(&name.as_str()))
    {
        let runs_all = job.lines().any(|line| {
            (line.contains("cargo test") || line.contains("cross test"))
                && line.contains("-p \"$C_LIBRARY_PACKAGE\"")
        });
        if runs_all {
            continue;
        }
        for stem in stems {
            let named = job.lines().any(|line| {
                (line.contains("cargo test") || line.contains("cross test"))
                    && line.contains(&format!("--test {stem}"))
            });
            if named {
                continue;
            }
            let excepted = exceptions
                .iter()
                .any(|(s, reason)| s == stem && !reason.is_empty());
            if !excepted {
                return Err(format!(
                    "{stem} runs in no test of job {name} and has no reason"
                ));
            }
        }
    }
    Ok(())
}

#[test]
fn every_c_test_file_runs_in_every_platform_job() {
    check(&workflow(), &stems()).unwrap();
}

#[test]
fn a_test_file_in_neither_place_fails_the_check() {
    // The old workflow named two files: coverage.rs ran in no job.
    let text = workflow()
        .replace(
            "cargo test --release --locked -j 2 -p \"$C_LIBRARY_PACKAGE\"",
            "cargo test --release --locked -j 2 --test boundary --test spaces",
        )
        .replace(
            "cross test --release --target \"$TARGET\" -p \"$C_LIBRARY_PACKAGE\"",
            "cross test --release --target \"$TARGET\" --test boundary --test spaces",
        );
    let error = check(&text, &stems()).unwrap_err();
    assert!(error.contains("coverage"), "{error}");
}

#[test]
fn a_reasoned_exception_passes_for_its_job() {
    let text = workflow()
        .replace(
            "cargo test --release --locked -j 2 -p \"$C_LIBRARY_PACKAGE\"",
            "cargo test --release --locked -j 2 --test boundary --test spaces",
        )
        .replace(
            "cross test --release --target \"$TARGET\" -p \"$C_LIBRARY_PACKAGE\"",
            "cross test --release --target \"$TARGET\" --test boundary --test spaces",
        )
        + "# c-test-exception: coverage: needs the source tree, absent from the package\n";
    assert!(check(&text, &["coverage".to_string()]).is_ok());
}
