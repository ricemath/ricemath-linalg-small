I will audit the public function range and error contracts against the code.
I will add focused overflow tests before changing documentation.
I will preserve signatures, arithmetic, fixtures, and the task plan.
I will record evidence and unresolved gaps, then run the project gate.
The four helpers already reject shape overflow. Their public error docs omit it. The report lacks the requested per-function audit; I will add contract and error-evidence tables.
The new documentation regression failed on trace before the fix. After the fix, SVERIF passes 32 active tests and all 25 doctests pass. The new error audit checks Length and shape Overflow for all 24 functions.
- 2026-12-27T02:58:52Z launcher: no commit for 60 s; 339 s elapsed. Files changed so far: docs/methods/inverse.md, docs/worker-notes/demand-564fccc8db5f4e749f53273e40fe2e6c.md, src/inverse.rs, tests/sverif.rs.
The report now has all 24 range/unit/reference rows, independent value evidence, and a reachable-error matrix. Missing arithmetic and buffer-site tests are exact GAP entries. Existing citation gaps and the unrelated ignored F3 test remain open.
Clippy, bibliography, and the 14 spaces tests pass. The full gate has passed Rust lint and reached binding checks. The audit distinguishes tested shape overflow from unresolved arithmetic overflow and preserves source-citation gaps.
Java and Node checks passed. The base-content comparison was blocked by truncated git-show output. A zero-context diff check confirms that inverse changes only comments and blank lines. All three report audit tables contain 24 function rows.
The table count check now excludes the header row and confirms 24 rows in each table. C# binding checks passed; package checks are running.
- 2026-12-27T03:02:35Z launcher: no commit for 62 s; 562 s elapsed. Files changed so far: docs/methods/inverse.md, docs/sverif/report.md, docs/worker-notes/demand-564fccc8db5f4e749f53273e40fe2e6c.md, src/inverse.rs, tests/sverif.rs.
C# package, Python wheel, R, Fortran and COBOL checks passed. The full gate has reached cargo test. No implementation, fixture or gate configuration change was needed.
The gate passed workspace Rust tests, all 25 doctests, warning-free cargo doc, and the microcontroller no_std build. The active SVERIF suite passed 32 tests in under one second. Go and package checks remain in progress.
Go lint and race-detector tests passed. The gate is running cross-builds. F7 remains open for its exact test gaps; F8 is closed by strict overflow and documentation regression tests.
Go cross-builds passed. Ada formatting and lint passed; SPARK proofs are running. The requested audit and documentation changes are complete, pending the remaining gate steps.
All 23 Ada proof checks and six Ada tests passed. Excel passed 20 tests, lint, types and its build. The gate is running Perl tests, with later binding and unpacked-package checks still pending.
Perl passed 289 tests. MATLAB/Octave passed its checks and replayed 501 fixture rows with zero differences. The gate has reached the Windows XLL build and harness.
- 2026-12-27T03:08:51Z launcher: no commit for 62 s; 938 s elapsed. Files changed so far: docs/methods/inverse.md, docs/sverif/report.md, docs/worker-notes/demand-564fccc8db5f4e749f53273e40fe2e6c.md, src/inverse.rs, tests/sverif.rs.
XLL cross-build and lint passed. Wine emitted socket-path-length warnings while starting the harness. I will use the harness exit result to determine whether any test-environment adjustment is needed.
The full gate exited 0 and ended with GATE GREEN. Wine passed 187 harness checks with zero failures. The final report records the successful invocation and preserves historical F9 and exact F7 coverage gaps. Work is complete; no commit or publish action was taken.
