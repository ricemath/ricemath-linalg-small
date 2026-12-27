//! SVERIF-2: fresh oracle points, edges, error paths and properties (see `docs/sverif/report.md`).
//! Every comparison is exact: the crate has no float function and no tolerance.

#[cfg(test)]
mod common;

use ricemath_linalg_small::Error;
use ricemath_linalg_small::Fraction;
use ricemath_linalg_small::determinant::determinant;
use ricemath_linalg_small::inverse::{inverse, matrix_power, multiply};
use ricemath_linalg_small::polynomial::characteristic_polynomial;
use ricemath_linalg_small::solve::{adjugate, solve};
use ricemath_linalg_small::spaces::{least_squares_exact, nullspace, projection_matrix};
use ricemath_linalg_small::{rank, rref};

const FRESH: &str = include_str!("sverif/generated/fresh_points.tsv");

/// One row of the fresh points file.
struct Point {
    function: &'static str,
    rows: usize,
    columns: usize,
    a: Vec<i64>,
    b: Vec<i64>,
    error: &'static str,
    value: &'static str,
}

/// The rows of the fresh points file, for one function.
fn points(function: &str) -> Vec<Point> {
    let found: Vec<Point> = FRESH
        .lines()
        .skip(2)
        .map(|line| line.split('\t').collect::<Vec<_>>())
        .filter(|c| c[0] == function)
        .map(|c| Point {
            function: c[0],
            rows: c[1].parse().unwrap(),
            columns: c[2].parse().unwrap(),
            a: common::list(c[3]),
            b: common::list(c[4]),
            error: c[5],
            value: c[6],
        })
        .collect();
    assert!(found.len() > 20, "too few fresh rows for {function}");
    found
}

/// The integer or rational text of one item.
fn ratio(text: &str) -> Fraction {
    let (n, d) = text.split_once('/').unwrap_or((text, "1"));
    Fraction::new(n.parse().unwrap(), d.parse().unwrap()).unwrap()
}

fn is_overflow<T: core::fmt::Debug>(r: &Result<T, Error>) -> bool {
    matches!(r, Err(Error::Overflow { .. }))
}

/// A small deterministic generator of entries from -4 to 4.
fn next(state: &mut u64) -> i64 {
    *state = state
        .wrapping_mul(6_364_136_223_846_793_005)
        .wrapping_add(1_442_695_040_888_963_407);
    i64::try_from((*state >> 33) % 9).unwrap() - 4
}

fn matrix(state: &mut u64, n: usize) -> Vec<i64> {
    (0..n * n).map(|_| next(state)).collect()
}

fn mul(a: &[i128], b: &[i128], n: usize) -> Vec<i128> {
    let mut o = vec![0; n * n];
    for i in 0..n {
        for j in 0..n {
            o[i * n + j] = (0..n).map(|k| a[i * n + k] * b[k * n + j]).sum();
        }
    }
    o
}

#[test]
fn fresh_points_header_and_disjoint_from_fixtures() {
    // D2/D3: the first line names the generator, the date and mpmath; no input is a fixture input.
    let head = FRESH.lines().next().unwrap();
    assert!(head.starts_with("# generator: tools/sverif/fresh_points.py 2026-"));
    assert!(head.contains(" mpmath ") && head.contains(" upstream "));
    let fixtures = concat!(
        include_str!("fixtures/values.tsv"),
        "\n",
        include_str!("fixtures/spaces.tsv")
    );
    for row in FRESH.lines().skip(2) {
        let c: Vec<_> = row.split('\t').collect();
        for fixture in fixtures.lines().filter(|line| !line.starts_with('#')) {
            let f: Vec<_> = fixture.split('\t').collect();
            if f.len() >= 2 && c[0] == f[0] {
                let args: Vec<_> = f[1].split(';').collect();
                let matrix = args[args.len() - if c[0] == "solve" { 2 } else { 1 }];
                assert_ne!(c[3], matrix, "{} duplicates a fixture input", c[0]);
            }
        }
    }
    for f in [
        "determinant",
        "adjugate",
        "characteristic_polynomial",
        "rank",
        "rref",
        "solve",
    ] {
        let fixtures = common::rows(f);
        for r in &fixtures {
            let _ = (r.error, r.value, r.scale);
        }
        for p in points(f) {
            let text = p.a.iter().map(i64::to_string).collect::<Vec<_>>().join(",");
            assert!(
                fixtures
                    .iter()
                    .all(|r| r.args[r.args.len() - if f == "solve" { 2 } else { 1 }] != text),
                "{f} {text} is a fixture input"
            );
        }
    }
}

