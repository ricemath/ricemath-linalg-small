# Blood compiler and tool faults

Blood developers can use this file to reproduce faults in this port.
Each fault gives a small complete program and the observed result.

## Section parts

- Small complete reproducer and package.blood.
- Exact commands and blood --version output.
- OS version and processor architecture.
- Expected output and actual output with full messages.
- Workaround and useful notes, including sizes tried.

## Recorded faults

No compiler or tool fault has been confirmed.

## Benchmark comparison checks an iteration-dependent total

Blood 0.0.25 rejects a valid adaptive benchmark comparison when iteration counts differ.
This is a tool fault candidate. It does not show a numerical library mismatch.

Small complete program, `bench.blood`:

```blood
namespace bench_repro
pub fn bench_count(mut b: std.perf.Bencher) -> u64 {
    let count = 0u64
    while b.step() { count = count.wrapping_add(1u64) }
    count
}
```

Complete `package.blood`:

```blood
Package { name: "bench-repro", version: "0.1.0", caps: [] }
```

Exact commands, from the package folder:

```sh
ulimit -v 8388608
export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
nice -n 10 blood --version
nice -n 10 blood bench --samples 2 --warmup-ms 1 --min-ms 1 --save before
nice -n 10 blood bench --samples 2 --warmup-ms 1 --min-ms 2 --compare before
```

Version: `blood 0.0.25 (store vintage #e480e909)`.
OS version: Ubuntu 26.04.1 LTS; Linux 7.0.0-44-generic.
Processor architecture: x86_64.

Expected output: both runs complete. Different iteration counts do not imply
that the computation changed. Each iteration adds exactly one.

Actual output with full comparison message:

```text
name                     median ns/iter  p95 ns/iter  peak RSS
--------------------------------------------------------------
bench_repro.bench_count            3.08         3.09   2.1 MiB
bench: 1 benchmark (-O3)
saved baseline: .blood/bench/before.jsonl
name                     median ns/iter  p95 ns/iter  peak RSS
--------------------------------------------------------------
bench_repro.bench_count            3.14         3.18   2.1 MiB
bench: 1 benchmark (-O3)
CHECKSUM_MISMATCH bench_repro.bench_count baseline expected=1561941 got=1267029
```

The comparison exits 1. Cache-location notices are omitted because they contain
local paths and do not describe this fault.

Workaround: retain the benchmark inputs, loop and live checksum. Save measurements
with `--save after`. Validate numerical output with the exact replay. Compare
reported medians as noisy measurements, without claiming a successful tool verdict.
The workspace also reproduced this with unchanged sampling options. The minimal
case uses two measurement durations to expose the dependence on adaptive counts.
Useful trial notes and sizes tried: one counter, two samples, 1 and 2 ms minima.
Do not change the compiler or suppress the replay checks.
