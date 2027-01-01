# Blood performance baseline

This report measures the unchanged Blood library on 2027-01-01.
No arithmetic or replay code changed for these measurements.

## Coverage and method

All 24 public matrix computations have benchmarks. There are no omissions.
The six public replay and error-display helpers also have benchmarks.
The total is 30, below the limit of 40. Each benchmark has the required
`mut b: std.perf.Bencher` argument and returns a `u64` byte checksum.

Inputs are fixed cases from `examples/blood_table/cases.rs`, the case module
of `examples/blood_table.rs`. Each source comment gives the exact input row.
No expected result is stored in the benchmark package.
The dimension passes through `black_box()` on each iteration.
Every output byte feeds the returned checksum with wrapping addition.

The native numerical APIs use private Word and Fraction buffer types.
Benchmarks call them through the existing public text adapters.
Times include buffer setup, arithmetic, decimal conversion and byte checksums.
They measure complete public calls. They do not isolate arithmetic kernel time.
The replay-helper benchmarks repeat one matrix case per adapter.
The error benchmark formats all six native errors.

Before any library change, coverage was:

- 1127 replay input cases across all 24 matrix computations.
- Six error-display rows, for 1133 compared lines.
- 64 native tests, all freshly executed and passed.
- Zero existing `// Not ported:` entries.

These counts remain unchanged. The gate rejects five corrupt reference tables.
`tools/test_blood_bench.mjs` checks all 30 names, input-to-call correspondence,
loop signatures, live checksums and the absence of gate timing commands.
The manifest validator rejects extra dependencies, capabilities and foreign linkage.

## Reproduce offline

Use an isolated work copy of the Blood workspace. Generate the reference table
with `cargo run --offline --locked --quiet --example blood_table`.
Pass its text output to the existing replay program. The table supplies expected
values only. It supplies no linkage to Rust or C.

Run every Blood command with these limits, including help and version commands:

```sh
ulimit -v 8388608
export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
nice -n 10 blood --version
nice -n 10 blood check bench
nice -n 10 blood bench bench --samples 10 --warmup-ms 50 --min-ms 50
nice -n 10 blood bench bench --samples 10 --warmup-ms 50 --min-ms 50 --save before
nice -n 10 blood profile -h
nice -n 10 blood profile check.main --lines --alloc --runs 2 --warmup 1 -- ../table.tsv
```

The measurements below used `target/blood/work` and `target/blood/table.tsv`.
The `before` output is a measurement artifact. Do not commit it.
Keep that work copy for dependent measurements on the same computer.
The gate creates a fresh copy, so do not rerun that step over a retained baseline.
Task and workflow state are not recorded in benchmark artifacts.
No REST API or service was accessed by this task.

For a later optimization, interleave unchanged and changed runs on the same
computer. Use `blood bench --compare before` and save the new measurements with
`blood bench --save after`, with the same package and sampling options.
The gate only compiles the benchmark package. It runs no benchmark or comparison.

## Environment

- Compiler: `blood 0.0.25 (store vintage #e480e909)`.
- Operating system: Ubuntu 26.04.1 LTS.
- Kernel: Linux 7.0.0-44-generic.
- Processor architecture: x86_64. Blood used its default CPU target.
- Benchmark optimization: `-O3`, with the compiler's default checked arithmetic.
- Runs: ten samples, 50 ms warmup and 50 ms minimum measurement time.

An initial five-sample exploratory run is excluded from this table.
The two runs below used identical options and unchanged source on one computer.
The environment was shared with verification work. Load and scheduling varied.
Treat these results as a noisy baseline, not as evidence of a speed change.
Peak RSS was 2.1 to 2.4 MiB. The range column shows both medians when
`(maximum / minimum - 1) * 100` exceeds 10 percent.

## Benchmark results

All times are nanoseconds per iteration. Names have the `bench_` prefix in code.

