//! Property tests with a fixed seed: laws, symmetry and round trips. A failure gives the seed case.
//! The arithmetic is exact, so each law holds with no tolerance.

use ricemath_linalg_small::inverse::{identity, inverse, multiply, transpose};
use ricemath_linalg_small::spaces::{nullspace_integer, projection_matrix, rank_nullity};
use ricemath_linalg_small::{
    Fraction,
    determinant::determinant,
    polynomial::characteristic_polynomial,
    rank,
    solve::{adjugate, solve},
};

const CASES: u32 = 2000;
const Z: Fraction = Fraction::ZERO;

/// The xorshift64 generator. Each test has its own fixed seed.
struct Random(u64);

impl Random {
    /// A whole number in `low..=high`.
    fn int(&mut self, low: i64, high: i64) -> i64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        let span = u64::try_from(high - low + 1).unwrap();
        low + i64::try_from(self.0 % span).unwrap()
    }
}

/// Runs a law with a random 3 by 3 matrix of small entries.
fn law(seed: u64, check: impl Fn([i64; 9])) {
    let mut random = Random(seed);
    for _ in 0..CASES {
        check(core::array::from_fn(|_| random.int(-20, 20)));
    }
}

fn det3(a: &[i64; 9]) -> i128 {
    determinant(a, 3, &mut [0; 9]).unwrap()
}

fn product(a: &[i64; 9], b: &[i64; 9]) -> [i128; 9] {
    let mut out = [0; 9];
    multiply(a, b, (3, 3, 3), &mut out).unwrap();
    out
}

#[test]
fn the_determinant_of_a_transpose_is_the_same() {
    law(13, |a| {
        let mut t = [0; 9];
        transpose(&a, 3, 3, &mut t).unwrap();
        assert_eq!(det3(&a), det3(&t), "{a:?}");
    });
}

#[test]
fn the_determinant_is_a_product_law_and_scales_by_the_cube() {
    law(17, |a| {
        let b: [i64; 9] = core::array::from_fn(|i| a[(i + 4) % 9]);
        let p = product(&a, &b);
        let p64: [i64; 9] = p.map(|x| i64::try_from(x).unwrap());
        assert_eq!(det3(&p64), det3(&a) * det3(&b), "{a:?}");
        let s: [i64; 9] = a.map(|x| 3 * x);
        assert_eq!(det3(&s), 27 * det3(&a), "{a:?}");
    });
}

#[test]
fn the_adjugate_times_the_matrix_is_the_determinant_times_the_identity() {
    law(19, |a| {
        let mut adj = [0; 9];
        adjugate(&a, 3, &mut [0; 32], &mut adj).unwrap();
        let adj64: [i64; 9] = adj.map(|x| i64::try_from(x).unwrap());
        let p = product(&adj64, &a);
        let mut id = [0; 9];
        identity(3, &mut id).unwrap();
        let d = det3(&a);
        assert_eq!(p, id.map(|x| i128::from(x) * d), "{a:?}");
    });
}

#[test]
fn the_inverse_times_the_matrix_is_the_identity() {
    law(23, |a| {
        let mut out = [Z; 16];
        if inverse(&a, 3, &mut [Z; 32], &mut out).is_err() {
            assert_eq!(det3(&a), 0, "{a:?}");
            return;
        }
        for i in 0..3 {
            for j in 0..3 {
                let mut sum = Z;
                for k in 0..3 {
                    let t =
                        out[3 * i + k].checked_mul(Fraction::from_int(i128::from(a[3 * k + j])));
                    sum = sum.checked_add(t.unwrap()).unwrap();
                }
                assert_eq!(sum, Fraction::from_int(i128::from(i == j)), "{a:?}");
            }
        }
    });
}

#[test]
fn the_solution_solves_the_system() {
    law(29, |a| {
        let b = [a[0], a[4], a[8]];
        let mut x = [0; 4];
        let Ok(d) = solve(&a, 3, &b, &mut [0; 32], &mut x) else {
            assert_eq!(det3(&a), 0, "{a:?}");
            return;
        };
        for i in 0..3 {
            let row: i128 = (0..3).map(|j| i128::from(a[3 * i + j]) * x[j]).sum();
            assert_eq!(row, i128::from(b[i]) * d, "{a:?}");
        }
    });
}

#[test]
fn the_characteristic_polynomial_has_the_trace_and_the_determinant() {
    law(31, |a| {
        let mut c = [0; 4];
        characteristic_polynomial(&a, 3, &mut [0; 32], &mut c).unwrap();
        assert_eq!(c[0], 1, "{a:?}");
        assert_eq!(c[1], -i128::from(a[0] + a[4] + a[8]), "{a:?}");
        assert_eq!(c[3], -det3(&a), "{a:?}");
    });
}

#[test]
fn the_rank_and_the_nullity_add_up_and_the_null_space_is_null() {
    law(37, |a| {
        let (r, n) = rank_nullity(&a, 3, 3, &mut [0; 16]).unwrap();
        assert_eq!(r + n, 3, "{a:?}");
        assert_eq!(rank(&a, 3, 3, &mut [0; 16]), Ok(r), "{a:?}");
        let mut basis = [0; 16];
        assert_eq!(nullspace_integer(&a, 3, 3, &mut [Z; 16], &mut basis), Ok(n));
        for v in 0..n {
            for i in 0..3 {
                let s: i128 = (0..3)
                    .map(|j| i128::from(a[3 * i + j]) * basis[3 * v + j])
                    .sum();
                assert_eq!(s, 0, "{a:?}");
            }
        }
    });
}

#[test]
fn a_projection_is_idempotent() {
    let mut random = Random(41);
    for _ in 0..CASES {
        let a: [i64; 6] = core::array::from_fn(|_| random.int(-9, 9));
        let mut p = [Z; 16];
        if projection_matrix(&a, 3, 2, &mut [0; 16], &mut [Z; 32], &mut p).is_err() {
            continue;
        }
        for i in 0..3 {
            for j in 0..3 {
                let mut sum = Z;
                for k in 0..3 {
                    sum = sum
                        .checked_add(p[3 * i + k].checked_mul(p[3 * k + j]).unwrap())
                        .unwrap();
                }
                assert_eq!(sum, p[3 * i + j], "{a:?}");
            }
        }
    }
}