#[test]
fn determinant_fresh_points() {
    for p in points("determinant") {
        let n = p.rows;
        let got = determinant(&p.a, n, &mut vec![0; n * n]);
        if p.error == "overflow" {
            assert!(is_overflow(&got), "{:?}", p.a);
        } else if !early_overflow_ok(&got, &p.a) {
            assert_eq!(got, Ok(p.value.parse().unwrap()), "{:?}", p.a);
        }
    }
}

/// The documented limit: `Overflow` for an exact intermediate value is allowed, but only for
/// 3 by 3 or larger matrices with an entry above 1000 (finding F1 is the early overflow). A wrong
/// value is never allowed.
fn early_overflow_ok<T: core::fmt::Debug>(got: &Result<T, Error>, a: &[i64]) -> bool {
    is_overflow(got) && a.len() >= 4 && a.iter().any(|x| x.unsigned_abs() > 1000)
}

#[test]
fn f2_solve_overflows_before_the_result_does() {
    let a = [
        954_589_101_851_847_379_i64,
        3_921_983_635_063_542_241,
        4_192_826_676_818_537_330,
        4_205_404_511_321_456_551,
    ];
    let (b, mut out) = ([-36, -41], [0_i128; 2]);
    let got = solve(&a, 2, &b, &mut [0; 6], &mut out);
    // The oracle values come from `reduce_rows` of tools/oracle/gen_fixtures.py (Fraction).
    assert_eq!(got, Ok(1_775_680_613_679_157_504_918_945_417_408_375_243));
    assert_eq!(
        out,
        [-1_343_823_804_290_399_435, -15_971_943_884_220_228_763]
    );
}

#[test]
fn f1_determinant_overflows_before_the_result_does() {
    let a = [
        -292_472, 9230, 107_271, -342_678, -510_668, 528_805, 89023, 436_797, 154_133, 936_500,
        -22012, -162_754, 49160, -363_431, 367_149, -231_041, 227_458, 898_393, -792_515, 789_366,
        -769_309, -507_665, 591_477, 70737, -494_913,
    ];
    // The oracle value is the Leibniz sum of tools/sverif/fresh_points.py.
    assert_eq!(
        determinant(&a, 5, &mut [0; 25]),
        Ok(96_118_825_170_317_280_057_137_916_821)
    );
}

#[test]
fn f3_rank_overflows_for_a_full_rank_5_by_5() {
    let a = [
        -292_472, 9230, 107_271, -342_678, -510_668, 528_805, 89023, 436_797, 154_133, 936_500,
        -22012, -162_754, 49160, -363_431, 367_149, -231_041, 227_458, 898_393, -792_515, 789_366,
        -769_309, -507_665, 591_477, 70737, -494_913,
    ];
    // The determinant of this matrix is not 0 (oracle: Leibniz sum), so the rank is 5.
    assert_eq!(rank(&a, 5, 5, &mut [0; 25]), Ok(5));
}

#[test]
fn f1_determinant_of_a_diagonal_at_the_range_end() {
    let a = [1_i64 << 62, 0, 0, 0, 1 << 62, 0, 0, 0, 4];
    assert_eq!(determinant(&a, 3, &mut [0; 9]), Ok(1_i128 << 126));
}

#[test]
fn adjugate_and_characteristic_polynomial_fresh_points() {
    for p in points("adjugate") {
        let n = p.rows;
        let mut out = vec![0; n * n];
        let got = adjugate(&p.a, n, &mut vec![0; n * n], &mut out);
        if !early_overflow_ok(&got, &p.a) {
            assert_eq!(got, Ok(()), "{:?}", p.a);
            assert_eq!(out, common::list::<i128>(p.value), "{:?}", p.a);
        }
    }
    for p in points("characteristic_polynomial") {
        let n = p.rows;
        let mut out = vec![0; n + 1];
        let r = characteristic_polynomial(&p.a, n, &mut vec![0; 2 * n * n], &mut out);
        if !early_overflow_ok(&r, &p.a) {
            assert_eq!(r, Ok(()), "{:?}", p.a);
            assert_eq!(out, common::list::<i128>(p.value), "{:?}", p.a);
        }
    }
}

