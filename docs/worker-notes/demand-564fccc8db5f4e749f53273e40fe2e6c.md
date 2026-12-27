I will audit the public function range and error contracts against the code.
I will add focused overflow tests before changing documentation.
I will preserve signatures, arithmetic, fixtures, and the task plan.
I will record evidence and unresolved gaps, then run the project gate.
The four helpers already reject shape overflow. Their public error docs omit it. The report lacks the requested per-function audit; I will add contract and error-evidence tables.
The new documentation regression failed on trace before the fix. After the fix, SVERIF passes 32 active tests and all 25 doctests pass. The new error audit checks Length and shape Overflow for all 24 functions.
- 2026-12-27T02:58:52Z launcher: no commit for 60 s; 339 s elapsed. Files changed so far: docs/methods/inverse.md, docs/worker-notes/demand-564fccc8db5f4e749f53273e40fe2e6c.md, src/inverse.rs, tests/sverif.rs.
The report now has all 24 range/unit/reference rows, independent value evidence, and a reachable-error matrix. Missing arithmetic and buffer-site tests are exact GAP entries. Existing citation gaps and the unrelated ignored F3 test remain open.
Clippy, bibliography, and the 14 spaces tests pass. The full gate has passed Rust lint and reached binding checks. The audit distinguishes tested shape overflow from unresolved arithmetic overflow and preserves source-citation gaps.
Java and Node checks passed. A comment-stripping comparison initially counted blank lines; excluding blank lines confirms unchanged executable inverse code. All three report audit tables contain 24 function rows.