| Computation | Run 1 median | Run 2 median | Range when above 10% |
|---|---:|---:|---:|
| adjugate | 517.8 | 703.0 | 517.8–703 |
| characteristic_polynomial | 1006.1 | 1276.1 | 1006.1–1276.1 |
| column_space | 15254 | 16843 | 15254–16843 |
| determinant | 627.1 | 701.6 | 627.1–701.6 |
| identity | 1578.4 | 1936.3 | 1578.4–1936.3 |
| inverse | 39605 | 51156 | 39605–51156 |
| inverse_with_determinant | 52376 | 39564 | 39564–52376 |
| is_positive_definite_exact | 15059 | 19571 | 15059–19571 |
| is_symmetric | 1536.5 | 1459.3 | within 10% |
| least_squares_exact | 14601 | 16698 | 14601–16698 |
| matrix_power | 49175 | 60957 | 49175–60957 |
| multiply | 2655.6 | 2913.6 | within 10% |
| nullspace | 17036 | 21823 | 17036–21823 |
| nullspace_integer | 13051 | 18523 | 13051–18523 |
| projection_matrix | 52898 | 55454 | within 10% |
| rank | 452.2 | 457.9 | within 10% |
| rank_nullity | 3114.1 | 3130.1 | within 10% |
| replay_echelon | 8680.2 | 8949.3 | within 10% |
| replay_errors | 668.5 | 605.6 | 605.6–668.5 |
| replay_inverse | 52323 | 54195 | within 10% |
| replay_spaces | 18662 | 22856 | 18662–22856 |
| replay_spaces_rest | 33077 | 39656 | 33077–39656 |
| replay_value | 941.3 | 797.1 | 797.1–941.3 |
| residual_exact | 95824 | 58598 | 58598–95824 |
| row_space | 46407 | 16914 | 16914–46407 |
| rref | 23841 | 9458.0 | 9458–23841 |
| solve | 6879.7 | 5203.3 | 5203.3–6879.7 |
| solve_general | 44469 | 33494 | 33494–44469 |
| trace | 2107.0 | 1937.9 | within 10% |
| transpose | 2875.8 | 2604.6 | 2604.6–2875.8 |

The largest median costs are residual_exact, matrix_power, projection_matrix,
inverse_with_determinant and inverse. Their ranges overlap and are noisy.
Do not infer a stable ordering from these runs.

## Replay profiles

The exact profile command above ran twice, each with two measured executions
and one warmup. Both runs produced the same stdout checksum,
`0xc2af16342c503387`, and the same reported allocation totals.

| Measurement | Profile 1 | Profile 2 |
|---|---:|---:|
| Median wall time | 273.24 ms | 202.96 ms |
| Allocations (rounded by tool) | 22.2K | 22.2K |
| Allocated bytes | 3.6 MiB | 3.6 MiB |
| Buffer copies | 0 | 0 |
| Instrumentation RSS | 2.6 MiB | 2.6 MiB |

Wall time varied by 34.6 percent; the observed range is 202.96–273.24 ms.
The largest reported library allocation site is decimal conversion in
`linalg_small/replay.blood:20`: 9185 allocations and 1.3 MiB.
Replay parsing also allocates: integer parsing has 2749 allocations and 320.9 KiB.
These are complete replay costs, not allocations attributed solely to kernels.

Line sampling failed in both attempts. The command exited 1 with
`profiler_unavailable`. It reported that `perf record` exited 255 because kernel
mmap build-id support was unavailable with `kernel.perf_event_paranoid=4`.
Both the user-callchain and user CPU-clock attempts failed.
The optional sigprof library was not bundled with this compiler.
No line timing or hardware counter result is claimed. No system setting changed.
Allocation instrumentation and static analysis still produced the data above.
This is an environment limitation; no compiler fault was confirmed.
No new section was added to `COMPILER-BUGS.md`.

## Verification and limits

The Blood step passed: workspace and bench checks, 64 fresh tests, zero lint
findings, the example output check, 1133 replay comparisons and five rejected
corrupt tables. Isolated source and manifest mutations reject extern declarations,
ffi entries, foreign links and unexpected capabilities. The missing-compiler
check fails before any build and names blood.

The offline Cargo workspace tests passed after the static manifest assertion
was updated from three to four workspace members. No new Rust test starts a
program. The new Node tests each take less than one second.
The Rust mw-test wrapper failed because it supplied an unsupported collect-only
argument to Cargo. The requested Cargo command ran directly instead.

Focused checks passed for pages, public function lists, number forms, generated
C and PHP declarations, the generated MEX gateway, bibliography, fixture hashes,
source snapshots, notices, specs, guides, user text, joined parts and lint v1.
Python lint, shell syntax and Cargo formatting also passed.
The whole gate was not run, as required by this task.
Line sampling remains blocked by kernel permissions. Hardware counters are
unavailable in this environment. The benchmark gate uses no timing threshold.
The library, fixture inputs, Petri net and reference cases are unchanged.
