//! Fixture replay and boundary failures.
#[cfg(test)]
#[path = "../../tests/common/mod.rs"]
mod common;
use core::ptr;
use ricemath_linalg_small_capi::*;

#[cfg(test)]
fn matrix(a: &[i64], rows: usize, columns: usize) -> Matrix {
    Matrix {
        data: a.as_ptr(),
        len: a.len(),
        rows,
        columns,
    }
}
#[cfg(test)]
fn scratch(bytes: &mut [u8]) -> Buffer {
    Buffer {
        data: bytes.as_mut_ptr(),
        len: bytes.len(),
    }
}
#[cfg(test)]
fn output(values: &mut [Integer]) -> Integers {
    Integers {
        data: values.as_mut_ptr(),
        len: values.len(),
    }
}
#[cfg(test)]
fn rational(text: &str) -> Rational {
    let (n, d) = text.split_once('/').unwrap_or((text, "1"));
    Rational {
        numerator: Integer::from(n.parse::<i128>().unwrap()),
        denominator: Integer::from(d.parse::<i128>().unwrap()),
    }
}

#[test]
fn determinant_replays_fixtures() {
    for row in common::rows("determinant") {
        let n: usize = row.args[0].parse().unwrap();
        let columns: usize = n;
        let a: Vec<i64> = common::list(row.args[1]);
        let a = matrix(&a, n, columns);
        let mut bytes = vec![0_u8; 128 * (a.len + n + 2)];
        let work = scratch(&mut bytes);
        let mut scalar = Integer::from(97);
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status =
            unsafe { rm_linalgsmall_determinant(a, work, &raw mut scalar, ptr::null_mut()) };
        if row.error == "overflow" {
            assert_eq!(status, 3);
            assert_eq!(scalar, Integer::from(97));
        } else {
            assert_eq!(status, 0);
            assert_eq!(scalar, Integer::from(row.value.parse::<i128>().unwrap()));
        }
    }
}

#[test]
fn solve_replays_fixtures() {
    for row in common::rows("solve") {
        let n: usize = row.args[0].parse().unwrap();
        let columns: usize = n;
        let a: Vec<i64> = common::list(row.args[1]);
        let a = matrix(&a, n, columns);
        let mut bytes = vec![0_u8; 128 * (a.len + n + 2)];
        let work = scratch(&mut bytes);
        let mut scalar = Integer::from(97);
        let mut out = vec![Integer::from(97); n];
        let b: Vec<i64> = common::list(row.args[2]);
        let b = Input {
            data: b.as_ptr(),
            len: b.len(),
        };
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status = unsafe {
            rm_linalgsmall_solve(
                a,
                b,
                work,
                output(&mut out),
                &raw mut scalar,
                ptr::null_mut(),
            )
        };
        if row.error == "singular" {
            assert_eq!(status, 1);
            assert_eq!(scalar, Integer::from(97));
            assert!(out.iter().all(|x| *x == Integer::from(97)));
            continue;
        }
        assert_eq!(status, 0);
        let mut expected: Vec<i128> = common::list(row.value);
        assert_eq!(scalar, Integer::from(expected.pop().unwrap()));
        assert_eq!(
            out,
            expected.into_iter().map(Integer::from).collect::<Vec<_>>()
        );
    }
}

#[test]
fn adjugate_replays_fixtures() {
    for row in common::rows("adjugate") {
        let n: usize = row.args[0].parse().unwrap();
        let columns: usize = n;
        let a: Vec<i64> = common::list(row.args[1]);
        let a = matrix(&a, n, columns);
        let mut bytes = vec![0_u8; 128 * (a.len + n + 2)];
        let work = scratch(&mut bytes);
        let mut out = vec![Integer::from(97); a.len];
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status = unsafe { rm_linalgsmall_adjugate(a, work, output(&mut out), ptr::null_mut()) };
        assert_eq!(status, 0);
        let expected: Vec<i128> = common::list(row.value);
        assert_eq!(
            out,
            expected.into_iter().map(Integer::from).collect::<Vec<_>>()
        );
    }
}