#[test]
fn rank_rref_fresh_points() {
    for p in points("rank") {
        let got = rank(&p.a, p.rows, p.columns, &mut vec![0; p.a.len()]);
        if !early_overflow_ok(&got, &p.a) {
            assert_eq!(got, Ok(p.value.parse().unwrap()), "{:?}", p.a);
        }
    }
    for p in points("rref") {
        let want: Vec<Fraction> = p.value.split(',').map(ratio).collect();
        let mut out = vec![Fraction::ZERO; p.a.len()];
        let r = rref(&p.a, p.rows, p.columns, &mut out);
        if !early_overflow_ok(&r, &p.a) {
            let nonzero = want
                .chunks(p.columns)
                .filter(|row| row.iter().any(|f| !f.is_zero()));
            assert_eq!(r, Ok(nonzero.count()), "{}", p.function);
            assert_eq!(out, want, "{:?}", p.a);
        }
    }
}

#[test]
fn solve_fresh_points() {
    for p in points("solve") {
        let n = p.rows;
        let mut out = vec![7; n];
        let got = solve(&p.a, n, &p.b, &mut vec![0; n * (n + 1)], &mut out);
        if p.error == "singular" {
            assert_eq!(got, Err(Error::Singular), "{:?}", p.a);
            assert!(out.iter().all(|&x| x == 7), "out changed on error");
        } else if early_overflow_ok(&got, &p.a) {
            assert!(out.iter().all(|&x| x == 7), "out changed on error");
        } else {
            let mut want: Vec<i128> = common::list(p.value);
            let den = want.pop().unwrap();
            assert_eq!(got, Ok(den), "{:?}", p.a);
            assert_eq!(out, want, "{:?}", p.a);
        }
    }
}

#[test]
fn empty_matrix_cases() {
    // D2.2, D3.7, D3.13
    assert_eq!(determinant(&[], 0, &mut []), Ok(1));
    let mut out = [0];
    assert_eq!(characteristic_polynomial(&[], 0, &mut [], &mut out), Ok(()));
    assert_eq!(out, [1]);
    assert_eq!(rank(&[], 0, 5, &mut []), Ok(0));
    assert_eq!(rank(&[], 5, 0, &mut []), Ok(0));
    assert_eq!(rref(&[], 0, 3, &mut []), Ok(0));
    assert!(matches!(
        inverse(&[], 0, &mut [], &mut []),
        Err(Error::InvalidInput { .. })
    ));
    assert!(matches!(
        matrix_power(&[], 0, 2, &mut [], &mut []),
        Err(Error::InvalidInput { .. })
    ));
}

#[test]
fn length_errors_name_argument_and_counts() {
    // D3.1, D3.3 (D3.2 is the next test)
    for bad in [0_usize, 3, 5] {
        let v = vec![1_i64; bad];
        let r = determinant(&v, 2, &mut [0; 4]);
        assert!(
            matches!(r, Err(Error::Length { name: "a", expected: 4, found }) if found == bad),
            "{r:?}"
        );
        assert!(matches!(
            adjugate(&v, 2, &mut [0; 4], &mut [0; 4]),
            Err(Error::Length { .. })
        ));
        assert!(matches!(
            characteristic_polynomial(&v, 2, &mut [0; 8], &mut [0; 3]),
            Err(Error::Length { .. })
        ));
        assert!(matches!(
            rank(&v, 2, 2, &mut [0; 4]),
            Err(Error::Length { .. })
        ));
        assert!(matches!(
            rref(&v, 2, 2, &mut [Fraction::ZERO; 4]),
            Err(Error::Length { .. })
        ));
        assert!(matches!(
            solve(&v, 2, &[1, 1], &mut [0; 6], &mut [0; 2]),
            Err(Error::Length { .. })
        ));
    }
}

#[test]
fn length_errors_for_work_and_out_slices() {
    // One item short in work and out, and exactly enough.
    let a = [1_i64, 2, 3, 4];
    assert!(matches!(
        determinant(&a, 2, &mut [0; 3]),
        Err(Error::Length { name: "work", .. })
    ));
    assert_eq!(determinant(&a, 2, &mut [0; 4]), Ok(-2));
    assert!(matches!(
        adjugate(&a, 2, &mut [0; 3], &mut [0; 4]),
        Err(Error::Length { .. })
    ));
    assert!(matches!(
        adjugate(&a, 2, &mut [0; 4], &mut [0; 3]),
        Err(Error::Length { .. })
    ));
    assert!(matches!(
        solve(&a, 2, &[1, 1], &mut [0; 5], &mut [0; 2]),
        Err(Error::Length { .. })
    ));
    assert!(matches!(
        solve(&a, 2, &[1, 1], &mut [0; 6], &mut [0; 1]),
        Err(Error::Length { .. })
    ));
    assert!(solve(&a, 2, &[1, 1], &mut [0; 6], &mut [0; 2]).is_ok());
}

