//! Replay inverse and space fixtures through all 18 C exports.
use core::ptr;
use ricemath_linalg_small::Fraction;
use ricemath_linalg_small_capi::{spaces_api::*, *};

#[cfg(test)]
fn rows(function: &str) -> Vec<Vec<&'static str>> {
    let rows: Vec<_> = include_str!("../../tests/fixtures/spaces.tsv")
        .lines()
        .skip(2)
        .map(|line| line.split('\t').collect::<Vec<_>>())
        .filter(|c| c[0] == function)
        .collect();
    assert!(!rows.is_empty(), "{function}");
    rows
}
#[cfg(test)]
fn ints(text: &str) -> Vec<i64> {
    text.split(',')
        .filter(|s| !s.is_empty())
        .map(|s| s.parse().unwrap())
        .collect()
}
#[cfg(test)]
fn fractions(text: &str) -> Vec<Fraction> {
    text.split([',', '|'])
        .filter(|s| !s.is_empty())
        .map(|s| {
            let (n, d) = s.split_once('/').unwrap_or((s, "1"));
            Fraction::new(n.parse().unwrap(), d.parse().unwrap()).unwrap()
        })
        .collect()
}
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
fn empty_input() -> Input {
    Input {
        data: ptr::null(),
        len: 0,
    }
}
#[cfg(test)]
fn no_rationals() -> Rationals {
    Rationals {
        data: ptr::null_mut(),
        len: 0,
    }
}
#[cfg(test)]
fn zero() -> Rational {
    Rational {
        numerator: Integer::from(0),
        denominator: Integer::from(1),
    }
}
#[cfg(test)]
type Export =
    unsafe extern "C" fn(Matrix, Input, Rationals, i64, Rationals, *mut usize, *mut Detail) -> i32;

#[cfg(test)]
fn call(
    export: Export,
    a: Matrix,
    b: &[i64],
    x: &[Fraction],
    param: i64,
    error: &str,
) -> (Vec<Fraction>, usize) {
    let mut xs: Vec<_> = x
        .iter()
        .map(|v| Rational {
            numerator: v.numer().into(),
            denominator: v.denom().into(),
        })
        .collect();
    let capacity = (a.rows + a.columns + 1)
        .pow(2)
        .max((usize::try_from(param).unwrap_or(0) + 1).pow(2));
    let mut out = vec![zero(); capacity];
    let mut counts = [usize::MAX; 2];
    let mut detail = Detail {
        kind: -1,
        argument: [0; 32],
        reason: [0; 96],
    };
    // SAFETY: All input and output buffers are live, sized and disjoint for this call.
    let status = unsafe {
        export(
            a,
            Input {
                data: b.as_ptr(),
                len: b.len(),
            },
            Rationals {
                data: xs.as_mut_ptr(),
                len: xs.len(),
            },
            param,
            Rationals {
                data: out.as_mut_ptr(),
                len: out.len(),
            },
            counts.as_mut_ptr(),
            &raw mut detail,
        )
    };
    assert_eq!(status, i32::from(!error.is_empty()), "{error}");
    assert_eq!(detail.kind, status);
    if !error.is_empty() {
        let reason = match error {
            "Singular" => "the matrix is singular",
            "RankDeficient" => "the matrix has no full column rank",
            _ => panic!("unknown fixture error: {error}"),
        };
        assert_eq!(detail.argument.split(|&b| b == 0).next().unwrap(), b"a");
        assert_eq!(
            detail.reason.split(|&b| b == 0).next().unwrap(),
            reason.as_bytes()
        );
        assert_eq!(counts, [usize::MAX; 2]);
        assert!(out.iter().all(|v| *v == zero()));
        return (Vec::new(), 0);
    }
    assert!(counts[1] <= capacity);
    let values = out[..counts[1]]
        .iter()
        .map(|v| {
            let num = (i128::from(v.numerator.high) << 64) | i128::from(v.numerator.low);
            let den = (i128::from(v.denominator.high) << 64) | i128::from(v.denominator.low);
            let value = Fraction::new(num, den).unwrap();
            assert_eq!((value.numer(), value.denom()), (num, den));
            value
        })
        .collect();
    (values, counts[0])
}

