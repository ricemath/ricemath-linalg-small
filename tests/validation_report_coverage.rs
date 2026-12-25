//! Each documented function is in the validation report, or in `NOT_IN_REPORT` with a reason.

/// Functions with no reference rows, each with the reason. A name here is not in the report.
const NOT_IN_REPORT: &[(&str, &str)] = &[
    (
        "inverse_with_determinant",
        "checked by hand values only; no reference rows",
    ),
    (
        "matrix_power",
        "checked by hand values only; no reference rows",
    ),
    ("trace", "checked by hand values only; helper"),
    ("transpose", "checked by hand values only; helper"),
    ("multiply", "checked by hand values only; helper"),
    ("identity", "checked by hand values only; helper"),
    ("is_symmetric", "checked by hand values only; helper"),
    (
        "nullspace",
        "checked by a property (A times each vector is 0); no reference rows",
    ),
    (
        "column_space",
        "checked by hand values and rank; no reference rows",
    ),
    (
        "row_space",
        "checked by hand values and rank; no reference rows",
    ),
    (
        "solve_general",
        "checked by hand values only; no reference rows",
    ),
    (
        "projection_matrix",
        "checked by the property P times P equals P; no reference rows",
    ),
];

/// The function names of the `###` headings of the functions page.
#[cfg(test)]
fn documented() -> Vec<&'static str> {
    include_str!("../docs/pages/functions.md")
        .lines()
        .filter_map(|l| l.strip_prefix("### "))
        .map(str::trim)
        .collect()
}

/// The names in the report.
#[cfg(test)]
fn reported() -> Vec<&'static str> {
    include_str!("../docs/validation-report.json")
        .lines()
        .filter_map(|l| l.split_once("\"name\":\"")?.1.split_once('"'))
        .map(|(n, _)| n)
        .collect()
}

#[test]
fn each_documented_function_is_reported_or_excused() {
    let rep = reported();
    let docs = documented();
    assert!(
        docs.len() >= 24,
        "functions page has {} sections",
        docs.len()
    );
    for f in docs {
        let excused = NOT_IN_REPORT.iter().any(|(n, _)| *n == f);
        assert!(
            rep.contains(&f) || excused,
            "{f} is not in the report or in NOT_IN_REPORT"
        );
    }
}

#[test]
fn a_name_in_both_places_is_an_error() {
    let rep = reported();
    for (n, why) in NOT_IN_REPORT {
        assert!(
            !rep.contains(n),
            "{n} is in the report and in NOT_IN_REPORT"
        );
        assert!(!why.is_empty(), "{n} has no reason");
    }
}
