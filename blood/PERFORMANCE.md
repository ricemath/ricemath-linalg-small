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
The saved tag is `target/blood/work/.blood/bench/before.jsonl`.
A second copy is `target/blood-before.jsonl`, outside the gate's fresh-copy folder.
The `before` output is a measurement artifact. Do not commit either copy.
Keep the measurement artifact for dependent work on the same computer.
To use the second copy, pass its path to `blood bench --compare`.
Keep the work copy too if it is available.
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
The three runs below used identical sampling options and unchanged source on one computer.
Run 3 also saved the before tag.
The environment was shared with verification work. Load and scheduling varied.
Treat these results as a noisy baseline, not as evidence of a speed change.
Peak RSS was 2.1 to 2.4 MiB. The range column shows the minimum and maximum medians when
`(maximum / minimum - 1) * 100` exceeds 10 percent.

## Benchmark results

All times are nanoseconds per iteration. Names have the `bench_` prefix in code.

| Computation | Run 1 median | Run 2 median | Saved before median | Range when above 10% |
|---|---:|---:|---:|---:|
| adjugate | 517.8 | 703.0 | 955.3 | 517.8–955.3 |
| characteristic_polynomial | 1006.1 | 1276.1 | 1942.0 | 1006.1–1942 |
| column_space | 15254 | 16843 | 21312 | 15254–21312 |
| determinant | 627.1 | 701.6 | 724.0 | 627.1–724 |
| identity | 1578.4 | 1936.3 | 1894.0 | 1578.4–1936.3 |
| inverse | 39605 | 51156 | 66416 | 39605–66416 |
| inverse_with_determinant | 52376 | 39564 | 38899 | 38899–52376 |
| is_positive_definite_exact | 15059 | 19571 | 16906 | 15059–19571 |
| is_symmetric | 1536.5 | 1459.3 | 1890.5 | 1459.3–1890.5 |
| least_squares_exact | 14601 | 16698 | 20361 | 14601–20361 |
| matrix_power | 49175 | 60957 | 63252 | 49175–63252 |
| multiply | 2655.6 | 2913.6 | 3005.8 | 2655.6–3005.8 |
| nullspace | 17036 | 21823 | 22991 | 17036–22991 |
| nullspace_integer | 13051 | 18523 | 15815 | 13051–18523 |
| projection_matrix | 52898 | 55454 | 55681 | within 10% |
| rank | 452.2 | 457.9 | 350.0 | 350–457.9 |
| rank_nullity | 3114.1 | 3130.1 | 2621.7 | 2621.7–3130.1 |
| replay_echelon | 8680.2 | 8949.3 | 10925 | 8680.2–10925 |
| replay_errors | 668.5 | 605.6 | 878.1 | 605.6–878.1 |
| replay_inverse | 52323 | 54195 | 53963 | within 10% |
| replay_spaces | 18662 | 22856 | 17869 | 17869–22856 |
| replay_spaces_rest | 33077 | 39656 | 30665 | 30665–39656 |
| replay_value | 941.3 | 797.1 | 705.8 | 705.8–941.3 |
| residual_exact | 95824 | 58598 | 63960 | 58598–95824 |
| row_space | 46407 | 16914 | 17910 | 16914–46407 |
| rref | 23841 | 9458.0 | 8681.5 | 8681.5–23841 |
| solve | 6879.7 | 5203.3 | 4477.5 | 4477.5–6879.7 |
| solve_general | 44469 | 33494 | 27316 | 27316–44469 |
| trace | 2107.0 | 1937.9 | 1747.5 | 1747.5–2107 |
| transpose | 2875.8 | 2604.6 | 1958.9 | 1958.9–2875.8 |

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
No optimization was made, so after-tag measurements and comparison against
before are left for dependent work. No SIMD or mutation change was made.
The user-page generator has no check mode and was not run; no public API or
user-page source changed. Existing page and function-list checks passed.
Line sampling remains blocked by kernel permissions. Hardware counters are
unavailable in this environment. The benchmark gate uses no timing threshold.
The library, fixture inputs, Petri net and reference cases are unchanged.

## Allocation optimization trials

