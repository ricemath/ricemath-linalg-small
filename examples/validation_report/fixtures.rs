//! Fallible fixture parsing for the validation report.

/// A row of exact fixture arguments and results.
pub(super) struct Row {
    pub(super) args: Vec<&'static str>,
    pub(super) error: &'static str,
    pub(super) value: &'static str,
    pub(super) scale: &'static str,
}

/// Read rows of one function without assuming the field count.
pub(super) fn rows(function: &str, text: &'static str) -> Result<Vec<Row>, String> {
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