// The determinant is the signed product of pivots in rational elimination.
#[cfg(test)]
fn determinant(a: &[i64], n: usize) -> Fraction {
    let mut a: Vec<_> = a
        .iter()
        .map(|&v| Fraction::from_int(i128::from(v)))
        .collect();
    let mut det = Fraction::ONE;
    for j in 0..n {
        let pivot = (j..n).find(|&i| a[i * n + j] != Fraction::ZERO).unwrap();
        if pivot != j {
            for k in 0..n {
                a.swap(j * n + k, pivot * n + k);
            }
            det = det.checked_neg().unwrap();
        }
        let p = a[j * n + j];
        det = det.checked_mul(p).unwrap();
        for i in j + 1..n {
            let factor = a[i * n + j].checked_div(p).unwrap();
            for k in j..n {
                a[i * n + k] = a[i * n + k]
                    .checked_sub(factor.checked_mul(a[j * n + k]).unwrap())
                    .unwrap();
            }
        }
    }
    det
}

#[test]
fn inverse_and_matrix_exports_replay_fixtures() {
    for c in rows("inverse") {
        let args: Vec<_> = c[1].split(';').collect();
        let n: usize = args[0].parse().unwrap();
        let a = ints(args[1]);
        let shape = matrix(&a, n, n);
        let want = fractions(c[3]);
        let exports: [Export; 2] = [rm_python_inverse, rm_python_matrix_power];
        for export in exports {
            let (got, count) = call(export, shape, &[], &[], -1, c[2]);
            if c[2].is_empty() {
                assert_eq!(got, want, "{}", c[1]);
                assert_eq!(count, 0);
            }
        }
        let (got, count) = call(rm_python_inverse_with_determinant, shape, &[], &[], 0, c[2]);
        if c[2].is_empty() {
            let mut expected = want;
            expected.push(determinant(&a, n));
            assert_eq!(got, expected, "{}", c[1]);
            assert_eq!(count, 0);
        }
        let identity: Vec<_> = (0..n * n)
            .map(|i| Fraction::from_int(i128::from(i / n == i % n)))
            .collect();
        assert_eq!(
            call(
                rm_python_identity,
                matrix(&[], 0, 0),
                &[],
                &[],
                i64::try_from(n).unwrap(),
                ""
            ),
            (identity.clone(), 0)
        );
        assert_eq!(
            call(rm_python_matrix_power, shape, &[], &[], 0, ""),
            (identity, 0)
        );
        let trace = (0..n).map(|i| i128::from(a[i * n + i])).sum();
        assert_eq!(
            call(rm_python_trace, shape, &[], &[], 0, ""),
            (vec![Fraction::from_int(trace)], 0)
        );
        let transposed: Vec<_> = (0..n * n)
            .map(|i| Fraction::from_int(i128::from(a[(i % n) * n + i / n])))
            .collect();
        assert_eq!(
            call(rm_python_transpose, shape, &[], &[], 0, ""),
            (transposed, 0)
        );
        let symmetric = (0..n * n).all(|i| a[i] == a[(i % n) * n + i / n]);
        assert_eq!(
            call(rm_python_is_symmetric, shape, &[], &[], 0, ""),
            (vec![], usize::from(symmetric))
        );
    }
}

