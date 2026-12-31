//! The names of the plain public functions: each one is in the pins, in the edge test and in the validation report.
//! A name that is not there needs a row in `docs/validation-gaps.tsv`.

use std::collections::BTreeSet;
use std::fs;
use std::path::Path;

/// The start of each function name of the C header.
const PREFIX: &str = "rm_linalgsmall_";
/// Endings of a second form of a function. The plain function has the test.
const FORMS: [&str; 6] = ["_u", "_propagate", "_f32", "_ratio", "_batch", "_exact"];

#[cfg(test)]
fn read(name: &str) -> String {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join(name);
    fs::read_to_string(path).unwrap_or_default()
}

#[cfg(test)]
fn words(text: &str) -> impl Iterator<Item = &str> {
    text.split(|c: char| !c.is_alphanumeric() && c != '_')
}

/// The plain functions of the C header and of the register of the sources; empty in the crate package.
#[cfg(test)]
fn plain_functions() -> BTreeSet<String> {
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("capi/include");
    let header: String = fs::read_dir(folder)
        .into_iter()
        .flatten()
        .filter_map(|file| fs::read_to_string(file.ok()?.path()).ok())
        .collect();
    let register = read("docs/bibliography/functions.toml");
    let exports = header
        .split(PREFIX)
        .skip(1)
        .filter_map(|rest| rest.split_once('(').map(|(name, _)| name));
    let entries = register
        .lines()
        .filter_map(|line| line.strip_prefix("[\"")?.strip_suffix("\"]"));
    let all: BTreeSet<&str> = exports
        .chain(entries)
        .map(|name| name.rsplit("::").next().unwrap_or(name))
        .filter(|name| words(name).count() == 1)
        .collect();
    without_forms(&all)
}

/// Keep a suffix name when no plain function owns that form.
#[cfg(test)]
fn without_forms(all: &BTreeSet<&str>) -> BTreeSet<String> {
    let second = |name: &str| {
        FORMS.iter().any(|form| {
            name.strip_suffix(form)
                .is_some_and(|base| all.contains(base))
        })
    };
    all.iter()
        .filter(|name| !second(name))
        .map(ToString::to_string)
        .collect()
}

#[cfg(test)]
fn missing(text: &str) -> Vec<String> {
    let there: BTreeSet<&str> = words(text).collect();
    plain_functions()
        .into_iter()
        .filter(|name| !there.contains(name.as_str()))
        .collect()
}

#[test]
fn generated_forms_use_the_plain_functions_coverage() {
    // Given form names, when coverage is checked, then only forms with a base are excluded.
    let all = BTreeSet::from([
        "alpha",
        "alpha_f32",
        "alpha_ratio",
        "lone_ratio",
        "lone_f32",
    ]);
    assert_eq!(
        without_forms(&all),
        BTreeSet::from_iter(["alpha", "lone_ratio", "lone_f32"].map(str::to_string))
    );
}

#[test]
fn each_function_has_a_pin_an_edge_test_and_a_place_in_the_report() {
    let report = read("docs/validation-report.json") + &read("docs/validation-gaps.tsv");
    for (what, text) in [
        ("tests/plain_api.rs", read("tests/plain_api.rs")),
        ("tests/edge_inputs.rs", read("tests/edge_inputs.rs")),
        ("the validation report", report),
    ] {
        let lost = missing(&text);
        assert!(lost.is_empty(), "{what} lacks {lost:?}");
    }
}

#[test]
fn a_function_that_is_absent_is_named() {
    let all = plain_functions();
    let Some(first) = all.first() else {
        return;
    };
    let rest: Vec<String> = all.iter().skip(1).cloned().collect();
    assert_eq!(missing(&rest.join(" ")), core::slice::from_ref(first));
}