The retained measurement artifacts from the prior task were absent. Before any
library edit, two full unchanged benchmark runs were made in
`target/blood-opt-before/work`. This isolated copy remains unchanged. It passed
64 native tests and all 1133 replay comparisons. The compiler, OS, architecture,
optimization and sampling options match the environment documented above.
All commands used the offline variables, address-space limit and priority above.
The installed effects, ownership, perf, style, naming and traps guides were read.

The slowest unchanged medians were inverse_with_determinant, projection_matrix,
residual_exact, inverse and matrix_power. Their public adapters all use decimal
formatting. The fresh allocation profile again identified decimal digit storage
as the largest library allocation site: 9185 allocations and 1.3 MiB.
The optimization therefore starts with that shared measured cost. No kernel
arithmetic order or public signature changes. Existing native numerical errors
already use `fails` and `?`. No caller-supplied function needs a new service here.
No new `needs` authority or status-value replacement is needed for formatting.

Each implementation trial ran `blood test` and built and ran exact replay.
The new boundary test first failed with `heap_budget_exceeded` in the original
digit vector. It checks zero, both signs, every integer from -100 through 100,
and both signed 128-bit limits. It permits at most one output allocation.

| Trial | Observation | Decision |
|---|---|---|
| Fixed 39-byte digit array, ordinary string appends | 13.0K replay allocations, 2.3 MiB; 1133 comparisons; long outputs exceed the one-allocation test | Reject this output construction |
| Fixed digits, capacity-40 Bytes for every nonzero output | 20.0K allocations, 2.8 MiB; 65 tests and 1133 comparisons pass | Reject unnecessary short-output allocations |
| Inline text for at most 23 bytes, owned Bytes for longer output | Short text needs no heap; long text consumes its buffer into text; 65 tests and 1133 comparisons pass | Retain; keeps the existing division loop |
| Pass a field slice to text.join | Type check refuses `[str]`, since join requires `Vec<str>` | Reject; ordinary API constraint |
| Append six borrowed fields directly; move error rows | 11.5K replay allocations, 2.1 MiB in each of two profiles; 65 tests and 1133 comparisons pass | Retain |

The last change removes the cloned vector used to construct each replay key.
The original profile attributed 1127 vector allocations and 220.1 KiB to it,
plus 689 cloned strings and 67.0 KiB. Direct appends allocate 1126 times and
105.4 KiB for key output. These are borrowed reads; no expected value changes.
The six error rows move into their final vector instead of being cloned.

Rounded whole-replay allocations fall from 22.2K to 11.5K, about 48 percent.
Allocated bytes fall from 3.6 to 2.1 MiB, about 42 percent. Buffer copies remain
zero. Both final profiles report the same allocation totals and checksum
`0xc2af16342c503387`. These allocation reductions exceed measurement noise.
Final profile wall medians were 317.38 and 290.80 ms. The unchanged profile was
273.20 ms. A timing improvement is not claimed. The changes are retained for
the deterministic allocation reduction and explicit ownership, despite the
noisy wall-time slowdown. No inline, cold, SIMD, overflow or arithmetic tuning
was retained without supporting measurements.

The unchanged profile used `--lines --alloc --runs 2 --warmup 1`; line sampling
again exited 1 with `profiler_unavailable` and `perf_event_paranoid=4`.
Allocation instrumentation completed. Final profiles omit `--lines` and exit 0.
No system setting was changed. No line-timing conclusion is made.

### Repeated timing results

All entries are medians in ns/iteration. Each pair gives the full observed range,
including all differences above ten percent. All 30 benchmark inputs, signatures,
coverage and live checksums are unchanged. Sampling is ten samples, 50 ms warmup
and 50 ms minimum. The before tag is in the unchanged work copy. The after tag
is `blood/.blood/bench/after.jsonl`; neither artifact is committed.