#[test]
fn spaces_exports_replay_fixtures() {
    let ranks = rows("rank_nullity");
    let integer_rows = rows("nullspace_integer");
    assert_eq!(ranks.len(), integer_rows.len());
    for (rank_row, basis_row) in ranks.iter().zip(&integer_rows) {
        assert_eq!(rank_row[1], basis_row[1]);
        let args: Vec<_> = rank_row[1].split(';').collect();
        let (r, n) = (args[0].parse().unwrap(), args[1].parse().unwrap());
        let a = ints(args[2]);
        let shape = matrix(&a, r, n);
        let counts = ints(rank_row[3]);
        let rank = usize::try_from(counts[0]).unwrap();
        let nullity = usize::try_from(counts[1]).unwrap();
        assert_eq!(
            call(rm_python_rank_nullity, shape, &[], &[], 0, ""),
            (vec![Fraction::from_int(i128::from(counts[1]))], rank)
        );
        let integer_basis = fractions(basis_row[3]);
        assert_eq!(
            call(rm_python_nullspace_integer, shape, &[], &[], 0, ""),
            (integer_basis.clone(), nullity)
        );
        // Each integer vector is a scaled free-column vector. Normalize its last nonzero entry.
        let mut free = Vec::new();
        let mut basis = Vec::new();
        for vector in integer_basis.chunks(n) {
            let j = vector.iter().rposition(|&v| v != Fraction::ZERO).unwrap();
            free.push(j);
            basis.extend(vector.iter().map(|v| v.checked_div(vector[j]).unwrap()));
        }
        assert_eq!(
            call(rm_python_nullspace, shape, &[], &[], 0, ""),
            (basis.clone(), nullity)
        );
        let pivots: Vec<_> = (0..n).filter(|j| !free.contains(j)).collect();
        assert_eq!(pivots.len(), rank);
        let entries = &a;
        let columns = pivots
            .iter()
            .flat_map(|&j| (0..r).map(move |i| Fraction::from_int(i128::from(entries[i * n + j]))))
            .collect();
        assert_eq!(
            call(rm_python_column_space, shape, &[], &[], 0, ""),
            (columns, rank)
        );
        let mut row_basis = vec![Fraction::ZERO; rank * n];
        for (i, &pivot) in pivots.iter().enumerate() {
            row_basis[i * n + pivot] = Fraction::ONE;
            for (v, &j) in free.iter().enumerate() {
                row_basis[i * n + j] = basis[v * n + pivot].checked_neg().unwrap();
            }
        }
        assert_eq!(
            call(rm_python_row_space, shape, &[], &[], 0, ""),
            (row_basis, rank)
        );
        let mut solution = vec![Fraction::ZERO; n];
        solution.extend(basis);
        assert_eq!(
            call(rm_python_solve_general, shape, &vec![0; r], &[], 0, ""),
            (solution, nullity + 1)
        );
    }
}

#[test]
fn rectangular_matrix_exports_replay_fixtures() {
    for c in rows("rank_nullity") {
        let args: Vec<_> = c[1].split(';').collect();
        let (r, n) = (args[0].parse().unwrap(), args[1].parse().unwrap());
        let a = ints(args[2]);
        let shape = matrix(&a, r, n);
        // A times its transpose exercises a nontrivial rectangular product.
        let at: Vec<_> = (0..n * r).map(|i| a[(i % r) * n + i / r]).collect();
        let mut product = Vec::new();
        for i in 0..r {
            for j in 0..r {
                product.push(Fraction::from_int(
                    (0..n)
                        .map(|k| i128::from(a[i * n + k]) * i128::from(a[j * n + k]))
                        .sum(),
                ));
            }
        }
        assert_eq!(
            call(
                rm_python_multiply,
                shape,
                &at,
                &[],
                i64::try_from(r).unwrap(),
                ""
            ),
            (product, 0)
        );
        let transposed = at
            .iter()
            .map(|&v| Fraction::from_int(i128::from(v)))
            .collect();
        assert_eq!(
            call(rm_python_transpose, shape, &[], &[], 0, ""),
            (transposed, 0)
        );
    }
}

// Laplace expansion is small here: the Gram matrices have at most four columns.
#[cfg(test)]
fn small_determinant(a: &[i128], n: usize) -> i128 {
    if n == 0 {
        return 1;
    }
    (0..n)
        .map(|j| {
            let minor: Vec<_> = (n..n * n).filter(|k| k % n != j).map(|k| a[k]).collect();
            let sign = if j % 2 == 0 { 1 } else { -1 };
            sign * a[j] * small_determinant(&minor, n - 1)
        })
        .sum()
}