#[test]
fn rank_replays_fixtures() {
    for row in common::rows("rank") {
        let n: usize = row.args[0].parse().unwrap();
        let columns: usize = row.args[1].parse().unwrap();
        let a: Vec<i64> = common::list(row.args[2]);
        let a = matrix(&a, n, columns);
        let mut bytes = vec![0_u8; 128 * (a.len + n + 2)];
        let work = scratch(&mut bytes);
        let mut scalar = usize::MAX;
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status = unsafe { rm_linalgsmall_rank(a, work, &raw mut scalar, ptr::null_mut()) };
        assert_eq!(status, 0);
        assert_eq!(scalar, row.value.parse::<usize>().unwrap());
    }
}

#[test]
fn rref_replays_fixtures() {
    for row in common::rows("rref") {
        let n: usize = row.args[0].parse().unwrap();
        let columns: usize = row.args[1].parse().unwrap();
        let a: Vec<i64> = common::list(row.args[2]);
        let a = matrix(&a, n, columns);
        let mut bytes = vec![0_u8; 128 * (a.len + n + 2)];
        let work = scratch(&mut bytes);
        let mut scalar = usize::MAX;
        let mut out = vec![Rational::default(); a.len];
        let dest = Rationals {
            data: out.as_mut_ptr(),
            len: out.len(),
        };
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status =
            unsafe { rm_linalgsmall_rref(a, work, dest, &raw mut scalar, ptr::null_mut()) };
        assert_eq!(status, 0);
        let expected: Vec<_> = row
            .value
            .split(',')
            .filter(|s| !s.is_empty())
            .map(rational)
            .collect();
        assert_eq!(out, expected);
        let mut rust_out = vec![
            ricemath_linalg_small::Ratio {
                numerator: 0,
                denominator: 1
            };
            a.len
        ];
        // SAFETY: a still points to the live input vector.
        let input = unsafe { core::slice::from_raw_parts(a.data, a.len) };
        assert_eq!(
            ricemath_linalg_small::rref(input, n, columns, &mut rust_out),
            Ok(scalar)
        );
        for (c, r) in out.iter().zip(rust_out) {
            assert_eq!(c.numerator, Integer::from(r.numerator));
            assert_eq!(c.denominator, Integer::from(r.denominator));
        }
    }
}

#[test]
fn characteristic_polynomial_replays_fixtures() {
    for row in common::rows("characteristic_polynomial") {
        let n: usize = row.args[0].parse().unwrap();
        let columns: usize = n;
        let a: Vec<i64> = common::list(row.args[1]);
        let a = matrix(&a, n, columns);
        let mut bytes = vec![0_u8; 128 * (a.len + n + 2)];
        let work = scratch(&mut bytes);
        let mut out = vec![Integer::from(97); n + 1];
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status = unsafe {
            rm_linalgsmall_characteristic_polynomial(a, work, output(&mut out), ptr::null_mut())
        };
        assert_eq!(status, 0);
        let expected: Vec<i128> = common::list(row.value);
        assert_eq!(
            out,
            expected.into_iter().map(Integer::from).collect::<Vec<_>>()
        );
    }
}

#[test]
fn four_threads_replay_fixtures() {
    std::thread::scope(|scope| {
        for _ in 0..4 {
            scope.spawn(|| {
                determinant_replays_fixtures();
                solve_replays_fixtures();
                adjugate_replays_fixtures();
                rank_replays_fixtures();
                rref_replays_fixtures();
                characteristic_polynomial_replays_fixtures();
            });
        }
    });
}

