# Changelog

## Unreleased

<!-- parts -->
- CI: the GitHub check runs in the shared tool image (`.github/workflows/ci.yml` runs `tools/gate.sh` in the gate image).

- Docs: README and crate documentation show how to disable default features for `no_std`. A path-dependent crate with `default-features = false` built for `thumbv7em-none-eabihf`.

- Docs: pages for Kotlin, PHP, Swift and Visual Basic say that each package is in preparation, and the Languages line links to them. `tools/gate.sh` runs the `gate.sh` of each of the four folders when it exists.

- C library: the shared library now names itself by its install name, so a program finds it in its installed folder and not in the build folder. The C archives are checked for this name and run from a new folder.

- Licences: NOTICE ends with the licence texts of the crates that compiled packages contain. `tools/third_party_notices.py --write` writes them and the gate runs `--check`. NOTICE names libm as MIT only. The Python wheel carries LICENSE-MIT, LICENSE-APACHE and NOTICE in its licence folder, and the npm package and the C archive carry the same three files. `tools/check_notice_copies.py` proves they equal the root files.

- Platform tests: the native, musl and emulated jobs run all tests of the C package (`cargo test --release --locked -p "$C_LIBRARY_PACKAGE"`), so `capi/tests/coverage.rs` runs on each platform. The emulated job runs them under `cross` from the workspace. `tests/c_test_jobs.rs` fails when a file of `capi/tests/` runs in no job and has no `# c-test-exception:` reason in `platform-tests.yml`. This run has no network: the workflow was not started here.

- Docs: CHANGELOG lists the 18 exact matrix functions: `inverse`, `inverse_with_determinant`, `matrix_power`, `trace`, `transpose`, `multiply`, `identity`, `is_symmetric`, `is_positive_definite_exact`, `nullspace`, `nullspace_integer`, `column_space`, `row_space`, `rank_nullity`, `solve_general`, `least_squares_exact`, `residual_exact`, `projection_matrix`. With `determinant`, `solve`, `adjugate`, `characteristic_polynomial`, `rank` and `rref` there are 24 functions. The specs write `Fraction`, and each function doc says exact integer; no float. `Error::Write` is not returned by any function of 0.1.

- Platform tests: the emulator version step reads `tonistiigi/binfmt --version` on both standard output and standard error, and prints the whole text before it fails when no version is found. The emulated jobs copy `vendor/generated/num-core` into the unpacked folder and pass `cross test` the relative patch path. `tests/platform_emulator_workflow.rs` proves the version read with a `docker` stand-in.

- Platform tests: the Alpine job finds the one `.crate` file with star expansion on (`set -f` only wraps the `EXTRA_ARGS` split), and prints the reason before each `exit 1`. The emulated job registers QEMU emulators with `tonistiigi/binfmt` before the tests and checks for binfmt version 8 or later on s390x and powerpc64le. `tests/platform_emulator_workflow.rs` (excluded from the package) proves both.

- Package tests: the gate and the platform run test the unpacked crate package, with no python3, node or git. The tests of the repository itself (`c_release_workflow`, `maven_workflow`, `nuget_workflow`, `platform_workflows`, `release_files`, `validation_report_coverage`, `bibliography`) are left out of the package and still run in `tools/gate.sh`.

- Fortran, MATLAB, the Excel XLL and COBOL: add the 18 exact matrix functions (`inverse` to `projection_matrix`) over the C library, with fixture replay and error tests. The gate now fails when one of them is absent in these four folders.

- Rust API change, for release 0.2.0 (the package version is unchanged): the exact fraction type is now the shared `num_core::Fraction` of `ricemath-core`, exported as `Fraction`. Its fields are private: use `Fraction::new` (gives `Option`), `Fraction::from_int`, `numer()` and `denom()`, and `Fraction::ZERO` for output buffers. `Ratio` stays as a deprecated type alias. Results and errors do not change. The library now depends on the checked copy in `vendor/generated/num-core/` (`tools/check_core_snapshot.py` checks it in the gate).

- Java, R and Perl have the 18 exact matrix functions (`inverse` to `projection_matrix`), with fixture replay tests and pages; the gate runs `check_language_functions.py --open=fortran,matlab,excel-xll`, so an absent function in any other folder fails it.

- `tools/check_language_functions.py` compares each language folder with the C header; the gate runs it (report mode: 18 functions are absent in six folders, see `docs/language-coverage.md`).

- Added a bibliography register (`docs/bibliography/`, `docs/methods/`, `tools/bibliography.py`): each public function shows its sources and its method; 5 of 24 functions are in the gap list. The gate runs `--check`. Doc comments only changed in `src/`.

- When the Ada gnatcheck step fails, the gate prints the file, line, column and rule text of each finding from `gnatcheck.out`, and it no longer prints findings of an earlier run.
- Go, Ada, JavaScript and the Excel add-in have the `inverse` and `spaces` functions; the Go lint findings are fixed.
- Added `inverse` and `spaces` modules: exact inverse, null space, column and row space, general solution, exact least squares, matrix power and definiteness, and `Error::RankDeficient`.
- The C header lists the 18 exports of the `inverse` and `spaces` functions (`rm_python_*`); the C boundary test replays `spaces.tsv`.
- Each public function has a file in `spec/`; `examples/validation_report.rs` makes `docs/validation-report.json` and the gate compares it with a fresh run.
- The Python wheel and release test workflows now call `platform-wheels.yml` and `platform-tests.yml` of this repository.

## 0.1.0 - 2026-12-24

- Added the NuGet package `RiceMath.LinalgSmall` with the C library for six platforms, and the workflow `nuget.yml`.
- Seed: `determinant::determinant`, the error type, the fixtures and the gate.
- Added `solve::solve`, `solve::adjugate` and `Error::Singular`.
- Added `echelon::rank`, `echelon::rref` and reduced rational entries in `Ratio`.
- Added `polynomial::characteristic_polynomial` (Faddeev-LeVerrier, exact).

- Add the C99 library with six exports, a generated header and caller-owned buffers.
- Test the exports with fixtures, four threads and the complete C example.

- Add the wasm package with all six functions, exact bigint results and TypeScript types.
- Check its build, types, errors and generated fixtures in the gate.

- Add `pyrmathlinalgsmall` with six typed ctypes functions and exact Python values.
- Bundle the C library and both licences in an offline platform wheel.
- Replay fixtures, test error fields and run four Python callers in the gate.

- Add the COBOL binding `cobol/` for GnuCOBOL: copybooks, a flat call layer over the C library and a user page.
- Replay the fixtures, test status codes and run the COBOL example in the gate.

- Add the Fortran `iso_c_binding` module with all six C functions and an fpm package.
- Replay the fixtures and test status codes, empty shapes and the Fortran example in the gate.
- Add the `c-release.yml` workflow: prebuilt C archives for Linux, macOS and Windows (x86_64 and aarch64).
- C# binding in `csharp/` (RiceMath.LinalgSmall) with replay tests and a user page.

- Review gate: with SKYBUILD_REVIEW_BASE set, tools/gate.sh runs only the steps of the languages that the change touches (tools/gate_scope.py); the merge gate runs every step.