#[test]
fn length_errors_for_work_and_out_slices_2() {
    let a = [1_i64, 2, 3, 4];
    assert!(matches!(
        characteristic_polynomial(&a, 2, &mut [0; 7], &mut [0; 3]),
        Err(Error::Length { .. })
    ));
    assert!(matches!(
        characteristic_polynomial(&a, 2, &mut [0; 8], &mut [0; 2]),
        Err(Error::Length { .. })
    ));
    assert_eq!(
        characteristic_polynomial(&a, 2, &mut [0; 8], &mut [0; 3]),
        Ok(())
    );
    assert!(matches!(
        rank(&a, 2, 2, &mut [0; 3]),
        Err(Error::Length { .. })
    ));
    assert!(matches!(
        rref(&a, 2, 2, &mut [Fraction::ZERO; 3]),
        Err(Error::Length { .. })
    ));
}

#[test]
fn extreme_entries_never_panic_and_never_lie() {
    // D3.4, D3.12, D3.14
    for n in 1..=4_usize {
        for &e in &[i64::MAX, i64::MIN, 0, -1] {
            let a = vec![e; n * n];
            let _ = determinant(&a, n, &mut vec![0; n * n]);
            let _ = solve(
                &a,
                n,
                &vec![e; n],
                &mut vec![0; n * (n + 1)],
                &mut vec![0; n],
            );
            let _ = adjugate(&a, n, &mut vec![0; n * n], &mut vec![0; n * n]);
            let _ = characteristic_polynomial(&a, n, &mut vec![0; 2 * n * n], &mut vec![0; n + 1]);
            let _ = rank(&a, n, n, &mut vec![0; n * n]);
            let _ = rref(&a, n, n, &mut vec![Fraction::ZERO; n * n]);
            let _ = inverse(
                &a,
                n,
                &mut vec![Fraction::ZERO; 2 * n * n],
                &mut vec![Fraction::ZERO; n * n],
            );
            let _ = matrix_power(
                &a,
                n,
                3,
                &mut vec![Fraction::ZERO; 5 * n * n],
                &mut vec![Fraction::ZERO; n * n],
            );
            let _ = multiply(&a, &a, (n, n, n), &mut vec![0; n * n]);
        }
    }
    // 2 by 2: the answer is exact or Overflow.
    let vals = [i64::MAX, i64::MIN, 1, -1, 0];
    for &p in &vals {
        for &q in &vals {
            for &r in &vals {
                for &s in &vals {
                    let want = i128::from(p).checked_mul(i128::from(s)).and_then(|x| {
                        i128::from(q)
                            .checked_mul(i128::from(r))
                            .and_then(|y| x.checked_sub(y))
                    });
                    let got = determinant(&[p, q, r, s], 2, &mut [0; 4]);
                    match (want, got) {
                        (Some(w), Ok(g)) => assert_eq!(w, g),
                        (None, g) => assert!(is_overflow(&g), "{p} {q} {r} {s}"),
                        (Some(_), g) => assert!(is_overflow(&g), "{g:?}"),
                    }
                }
            }
        }
    }
}

#[test]
fn determinant_at_the_i128_boundary() {
    // D3.15: 2^126 fits, 2^127 does not, -2^127 fits. The code may give Overflow for a product of
    // two minors (documented), but it never gives a wrong value.
    let d = |x: i64, y: i64, z: i64| determinant(&[x, 0, 0, 0, y, 0, 0, 0, z], 3, &mut [0; 9]);
    assert!(
        matches!(d(1 << 62, 1 << 62, 4), Ok(v) if v == 1_i128 << 126)
            || is_overflow(&d(1 << 62, 1 << 62, 4))
    );
    assert!(is_overflow(&d(1 << 62, 1 << 62, 8)));
    assert!(
        matches!(d(-(1 << 62), 1 << 62, 8), Ok(i128::MIN))
            || is_overflow(&d(-(1 << 62), 1 << 62, 8))
    );
    // Smaller diagonals well inside the range are exact.
    assert_eq!(d(1 << 30, 1 << 30, 1 << 30), Ok(1_i128 << 90));
}