#[test]
fn null_length_shape_and_overflow_preserve_outputs() {
    let mut bytes = [0; 1024];
    let mut result = Integer::from(93);
    let mut detail = Detail {
        kind: 99,
        argument: [0; 32],
        reason: [0; 96],
    };
    let bad = Matrix {
        data: ptr::null(),
        len: 1,
        rows: 1,
        columns: 1,
    };
    // SAFETY: The intentionally null input is rejected before access; other buffers are disjoint.
    let status = unsafe {
        rm_linalgsmall_determinant(bad, scratch(&mut bytes), &raw mut result, &raw mut detail)
    };
    assert_eq!(status, 4);
    assert_eq!(detail.kind, 4);
    assert_eq!(&detail.argument[..2], b"a\0");
    assert_eq!(&detail.reason[..13], b"null pointer\0");
    assert_eq!(result, Integer::from(93));
    for (a, expected) in [
        (matrix(&[1], 2, 2), 2),
        (matrix(&[1], 1, 2), 1),
        (matrix(&[], usize::MAX, usize::MAX), 3),
    ] {
        // SAFETY: The live input and output are disjoint. Invalid shapes are rejected.
        let status = unsafe {
            rm_linalgsmall_determinant(a, scratch(&mut bytes), &raw mut result, &raw mut detail)
        };
        assert_eq!(status, expected);
        assert_eq!(status, detail.kind);
        assert_eq!(result, Integer::from(93));
    }
}

#[test]
fn late_overflow_preserves_each_output() {
    let huge = i64::MAX;
    let data = [huge, 0, 0, 0, huge, 0, 0, 0, huge];
    let a = matrix(&data, 3, 3);
    let mut bytes = [0; 2048];
    let mut out = [Integer::from(19); 9];
    let mut scalar = Integer::from(23);
    let mut detail = Detail {
        kind: 0,
        argument: [0; 32],
        reason: [0; 96],
    };
    // SAFETY: All regions are live, sufficiently sized and disjoint.
    let status = unsafe {
        rm_linalgsmall_characteristic_polynomial(
            a,
            scratch(&mut bytes),
            output(&mut out),
            &raw mut detail,
        )
    };
    assert_eq!(status, 3);
    assert_eq!(detail.kind, 3);
    assert!(out.iter().all(|x| *x == Integer::from(19)));
    // SAFETY: All regions are live and disjoint.
    let status = unsafe {
        rm_linalgsmall_determinant(a, scratch(&mut bytes), &raw mut scalar, &raw mut detail)
    };
    assert_eq!(status, 3);
    assert_eq!(scalar, Integer::from(23));
    assert_eq!(&detail.argument[..12], b"determinant\0");
}

#[test]
fn each_export_rejects_null_input_and_preserves_results() {
    let a = Matrix {
        data: ptr::null(),
        len: 1,
        rows: 1,
        columns: 1,
    };
    let b = Input {
        data: ptr::null(),
        len: 0,
    };
    let mut bytes = [0; 256];
    let mut scalar = Integer::from(71);
    let mut pivots = 73;
    let mut out = [Integer::from(79); 2];
    let mut fractions = [rational("83"); 1];
    let dest = Rationals {
        data: fractions.as_mut_ptr(),
        len: fractions.len(),
    };
    let mut detail = Detail {
        kind: 0,
        argument: [0; 32],
        reason: [0; 96],
    };
    let codes = [
        // SAFETY: Null input is rejected; other regions are live and disjoint.
        unsafe {
            rm_linalgsmall_determinant(a, scratch(&mut bytes), &raw mut scalar, &raw mut detail)
        },
        // SAFETY: Null input is rejected; other regions are live and disjoint.
        unsafe {
            rm_linalgsmall_solve(
                a,
                b,
                scratch(&mut bytes),
                output(&mut out),
                &raw mut scalar,
                &raw mut detail,
            )
        },
        // SAFETY: Null input is rejected; other regions are live and disjoint.
        unsafe {
            rm_linalgsmall_adjugate(a, scratch(&mut bytes), output(&mut out), &raw mut detail)
        },
        // SAFETY: Null input is rejected; other regions are live and disjoint.
        unsafe { rm_linalgsmall_rank(a, scratch(&mut bytes), &raw mut pivots, &raw mut detail) },
        // SAFETY: Null input is rejected; other regions are live and disjoint.
        unsafe {
            rm_linalgsmall_rref(
                a,
                scratch(&mut bytes),
                dest,
                &raw mut pivots,
                &raw mut detail,
            )
        },
        // SAFETY: Null input is rejected; other regions are live and disjoint.
        unsafe {
            rm_linalgsmall_characteristic_polynomial(
                a,
                scratch(&mut bytes),
                output(&mut out),
                &raw mut detail,
            )
        },
    ];
    assert_eq!(codes, [4; 6]);
    assert_eq!(detail.kind, 4);
    assert_eq!(&detail.argument[..2], b"a\0");
    assert_eq!(scalar, Integer::from(71));
    assert_eq!(pivots, 73);
    assert_eq!(out, [Integer::from(79); 2]);
    assert_eq!(fractions, [rational("83"); 1]);
}

