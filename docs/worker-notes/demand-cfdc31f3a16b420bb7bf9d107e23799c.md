I will read the plan and inspect the public API for table-row batch candidates.
I will use the task's whole-array exception if the API has no scalar candidates.
I will update the benchmark page and run focused checks permitted in this run.
The public modules and number-form index confirm no scalar f64 candidates. I used the task's exact-matrix exception and wrote the benchmark page with each function's decision. Next I will run the focused number-form and API checks.
The focused runner failed before test execution: it passed pytest's --collect-only option to cargo. I corrected the definiteness description against its source and will retry the runner with explicit cargo arguments. The whole gate remains reserved for merge checks.
Using mw-test --full fixed the Rust runner selection issue. All four focused number-form and plain-API tests passed. The first page-check command had a syntax error; the corrected check passed for all 24 functions. Work is complete; the full gate must run in merge checks.