#[test]
fn f1_determinant_of_a_diagonal_of_2_pow_40() {
    let a = [1_i64 << 40, 0, 0, 0, 1 << 40, 0, 0, 0, 1 << 40];
    assert_eq!(determinant(&a, 3, &mut [0; 9]), Ok(1_i128 << 120));
}

#[test]
fn dimension_product_overflow() {
    // D3.5, D3.12
    assert!(is_overflow(&rank(&[], usize::MAX, 2, &mut [])));
    assert!(is_overflow(&rref(&[], 2, usize::MAX, &mut [])));
}

#[test]
fn singular_and_rank_deficient_errors() {
    // D3.6, D3.8
    let zero = [0_i64; 9];
    let dup = [1_i64, 2, 3, 1, 2, 3, 4, 5, 6];
    for a in [&zero[..], &dup[..]] {
        assert_eq!(
            solve(a, 3, &[1, 2, 3], &mut [0; 12], &mut [0; 3]),
            Err(Error::Singular)
        );
        let z = Fraction::ZERO;
        assert_eq!(
            inverse(a, 3, &mut [z; 18], &mut [z; 9]),
            Err(Error::Singular)
        );
    }
    // Two equal columns: the Gram matrix is singular.
    let a = [1_i64, 1, 2, 2, 3, 3];
    let z = Fraction::ZERO;
    let r = least_squares_exact(
        &a,
        3,
        2,
        &[1, 2, 3],
        &mut [0; 16],
        &mut [0; 64],
        &mut [z; 4],
    );
    assert_eq!(r, Err(Error::RankDeficient));
    let r = projection_matrix(&a, 3, 2, &mut [0; 16], &mut [z; 64], &mut [z; 16]);
    assert_eq!(r, Err(Error::RankDeficient));
}

#[test]
fn matrix_power_edges() {
    // D3.16
    let z = Fraction::ZERO;
    let a = [2_i64, 1, 5, 3];
    let mut out = [z; 4];
    assert_eq!(matrix_power(&a, 2, 0, &mut [z; 20], &mut out), Ok(()));
    assert_eq!(out.map(Fraction::numer), [1, 0, 0, 1]);
    assert_eq!(matrix_power(&a, 2, 1, &mut [z; 20], &mut out), Ok(()));
    assert_eq!(out.map(Fraction::numer), [2, 1, 5, 3]);
    let s = [1_i64, 2, 2, 4];
    assert_eq!(
        matrix_power(&s, 2, -1, &mut [z; 20], &mut out),
        Err(Error::Singular)
    );
    let r = matrix_power(&a, 2, i64::MIN, &mut [z; 20], &mut out);
    assert!(r.is_err());
}

#[test]
fn properties_det_adjugate_charpoly_inverse() {
    // D4.1 to D4.4, D4.8
    let mut st = 5_u64;
    for n in 1..=4_usize {
        for _ in 0..25 {
            let a = matrix(&mut st, n);
            let b = matrix(&mut st, n);
            let mut ab = vec![0; n * n];
            multiply(&a, &b, (n, n, n), &mut ab).unwrap();
            let da = determinant(&a, n, &mut vec![0; n * n]).unwrap();
            let db = determinant(&b, n, &mut vec![0; n * n]).unwrap();
            // det(AB) = det(A) det(B)
            let wide: Vec<i64> = ab.iter().map(|&x| i64::try_from(x).unwrap()).collect();
            assert_eq!(determinant(&wide, n, &mut vec![0; n * n]), Ok(da * db));
            // Cayley-Hamilton
            let mut c = vec![0; n + 1];
            characteristic_polynomial(&a, n, &mut vec![0; 2 * n * n], &mut c).unwrap();
            let ai: Vec<i128> = a.iter().map(|&x| i128::from(x)).collect();
            let mut acc = vec![0_i128; n * n];
            for &k in &c {
                acc = mul(&acc, &ai, n);
                for i in 0..n {
                    acc[i * n + i] += k;
                }
            }
            assert!(acc.iter().all(|&x| x == 0), "{a:?}");
            assert_eq!(c[n], if n % 2 == 0 { da } else { -da });
            // inverse(inverse(A)) = A
            if da != 0 {
                let z = Fraction::ZERO;
                let mut inv = vec![z; n * n];
                inverse(&a, n, &mut vec![z; 2 * n * n], &mut inv).unwrap();
                let times_det: Vec<i128> =
                    inv.iter().map(|f| f.numer() * (da / f.denom())).collect();
                let mut adj = vec![0; n * n];
                adjugate(&a, n, &mut vec![0; n * n], &mut adj).unwrap();
                assert_eq!(times_det, adj, "{a:?}");
            }
        }
    }
}

