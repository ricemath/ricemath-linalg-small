Inspect the six assigned modules and their number-form lists.
Generate forms without changing existing signatures or fixtures.
Run focused Rust tests and lint checks; leave the whole gate to merge tests.
Generated six lists: all 24 functions use exact integer inputs; no float wrappers apply.
Focused fixture, fraction and plain-API tests passed. Added a regression for generated ratio coverage exclusions.
Coverage regression first failed on alpha_ratio, then passed after adding the ratio suffix. Orphan suffix names remain checked.
Rustfmt, workspace Clippy with warnings denied, lint-standard checks and both Ruff commands passed. The full gate is reserved for merge tests.
Finished: all six lists are complete; no wrappers apply to these integer-domain APIs. Existing source and fixtures are unchanged. Focused tests and required lint commands pass; the full gate remains for merge tests.