// Compute A adj(A'A) A' / det(A'A), independently of the boundary implementation.
#[cfg(test)]
fn expected_projection(a: &[i64], r: usize, n: usize) -> Vec<Fraction> {
    let mut gram = vec![0_i128; n * n];
    for i in 0..n {
        for j in 0..n {
            gram[i * n + j] = (0..r)
                .map(|k| i128::from(a[k * n + i]) * i128::from(a[k * n + j]))
                .sum();
        }
    }
    let denominator = small_determinant(&gram, n);
    let mut adjugate = vec![0_i128; n * n];
    for i in 0..n {
        for j in 0..n {
            let minor: Vec<_> = (0..n * n)
                .filter(|k| k / n != j && k % n != i)
                .map(|k| gram[k])
                .collect();
            let sign = if (i + j) % 2 == 0 { 1 } else { -1 };
            adjugate[i * n + j] = sign * small_determinant(&minor, n - 1);
        }
    }
    let mut out = Vec::new();
    for i in 0..r {
        for j in 0..r {
            let mut numerator = 0;
            for k in 0..n {
                for l in 0..n {
                    numerator +=
                        i128::from(a[i * n + k]) * adjugate[k * n + l] * i128::from(a[j * n + l]);
                }
            }
            out.push(Fraction::new(numerator, denominator).unwrap());
        }
    }
    out
}

#[test]
fn fitting_and_definiteness_exports_replay_fixtures() {
    for c in rows("least_squares") {
        let args: Vec<_> = c[1].split(';').collect();
        let (r, n) = (args[0].parse().unwrap(), args[1].parse().unwrap());
        let a = ints(args[2]);
        let b = ints(args[3]);
        let shape = matrix(&a, r, n);
        let fields: Vec<_> = c[3].split('|').collect();
        let (got, count) = call(rm_python_least_squares_exact, shape, &b, &[], 0, c[2]);
        if !c[2].is_empty() {
            call(rm_python_projection_matrix, shape, &[], &[], 0, c[2]);
            continue;
        }
        let x = fractions(fields[0]);
        assert_eq!((got, count), (x.clone(), 0));
        let mut residual = fractions(fields[1]);
        residual.extend(fractions(fields[2]));
        assert_eq!(
            call(rm_python_residual_exact, shape, &b, &x, 0, ""),
            (residual.clone(), 0)
        );
        let (projection, count) = call(rm_python_projection_matrix, shape, &[], &[], 0, "");
        assert_eq!(
            (projection.clone(), count),
            (expected_projection(&a, r, n), 0)
        );
        for i in 0..r {
            let fitted = (0..r).fold(Fraction::ZERO, |acc, j| {
                acc.checked_add(
                    projection[i * r + j]
                        .checked_mul(Fraction::from_int(i128::from(b[j])))
                        .unwrap(),
                )
                .unwrap()
            });
            assert_eq!(
                fitted,
                Fraction::from_int(i128::from(b[i]))
                    .checked_sub(residual[i])
                    .unwrap()
            );
        }
    }
    for c in rows("positive_definite") {
        let args: Vec<_> = c[1].split(';').collect();
        let n = args[0].parse().unwrap();
        let a = ints(args[1]);
        assert_eq!(
            call(
                rm_python_is_positive_definite_exact,
                matrix(&a, n, n),
                &[],
                &[],
                0,
                ""
            ),
            (vec![], usize::from(c[3] == "true"))
        );
    }
}

#[test]
fn inverse_of_a_non_square_matrix_fails_and_keeps_the_output() {
    let a = [1_i64, 2, 3, 4, 5, 6];
    let mut out = vec![zero(); 6];
    let mut counts = [7_usize; 2];
    let result = Rationals {
        data: out.as_mut_ptr(),
        len: out.len(),
    };
    // SAFETY: All buffers are live, correctly sized and disjoint.
    let status = unsafe {
        rm_python_inverse(
            matrix(&a, 2, 3),
            empty_input(),
            no_rationals(),
            0,
            result,
            counts.as_mut_ptr(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 1);
    assert_eq!(counts, [7, 7]);
    assert_eq!(out[0].numerator, Integer::from(0));
}
