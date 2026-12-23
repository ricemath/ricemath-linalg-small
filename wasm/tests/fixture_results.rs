//! The fixture results program: the count, the line format, the exceptions and repeatability.

#[cfg(test)]
#[path = "../examples/fixture_results.rs"]
mod program;

/// The number of fixture rows.
#[cfg(test)]
fn fixture_rows() -> usize {
    let text = include_str!("../../tests/fixtures/values.tsv");
    text.lines().skip(2).filter(|l| !l.is_empty()).count()
}

#[test]
fn every_row_has_one_line_and_end_counts_them() {
    let report = program::report();
    assert!(report.failures.is_empty(), "{:?}", report.failures);
    let lines: Vec<&str> = report.text.lines().collect();
    let (end, rows) = lines.split_last().unwrap();
    assert!(rows.iter().all(|l| l.starts_with("R\t")));
    assert_eq!(rows.len() + program::EXCEPTIONS.len(), fixture_rows());
    assert_eq!(*end, format!("END {}", rows.len()));
}

#[test]
fn the_list_of_exceptions_is_exact() {
    assert!(program::EXCEPTIONS.is_empty());
}

#[test]
fn each_line_has_eight_fields() {
    let report = program::report();
    for l in report.text.lines().filter(|l| l.starts_with("R\t")) {
        let f: Vec<&str> = l.split('\t').collect();
        assert_eq!(f.len(), 8, "{l}");
        assert_eq!(f[1], "text");
        assert!(f[2].parse::<usize>().is_ok());
        assert!(f[3].contains(':'));
        assert!(!f[4].is_empty() && !f[5].is_empty() && !f[7].is_empty());
        assert!(f[6].parse::<i32>().is_ok());
    }
    let first = "R\ttext\t2\tdeterminant:3\ti1,n1,i0\ti0\t0\t-\n";
    assert!(report.text.starts_with(first), "{}", report.text);
}

#[test]
fn two_runs_give_equal_text() {
    assert_eq!(program::report().text, program::report().text);
    let status = format!("{:?}", program::main());
    assert_eq!(status, format!("{:?}", std::process::ExitCode::SUCCESS));
}