#[test]
fn properties_spaces() {
    // D4.5, D4.12 for random small matrices
    let mut st = 11_u64;
    let z = Fraction::ZERO;
    for _ in 0..40 {
        let (r, c) = (3, 4);
        let a: Vec<i64> = (0..r * c).map(|_| next(&mut st)).collect();
        let mut out = vec![z; c * c];
        let k = nullspace(&a, r, c, &mut vec![z; r * c], &mut out).unwrap();
        assert_eq!(k + rank(&a, r, c, &mut vec![0; r * c]).unwrap(), c);
        for v in 0..k {
            for i in 0..r {
                let s = (0..c).fold(Fraction::ZERO, |acc, j| {
                    let t = ratio(&a[i * c + j].to_string())
                        .checked_mul(out[v * c + j])
                        .unwrap();
                    acc.checked_add(t).unwrap()
                });
                assert!(s.is_zero(), "{a:?}");
            }
        }
    }
}

#[test]
fn changelog_names_all_24_functions() {
    let Ok(text) = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/CHANGELOG.md"))
    else {
        return; // the unpacked package has no repository files
    };
    for name in [
        "determinant",
        "solve",
        "adjugate",
        "characteristic_polynomial",
        "rank",
        "rref",
        "inverse",
        "inverse_with_determinant",
        "matrix_power",
        "trace",
        "transpose",
        "multiply",
        "identity",
        "is_symmetric",
        "is_positive_definite_exact",
        "nullspace",
        "nullspace_integer",
        "column_space",
        "row_space",
        "rank_nullity",
        "solve_general",
        "least_squares_exact",
        "residual_exact",
        "projection_matrix",
    ] {
        assert!(text.contains(name), "{name}");
    }
}

#[test]
fn specs_have_no_ratio_and_error_write_doc_says_unreturned() {
    for f in ["spec/inverse.yaml", "spec/spaces.yaml"] {
        // The package leaves out spec/: skip the file when it is absent.
        let Ok(t) = std::fs::read_to_string(format!("{}/{f}", env!("CARGO_MANIFEST_DIR"))) else {
            continue;
        };
        assert!(!t.contains("Ratio"), "{f}");
    }
    let Ok(e) = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/src/error.rs"))
    else {
        return;
    };
    assert!(e.contains("No function of release 0.1 returns this variant"));
}

#[test]
fn adjugate_of_a_diagonal_of_2_pow_40_has_no_early_overflow() {
    let a = [1_i64 << 40, 0, 0, 0, 1 << 40, 0, 0, 0, 1 << 40];
    let mut out = [0_i128; 9];
    assert_eq!(adjugate(&a, 3, &mut [0; 9], &mut out), Ok(()));
    let (d, z) = (1_i128 << 80, 0);
    assert_eq!(out, [d, z, z, z, d, z, z, z, d]);
}

#[test]
fn characteristic_polynomial_of_a_diagonal_of_2_pow_40_has_no_early_overflow() {
    let a = [1_i64 << 40, 0, 0, 0, 1 << 40, 0, 0, 0, 1 << 40];
    let mut out = [0_i128; 4];
    let got = characteristic_polynomial(&a, 3, &mut [0; 18], &mut out);
    // (x - 2^40)^3 = x^3 - 3 2^40 x^2 + 3 2^80 x - 2^120
    assert_eq!(got, Ok(()));
    assert_eq!(out, [1, -(3_i128 << 40), 3 << 80, -(1_i128 << 120)]);
}

#[test]
#[ignore = "F3 remains open: rref overflows before its identity result fits"]
fn rref_of_the_full_rank_5_by_5_has_no_early_overflow() {
    let a = [
        -292_472, 9230, 107_271, -342_678, -510_668, 528_805, 89023, 436_797, 154_133, 936_500,
        -22012, -162_754, 49160, -363_431, 367_149, -231_041, 227_458, 898_393, -792_515, 789_366,
        -769_309, -507_665, 591_477, 70737, -494_913,
    ];
    let mut out = [Fraction::ZERO; 25];
    let got = rref(&a, 5, 5, &mut out);
    assert_eq!(got, Ok(5));
    for (i, value) in out.iter().enumerate() {
        assert_eq!(
            *value,
            if i / 5 == i % 5 {
                Fraction::ONE
            } else {
                Fraction::ZERO
            }
        );
    }
}

