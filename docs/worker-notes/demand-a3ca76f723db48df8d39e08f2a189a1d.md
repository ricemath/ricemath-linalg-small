Inspect the existing native Blood modules and inverse Rust operations.
Add inverse functions, native boundary tests, and Rust text replay cases.
Preserve echelon coverage and run focused native and workspace checks.
Existing echelon replay is intact; inverse can reuse checked Word and fraction helpers.
Added native inverse tests first and ported the nine exact APIs using existing arithmetic.
Expanded native tests for every validation branch and extreme integers; adapting disjoint scratch views with copied inputs.
Added replay coverage checks for every inverse and echelon API, fixture inputs, and matching input multisets.
Focused Cargo tests run directly because mw-test supplies unsupported Rust arguments. Native Blood and static integration checks are running.
All 94 focused Rust tests passed. Static checks pass except lint inventory after adding replay coverage; repairing Python lint and Blood test ownership.
Blood passes 49 native tests and 758 replay lines; five corrupt tables rejected. Restored user pages after a generator ignored --check, using unfiltered system Git for exact bytes.
Native inverse and echelon replay passes; added zero-inner-product and scratch-size edge cases and overflow tests. All static generator and page checks passed; lint repair now passes.
Added determinant-after-inverse overflow coverage, all three multiply shape overflows, and untouched transpose tails. Full gate and whole-suite tests remain reserved for merge checks.
Finished all nine APIs: 51 native tests pass, 768 reference lines match, five corrupt tables fail, and 94 focused Rust tests pass. Combined scope: 1590 added lines and 6 new files.
Unrun: full gate, workspace-wide Cargo tests and coverage, reserved for merge checks by this run. The mw-test wrapper failed on unsupported --collect-only; direct focused Cargo tests passed. All requested code is written.
