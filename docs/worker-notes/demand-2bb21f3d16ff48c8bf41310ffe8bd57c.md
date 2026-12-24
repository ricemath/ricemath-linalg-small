Plan: port src/determinant.rs and src/echelon.rs to Ada packages Determinant and Echelon (integer only, Int128).
Internal overflow is caught as Constraint_Error and returned as an Overflow error value.
Tests: ada/tests/det_ech_tests (fixture replay + ports of the Rust tests), added to tests_main.
Both float instances give the same result: these modules use no float.
Done: the four src files and the shared result types. Next: tests, build, gate.
Done: build, gnatformat, gnatprove and AUnit pass; full gate.sh not run here (gnatcheck missing, run denied).