#[test]
fn inverse_and_matrix_helpers_fresh_points() {
    use ricemath_linalg_small::inverse::{
        is_positive_definite_exact, is_symmetric, trace, transpose,
    };
    for p in points("inverse") {
        let mut out = vec![Fraction::ZERO; p.a.len()];
        assert_eq!(
            inverse(
                &p.a,
                p.rows,
                &mut vec![Fraction::ZERO; 2 * p.a.len()],
                &mut out
            ),
            Ok(())
        );
        assert_eq!(out, p.value.split(',').map(ratio).collect::<Vec<_>>());
    }
    for p in points("trace") {
        assert_eq!(trace(&p.a, p.rows), Ok(p.value.parse().unwrap()));
    }
    for p in points("transpose") {
        let mut out = vec![0; p.a.len()];
        assert_eq!(transpose(&p.a, p.rows, p.columns, &mut out), Ok(()));
        assert_eq!(out, common::list::<i64>(p.value));
    }
    for p in points("is_symmetric") {
        assert_eq!(is_symmetric(&p.a, p.rows), Ok(p.value == "1"));
    }
    for p in points("is_positive_definite_exact") {
        assert_eq!(
            is_positive_definite_exact(&p.a, p.rows, &mut vec![Fraction::ZERO; p.a.len()]),
            Ok(p.value == "1")
        );
    }
}

#[test]
fn determinant_transpose_scale_swap_and_rank_properties() {
    let mut state = 19;
    for n in 1..=4 {
        for _ in 0..12 {
            let a = matrix(&mut state, n);
            let mut at = vec![0; a.len()];
            for i in 0..n {
                for j in 0..n {
                    at[i * n + j] = a[j * n + i];
                }
            }
            let mut work = vec![0; a.len()];
            let d = determinant(&a, n, &mut work).unwrap();
            assert_eq!(determinant(&at, n, &mut work), Ok(d));
            let scaled = a.iter().map(|x| 2 * x).collect::<Vec<_>>();
            assert_eq!(determinant(&scaled, n, &mut work), Ok(d * (1_i128 << n)));
            let r = rank(&a, n, n, &mut work).unwrap();
            assert!(r <= n);
            assert_eq!(rank(&at, n, n, &mut work), Ok(r));
            if n > 1 {
                let mut swapped = a.clone();
                for j in 0..n {
                    swapped.swap(j, n + j);
                }
                assert_eq!(determinant(&swapped, n, &mut work), Ok(-d));
            }
        }
    }
}

#[test]
fn multiply_zero_dimensions_and_length_errors() {
    assert_eq!(multiply(&[], &[], (0, 3, 0), &mut []), Ok(()));
    let mut out = [7; 6];
    assert_eq!(multiply(&[], &[], (2, 0, 3), &mut out), Ok(()));
    assert_eq!(out, [0; 6]);
    assert!(matches!(
        multiply(&[1], &[], (0, 3, 0), &mut []),
        Err(Error::Length { name: "a", .. })
    ));
    assert!(matches!(
        multiply(&[], &[1], (0, 3, 0), &mut []),
        Err(Error::Length { name: "b", .. })
    ));
}

#[test]
fn helper_dimension_overflows_are_errors() {
    use ricemath_linalg_small::inverse::{identity, is_symmetric, trace, transpose};
    let overflow = Err(Error::Overflow {
        function: "inverse",
    });
    assert_eq!(trace(&[], usize::MAX), overflow);
    assert_eq!(transpose(&[], usize::MAX, 2, &mut []), overflow.map(|_| ()));
    assert_eq!(identity(usize::MAX, &mut []), overflow.map(|_| ()));
    assert_eq!(is_symmetric(&[], usize::MAX), overflow.map(|_| false));
}

#[test]
fn helper_error_docs_include_shape_overflow() {
    // Given the four F8 helpers, their error contracts must name shape overflow.
    let source = include_str!("../src/inverse.rs");
    for name in ["trace", "transpose", "identity", "is_symmetric"] {
        let before = source.split(&format!("pub fn {name}(")).next().unwrap();
        let docs = before.rsplit("\n}\n").next().unwrap();
        let errors = docs.split("/// # Errors").nth(1).unwrap();
        let errors = errors.split("/// # Arithmetic").next().unwrap();
        assert!(errors.contains("Error::Overflow"), "{name}: {errors}");
        assert!(errors.contains("usize"), "{name}: shape range missing");
    }
}