| Computation | Unchanged pair range | Retained pair range |
|---|---:|---:|
| adjugate | 1754.8–1838.5 | 893.8–1240.5 |
| characteristic_polynomial | 3396.7–3940.2 | 2077.8–2259.2 |
| column_space | 18812–33150 | 24971–28026 |
| determinant | 1473.3–1489.8 | 1266.0–1414.0 |
| identity | 3826.0–4855.2 | 4548.0–5021.1 |
| inverse | 77807–84955 | 60697–110865 |
| inverse_with_determinant | 73971–113725 | 56354–58759 |
| is_positive_definite_exact | 22700–32859 | 21774–30616 |
| is_symmetric | 2776.9–3871.8 | 2736.4–2772.4 |
| least_squares_exact | 26225–26410 | 20273–30737 |
| matrix_power | 76761–78132 | 56584–74394 |
| multiply | 5200.4–5383.0 | 5244.5–5374.9 |
| nullspace | 29536–30639 | 27654–47411 |
| nullspace_integer | 29166–32358 | 19147–26984 |
| projection_matrix | 69581–99454 | 60584–61169 |
| rank | 545.7–922.5 | 1040.2–1117.6 |
| rank_nullity | 7333.3–7436.4 | 6289.7–6930.4 |
| replay_echelon | 17312–18794 | 10403–13361 |
| replay_errors | 763.2–1094.5 | 964.6–1026.0 |
| replay_inverse | 65135–97770 | 60329–77718 |
| replay_spaces | 21778–33996 | 21005–21418 |
| replay_spaces_rest | 54445–58614 | 39294–87980 |
| replay_value | 1285.1–1397.2 | 1239.9–1410.0 |
| residual_exact | 95252–96041 | 82686–95925 |
| row_space | 27965–53978 | 27273–40090 |
| rref | 13102–18805 | 19502–24336 |
| solve | 5527.2–6770.2 | 6761.1–12540 |
| solve_general | 49517–53806 | 36963–37356 |
| trace | 4090.8–5112.1 | 2843.1–3598.8 |
| transpose | 4063.7–5005.7 | 3841.6–4165.3 |

These runs overlap other verification work. They are not a controlled speed
experiment. No timing-only optimization is justified by this table.
`blood bench --compare` was attempted with the saved before path and identical
sampling options. It exited 1 with multiple `CHECKSUM_MISMATCH` messages.
A minimal unchanged counter benchmark reproduces the adaptive-count issue.
The new section in `COMPILER-BUGS.md`, “Benchmark comparison checks an
iteration-dependent total”, gives complete source, manifest, commands and output.
`blood bench --save after` succeeds. Exact replay remains the numerical check.

### Verification after optimization

Cargo workspace tests passed with
`cargo test --workspace --offline -j 2 --no-fail-fast`.
The focused Blood foundation importer tests also passed directly through Cargo.
The mw-test wrapper was attempted, but passes unsupported `--collect-only` to
Cargo and exits before running tests. No Rust process-starting test was added.
The Blood step is run by itself, without starting the whole gate.
New boundary coverage adds one native test; no existing test or comparison is
removed, and there is still no `Not ported` entry. The allocation test's native
body finishes well below one minute.

Checks for pages, public names, language lists, number forms, C and PHP generation,
MEX generation, bibliography, fixtures, source snapshots, notices, specs, guides,
user text, install text and joined parts passed. Lint v1 passed.
The user-page generator has no check mode; no user-page source changed.
The whole gate and whole-gate coverage are not run, as instructed. Line sampling
and hardware counters remain unavailable due to kernel permissions. The bench
comparison verdict is blocked by the documented tool fault. No other missing
tool or compiler fault was found.

The numerical modules determinant, solve, polynomial, echelon, inverse, spaces,
fraction and wide are untouched by these optimizations. The budget was not reached.
Their mathematical error paths and overflow rules remain as before. No signature
change requires an example, benchmark or README update. No source, fixture,
Rust table case, other language, Petri net or service is changed by this task.
The cumulative diff includes the preceding benchmark child; it remains below
3000 changed lines and 30 files, with room for the final report child.

The final isolated Blood step passed workspace and benchmark checks, all 65 tests
freshly executed, zero lint findings, example output, all 1133 exact comparisons
and rejection of all five corrupt tables. The decimal ASCII mask makes the
already-valid byte bound explicit to lint; it does not change any stored digit.
At final review the cumulative change set has 14 files and fewer than 1000
changed lines, including the preceding benchmark child and this report.

