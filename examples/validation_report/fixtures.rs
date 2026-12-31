//! Fallible fixture parsing for the validation report.

/// A row of exact fixture arguments and results.
pub(super) struct Row<'a> {
    pub(super) args: Vec<&'a str>,
    pub(super) error: &'a str,
    pub(super) value: &'a str,
    pub(super) scale: &'a str,
}

/// Read rows of one function without assuming the field count.
pub(super) fn rows<'a>(function: &str, text: &'a str) -> Result<Vec<Row<'a>>, String> {
    let mut rows = Vec::new();
    for line in text.lines().skip(2) {
        let mut fields = line.split('\t');
        if fields.next() != Some(function) {
            continue;
        }
        let mut next = || {
            fields
                .next()
                .ok_or_else(|| format!("{function}: missing fixture field"))
        };
        rows.push(Row {
            args: next()?.split(';').collect(),
            error: next()?,
            value: next()?,
            scale: fields.next().unwrap_or(""),
        });
    }
    if rows.is_empty() {
        return Err(format!("{function}: no fixture rows"));
    }
    Ok(rows)
}

/// Parse comma-separated integers.
pub(super) fn list<T: core::str::FromStr>(text: &str) -> Result<Vec<T>, String> {
    text.split(',')
        .filter(|item| !item.is_empty())
        .map(super::num)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn missing_rows_and_fields_return_errors() -> Result<(), String> {
        const VALUES: &str = include_str!("../../tests/fixtures/values.tsv");
        assert!(rows("missing", VALUES).is_err());
        let line = VALUES.lines().nth(2).ok_or("missing fixture row")?;
        let function = line.split('\t').next().ok_or("missing function")?;
        // Keep only the function field from an existing generated row.
        let malformed = format!("\n\n{function}");
        assert!(rows(function, &malformed).is_err());
        Ok(())
    }

    #[test]
    fn list_parsing_returns_errors_and_keeps_empty_lists() -> Result<(), String> {
        assert!(list::<i64>("invalid").is_err());
        assert_eq!(list::<i64>("")?, Vec::<i64>::new());
        Ok(())
    }
}