#[test]
fn rejected_lengths_report_the_argument() {
    let data = [5];
    let a = matrix(&data, 1, 1);
    let mut bytes = [0; 256];
    let mut out = [Integer::from(29); 2];
    let mut scalar = Integer::from(31);
    let b = Input {
        data: ptr::null(),
        len: 0,
    };
    let mut detail = Detail {
        kind: 0,
        argument: [0; 32],
        reason: [0; 96],
    };
    // SAFETY: Buffers are disjoint and live. A short b is rejected before it is accessed.
    let status = unsafe {
        rm_linalgsmall_solve(
            a,
            b,
            scratch(&mut bytes),
            output(&mut out),
            &raw mut scalar,
            &raw mut detail,
        )
    };
    assert_eq!(status, 2);
    assert_eq!(&detail.argument[..2], b"b\0");
    let short = Integers {
        data: out.as_mut_ptr(),
        len: 0,
    };
    // SAFETY: All declared regions are live and disjoint; out is too short.
    let status = unsafe { rm_linalgsmall_adjugate(a, scratch(&mut bytes), short, &raw mut detail) };
    assert_eq!(status, 2);
    assert_eq!(&detail.argument[..4], b"out\0");
    // SAFETY: All regions are live and disjoint; scratch is too short.
    let status = unsafe {
        rm_linalgsmall_characteristic_polynomial(
            a,
            scratch(&mut bytes[..1]),
            output(&mut out),
            &raw mut detail,
        )
    };
    assert_eq!(status, 2);
    assert_eq!(&detail.argument[..5], b"work\0");
    assert_eq!(out, [Integer::from(29); 2]);
    assert_eq!(scalar, Integer::from(31));
}

#[test]
fn empty_inputs_and_unaligned_scratch_are_supported() {
    let a = Matrix {
        data: ptr::null(),
        len: 0,
        rows: 0,
        columns: 0,
    };
    let mut result = Integer::default();
    let mut pivots = usize::MAX;
    let work = Buffer {
        data: ptr::null_mut(),
        len: 0,
    };
    // SAFETY: Empty buffers are allowed to be null; scalar outputs are live and disjoint.
    assert_eq!(
        // SAFETY: Empty buffers are null; the scalar output is live and disjoint.
        unsafe { rm_linalgsmall_determinant(a, work, &raw mut result, ptr::null_mut()) },
        0
    );
    assert_eq!(result, Integer::from(1));
    // SAFETY: Empty buffers are allowed to be null; scalar outputs are live and disjoint.
    assert_eq!(
        // SAFETY: Empty buffers are null; the scalar output is live and disjoint.
        unsafe { rm_linalgsmall_rank(a, work, &raw mut pivots, ptr::null_mut()) },
        0
    );
    assert_eq!(pivots, 0);
    let values = [11];
    let a = matrix(&values, 1, 1);
    let mut bytes = [0; 48];
    for offset in 0..16 {
        // SAFETY: Every offset leaves at least 31 scratch bytes, with live disjoint output.
        assert_eq!(
            // SAFETY: Each offset leaves enough scratch with a live, disjoint result.
            unsafe {
                rm_linalgsmall_determinant(
                    a,
                    scratch(&mut bytes[offset..]),
                    &raw mut result,
                    ptr::null_mut(),
                )
            },
            0
        );
        assert_eq!(result, Integer::from(11));
    }
}

#[test]
fn integer_words_cover_extremes() {
    assert_eq!(
        Integer::from(i128::MIN),
        Integer {
            low: 0,
            high: i64::MIN
        }
    );
    assert_eq!(
        Integer::from(i128::MAX),
        Integer {
            low: u64::MAX,
            high: i64::MAX
        }
    );
    assert_eq!(
        Integer::from(-1),
        Integer {
            low: u64::MAX,
            high: -1
        }
    );
}