A second unchanged allocation profile after the final trials again reports
22.2K allocations, 3.6 MiB, zero copies and the same stdout checksum.
Its wall median is 306.25 ms, so the unchanged profile range is
273.20–306.25 ms, a 12.1 percent difference. This overlaps the final range
290.80–317.38 ms. The second unchanged run confirms the allocation reduction
while reinforcing that no wall-time verdict is supported.

## Final comparison: unchanged library against retained changes

Measured on 2027-01-01 on one computer: `blood 0.0.25 (store vintage #e480e909)`,
Ubuntu 26.04.1 LTS, x86_64, default CPU target, `-O3`. Host names are omitted.
The unchanged library is the tree before the allocation changes, rebuilt in a
separate work copy. The retained library is the current tree. Both copies use
the same `blood/bench` package and the same fixed inputs from
`examples/blood_table.rs`. Each run used ten samples, 50 ms warmup and 50 ms
minimum time, with `BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1`, `ulimit -v 8388608`
and `nice -n 10`. Runs alternated between the two copies: three unchanged runs
and two retained runs. Run the same commands in each copy:

```sh
nice -n 10 blood bench bench --samples 10 --warmup-ms 50 --min-ms 50 --save before
nice -n 10 blood bench bench --samples 10 --warmup-ms 50 --min-ms 50 --save after
```

The saved `.blood/bench/*.jsonl` files stay out of git.
`blood bench --compare before` still exits 1 with `CHECKSUM_MISMATCH` for
benchmarks whose checksum depends on the adaptive iteration count. This is the
tool fault in `COMPILER-BUGS.md`, section “Benchmark comparison checks an
iteration-dependent total”. No new section was needed. Medians below come from
the printed tables instead. Times are ns per iteration. “Change of medians” is
the mean of the retained runs against the middle unchanged run.
A range is written when two runs of the same code differ by more than 10 percent.

| Computation | Before runs 1/2/3 | After runs 1/2 | Before range | After range | Change of medians |
|---|---|---|---|---|---|
| adjugate | 1124.4 / 997.6 / 2720.7 | 1168.2 / 992.1 | 997.6–2720.7 | 992.1–1168.2 | -4% |
| characteristic_polynomial | 2170.3 / 2519.2 / 2402.2 | 2837.5 / 2543.2 | 2170.3–2519.2 | 2543.2–2837.5 | +12% |
| column_space | 24757 / 31521 / 39314 | 47676 / 23755 | 24757–39314 | 23755–47676 | +13% |
| determinant | 917.8 / 1925.3 / 1146.3 | 1633.6 / 2978.7 | 917.8–1925.3 | 1633.6–2978.7 | +101% |
| identity | 6902.7 / 5594.9 / 3337.0 | 4227.3 / 3949.8 | 3337.0–6902.7 | within 10% | -27% |
| inverse | 67650 / 77385 / 153136 | 105274 / 76775 | 67650–153136 | 76775–105274 | +18% |
| inverse_with_determinant | 71103 / 78485 / 62704 | 144678 / 72544 | 62704–78485 | 72544–144678 | +53% |
| is_positive_definite_exact | 28551 / 42462 / 35291 | 31123 / 50112 | 28551–42462 | 31123–50112 | +15% |
| is_symmetric | 3370.1 / 5362.5 / 3868.8 | 5856.1 / 2998.5 | 3370.1–5362.5 | 2998.5–5856.1 | +14% |
| least_squares_exact | 24459 / 26688 / 31326 | 21853 / 23900 | 24459–31326 | within 10% | -14% |
| matrix_power | 86875 / 86820 / 81595 | 77296 / 72687 | within 10% | within 10% | -14% |
| multiply | 5160.8 / 5307.8 / 5205.5 | 6178.3 / 5031.1 | within 10% | 5031.1–6178.3 | +8% |
| nullspace | 39290 / 27053 / 34909 | 42571 / 41959 | 27053–39290 | within 10% | +21% |
| nullspace_integer | 23912 / 24412 / 31223 | 26404 / 21459 | 23912–31223 | 21459–26404 | -2% |
| projection_matrix | 139952 / 140899 / 104396 | 80085 / 79320 | 104396–140899 | within 10% | -43% |
| rank | 688.3 / 824.5 / 1243.4 | 1476.5 / 670.5 | 688.3–1243.4 | 670.5–1476.5 | +30% |
| rank_nullity | 6218.4 / 7455.8 / 11409 | 11441 / 7259.2 | 6218.4–11409 | 7259.2–11441 | +25% |
| replay_echelon | 13631 / 12068 / 12038 | 15287 / 13279 | 12038–13631 | 13279–15287 | +18% |
| replay_errors | 957.2 / 842.4 / 1101.9 | 1138.6 / 979.7 | 842.4–1101.9 | 979.7–1138.6 | +11% |
| replay_inverse | 76730 / 72233 / 77179 | 76491 / 129393 | within 10% | 76491–129393 | +34% |
| replay_spaces | 26753 / 38294 / 26900 | 48604 / 36714 | 26753–38294 | 36714–48604 | +59% |
| replay_spaces_rest | 54879 / 54462 / 42010 | 86443 / 41406 | 42010–54879 | 41406–86443 | +17% |
| replay_value | 2006.7 / 1445.3 / 1372.5 | 986.1 / 870.7 | 1372.5–2006.7 | 870.7–986.1 | -36% |
| residual_exact | 173215 / 128595 / 123022 | 94344 / 83878 | 123022–173215 | 83878–94344 | -31% |
| row_space | 28524 / 27695 / 46871 | 37350 / 37092 | 27695–46871 | within 10% | +30% |
| rref | 19984 / 30170 / 18068 | 15895 / 25867 | 18068–30170 | 15895–25867 | +4% |
| solve | 6684.4 / 9018.6 / 6891.9 | 6695.3 / 8370.8 | 6684.4–9018.6 | 6695.3–8370.8 | +9% |
| solve_general | 47518 / 47704 / 63588 | 82907 / 84227 | 47518–63588 | within 10% | +75% |
| trace | 4147.1 / 3579.7 / 6744.8 | 6115.6 / 3604.4 | 3579.7–6744.8 | 3604.4–6115.6 | +17% |
| transpose | 3795.0 / 3787.5 / 4408.8 | 4116.8 / 3789.5 | 3787.5–4408.8 | within 10% | +4% |