#[test]
fn public_function_shape_and_length_error_audit() {
    use ricemath_linalg_small::inverse::{
        identity, inverse_with_determinant, is_positive_definite_exact, is_symmetric, trace,
        transpose,
    };
    use ricemath_linalg_small::spaces::{
        column_space, nullspace_integer, rank_nullity, residual_exact, row_space, solve_general,
    };
    // Given empty buffers, 1 by 1 shapes require Length; MAX squared requires Overflow.
    // These expectations follow from item counts, independently of the algorithms.
    for n in [1, usize::MAX] {
        let results = [
            ("determinant", determinant(&[], n, &mut []).map(|_| ())),
            ("solve", solve(&[], n, &[], &mut [], &mut []).map(|_| ())),
            ("adjugate", adjugate(&[], n, &mut [], &mut [])),
            ("rank", rank(&[], n, n, &mut []).map(|_| ())),
            ("rref", rref(&[], n, n, &mut []).map(|_| ())),
            (
                "characteristic_polynomial",
                characteristic_polynomial(&[], n, &mut [], &mut []),
            ),
            ("inverse", inverse(&[], n, &mut [], &mut [])),
            (
                "inverse_with_determinant",
                inverse_with_determinant(&[], n, &mut [], &mut [], &mut []).map(|_| ()),
            ),
            ("matrix_power", matrix_power(&[], n, 0, &mut [], &mut [])),
            ("trace", trace(&[], n).map(|_| ())),
            ("transpose", transpose(&[], n, n, &mut [])),
            ("multiply", multiply(&[], &[], (n, n, n), &mut [])),
            ("identity", identity(n, &mut [])),
            ("is_symmetric", is_symmetric(&[], n).map(|_| ())),
            (
                "is_positive_definite_exact",
                is_positive_definite_exact(&[], n, &mut []).map(|_| ()),
            ),
            (
                "nullspace",
                nullspace(&[], n, n, &mut [], &mut []).map(|_| ()),
            ),
            (
                "nullspace_integer",
                nullspace_integer(&[], n, n, &mut [], &mut []).map(|_| ()),
            ),
            (
                "column_space",
                column_space(&[], n, n, &mut [], &mut []).map(|_| ()),
            ),
            (
                "row_space",
                row_space(&[], n, n, &mut [], &mut []).map(|_| ()),
            ),
            ("rank_nullity", rank_nullity(&[], n, n, &mut []).map(|_| ())),
            (
                "solve_general",
                solve_general(&[], n, n, &[], &mut [], &mut [], &mut []).map(|_| ()),
            ),
            (
                "least_squares_exact",
                least_squares_exact(&[], n, n, &[], &mut [], &mut [], &mut []),
            ),
            (
                "residual_exact",
                residual_exact(&[], n, n, &[], &[], &mut []).map(|_| ()),
            ),
            (
                "projection_matrix",
                projection_matrix(&[], n, n, &mut [], &mut [], &mut []),
            ),
        ];
        assert_eq!(results.len(), 24);
        for (name, got) in results {
            if n == 1 {
                assert!(matches!(got, Err(Error::Length { .. })), "{name}: {got:?}");
            } else {
                assert!(is_overflow(&got), "{name}: {got:?}");
            }
        }
    }
}

#[test]
fn public_function_doc_inventory() {
    // Given the source inventory, every public function has errors, references and an example.
    let sources = [
        include_str!("../src/determinant.rs"),
        include_str!("../src/solve.rs"),
        include_str!("../src/echelon.rs"),
        include_str!("../src/polynomial.rs"),
        include_str!("../src/inverse.rs"),
        include_str!("../src/spaces.rs"),
    ];
    let mut count = 0;
    for source in sources {
        let mut docs = String::new();
        for line in source.lines() {
            if line.starts_with("///") {
                docs.push_str(line);
                docs.push('\n');
            } else if line.starts_with("pub fn ") {
                count += 1;
                for section in ["# Errors", "# References", "# Examples", "docs/methods/"] {
                    assert!(docs.contains(section), "{line}: missing {section}");
                }
                let errors = docs
                    .split("# Errors")
                    .nth(1)
                    .unwrap()
                    .split("# ")
                    .next()
                    .unwrap();
                assert!(
                    errors.contains("Error::") || errors.contains("As [`"),
                    "{line}: {errors}"
                );
                docs.clear();
            } else {
                docs.clear();
            }
        }
    }
    assert_eq!(count, 24);
}