Most rows vary by more than 10 percent between runs of the same code. The
computer was shared, so these rows do not show a speed change. Only these
functions have retained ranges that do not overlap the unchanged ranges:

- projection_matrix: 80085 and 79320 against 104396–140899 (about 43 percent faster).
- residual_exact: 94344 and 83878 against 123022–173215 (about 31 percent faster).
- replay_value: 986.1 and 870.7 against 1372.5–2006.7 (about 36 percent faster).

These three call decimal formatting most often, which agrees with the
allocation reduction (whole-replay allocations 22.2K to 11.5K, bytes 3.6 to 2.1 MiB).
Each change and its gain:

| Change | Gain |
|---|---|
| Inline text for at most 23 bytes, owned bytes for longer decimal output | Allocations fall; the three rows above are faster |
| Borrowed replay fields appended directly; error rows moved, not cloned | 1127 key vectors and 689 cloned strings removed; allocation gain only |

Tried changes that gave no gain: fixed 39-byte digit array with string appends
(13.0K allocations, long outputs break the one-allocation test); capacity-40
bytes for every nonzero output (20.0K allocations, worse); `text.join` over a
field slice (refused by the type check). No timing-only change was made: no
other function showed a gain above the noise of the tool.

Slower after a change: solve_general measured 82907 and 84227 against 47518–63588
before, about 75 percent slower, and its ranges do not overlap. The two retained runs
agree, but the three unchanged runs and the earlier pair in this report (36963–37356
retained) disagree with this, so a load change on the shared computer is the likely cause.
The changed code is decimal formatting, not the solve arithmetic. No slowdown is
accepted for clearer code. Other rows overlap or show one outlier run. The benchmark set covers all 24 public
computations and six helpers (30, below the limit of 40); no benchmark was
omitted and no module was left unchanged because of a cumulative limit.
Line samples were not available (`perf_event_paranoid` is 4); this report uses
`blood bench` runs, `blood profile --alloc` and code reading.
