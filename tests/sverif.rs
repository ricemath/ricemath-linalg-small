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
use ricemath_linalg_small::spaces::{
    GeneralSolution, column_space, least_squares_exact, nullspace, nullspace_integer,
    projection_matrix, residual_exact, row_space, solve_general,
};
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
    let found = fresh(function);
    assert!(found.len() > 20, "too few fresh rows for {function}");
    found
}

/// The rows of the fresh points file, for one function, with no count rule.
fn fresh(function: &str) -> Vec<Point> {
    FRESH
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
        .collect()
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
    // The change log is a joined file: its text comes from `tools/parts.py` at run time.
    let shown = std::process::Command::new("python3")
        .args(["-I", "tools/parts.py", "--show", "CHANGELOG.md"])
        .current_dir(env!("CARGO_MANIFEST_DIR"))
        .output();
    let Some(text) = shown
        .ok()
        .filter(|out| out.status.success())
        .map(|out| String::from_utf8_lossy(&out.stdout).into_owned())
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

#[test]
fn d5_error_fields_match_the_documented_mapping_and_write_is_unreachable() {
    // D5.14/D5.17: each reachable error keeps its variant and public fields; `Error::Write` is
    // reserved: no public function returns it, so no fresh point may produce it.
    let mut seen = [false; 3];
    for p in points("solve") {
        let n = p.rows;
        let mut out = vec![0_i128; n];
        let got = solve(&p.a, n, &p.b, &mut vec![0; n * (n + 1)], &mut out);
        match got {
            Ok(_) => {}
            Err(Error::Singular) => {
                assert_eq!(p.error, "singular");
                assert_eq!(got.unwrap_err().to_string(), "a: the matrix is singular");
                seen[0] = true;
            }
            Err(Error::Overflow { function }) => {
                assert_eq!(function, "solve");
                seen[1] = true;
            }
            Err(other) => panic!("unexpected {other:?}"),
        }
    }
    for p in points("determinant") {
        let n = p.rows;
        if let Err(e) = determinant(&p.a, n, &mut vec![0; n * n]) {
            assert!(
                matches!(
                    e,
                    Error::Overflow {
                        function: "determinant"
                    }
                ),
                "{e:?}"
            );
            assert_eq!(e.to_string(), "determinant: the value does not fit");
            seen[2] = true;
        }
    }
    assert!(seen[0] && seen[2], "{seen:?}");
    let short = determinant(&[1, 2, 3], 2, &mut [0; 4]);
    assert!(matches!(
        short,
        Err(Error::Length {
            name: "a",
            expected: 4,
            found: 3
        })
    ));
}

const Z: Fraction = Fraction::ZERO;

/// The fractions of a list with commas.
fn fractions(text: &str) -> Vec<Fraction> {
    text.split(',')
        .filter(|t| !t.is_empty())
        .map(ratio)
        .collect()
}

/// The matrix times a vector of integers, exactly.
fn apply(a: &[i64], rows: usize, columns: usize, x: &[Fraction]) -> Vec<Fraction> {
    (0..rows)
        .map(|i| {
            let mut s = Z;
            for (j, &xj) in x.iter().enumerate().take(columns) {
                s = fadd(s, fmul(whole(a[i * columns + j]), xj));
            }
            s
        })
        .collect()
}

/// The exact sum of two fractions (small values only in these tests).
fn fadd(a: Fraction, b: Fraction) -> Fraction {
    Fraction::new(
        a.numer() * b.denom() + b.numer() * a.denom(),
        a.denom() * b.denom(),
    )
    .unwrap()
}

/// The exact product of two fractions (small values only in these tests).
fn fmul(a: Fraction, b: Fraction) -> Fraction {
    Fraction::new(a.numer() * b.numer(), a.denom() * b.denom()).unwrap()
}

/// An integer as a fraction.
fn whole(x: i64) -> Fraction {
    Fraction::new(i128::from(x), 1).unwrap()
}

fn gcd(a: i128, b: i128) -> i128 {
    if b == 0 { a.abs() } else { gcd(b, a % b) }
}

#[test]
fn fresh_spaces_points_agree_with_the_oracle() {
    // D2.14, D2.16, D2.17, D2.18, D2.19, D4.5, D4.9, D4.11-D4.16
    for p in fresh("sv_colspace") {
        let (r, c) = (p.rows, p.columns);
        let mut out = vec![0_i64; r * c];
        let rank_ = column_space(&p.a, r, c, &mut vec![Z; r * c], &mut out).unwrap();
        assert_eq!(
            out[..rank_ * r],
            common::list::<i64>(p.value)[..],
            "{:?}",
            p.a
        );
    }
}

#[test]
fn fresh_row_space_points_agree_with_the_oracle() {
    // D2.14-D2.19, D4.5, D4.9, D4.11-D4.16
    for p in fresh("sv_rowspace") {
        let (r, c) = (p.rows, p.columns);
        let mut out = vec![Z; r * c];
        let rank_ = row_space(&p.a, r, c, &mut vec![Z; r * c], &mut out).unwrap();
        assert_eq!(out[..rank_ * c], fractions(p.value)[..], "{:?}", p.a);
    }
}

#[test]
fn fresh_null_space_points_agree_with_the_oracle() {
    // D2.14-D2.19, D4.5, D4.9, D4.11-D4.16
    for p in fresh("sv_nullspace") {
        let (r, c) = (p.rows, p.columns);
        let mut out = vec![0_i128; c * c];
        let nullity = nullspace_integer(&p.a, r, c, &mut vec![Z; r * c], &mut out).unwrap();
        assert_eq!(
            out[..nullity * c],
            common::list::<i128>(p.value)[..],
            "{:?}",
            p.a
        );
        let mut rat = vec![Z; c * c];
        assert_eq!(
            nullspace(&p.a, r, c, &mut vec![Z; r * c], &mut rat),
            Ok(nullity)
        );
        for v in out[..nullity * c].chunks(c) {
            // D4.5: primitive, and A v = 0 (D4.13).
            assert_eq!(v.iter().fold(0, |g, &x| gcd(g, x)), 1, "{:?}", p.a);
            let x: Vec<Fraction> = v.iter().map(|&q| Fraction::new(q, 1).unwrap()).collect();
            assert!(apply(&p.a, r, c, &x).iter().all(|&q| q == Z));
        }
        let (rk, nl) =
            ricemath_linalg_small::spaces::rank_nullity(&p.a, r, c, &mut vec![0; r * c]).unwrap();
        assert_eq!((rk + nl, nl), (c, nullity));
    }
}

#[test]
fn fresh_general_solution_points_agree_with_the_oracle() {
    // D2.14-D2.19, D4.5, D4.9, D4.11-D4.16
    for p in fresh("sv_general") {
        let (r, c) = (p.rows, p.columns);
        let (mut part, mut basis) = (vec![Z; c], vec![Z; c * c]);
        let got = solve_general(
            &p.a,
            r,
            c,
            &p.b,
            &mut vec![Z; r * (c + 1)],
            &mut part,
            &mut basis,
        );
        if p.error == "inconsistent" {
            assert_eq!(got, Ok(GeneralSolution::Inconsistent), "{:?}", p.a);
            continue;
        }
        let (want_part, want_basis) = p.value.split_once('|').unwrap();
        let nullity = common::list::<i128>(want_basis).len() / c;
        assert_eq!(got, Ok(GeneralSolution::Solution { nullity }), "{:?}", p.a);
        assert_eq!(part, fractions(want_part), "{:?}", p.a);
        let b: Vec<Fraction> =
            p.b.iter()
                .map(|&q| Fraction::new(i128::from(q), 1).unwrap())
                .collect();
        assert_eq!(apply(&p.a, r, c, &part), b);
        for v in basis[..nullity * c].chunks(c) {
            assert!(apply(&p.a, r, c, v).iter().all(|&q| q == Z));
        }
    }
}

#[test]
fn fresh_least_squares_points_agree_with_the_oracle() {
    // D2.14-D2.19, D4.5, D4.9, D4.11-D4.16
    for p in fresh("sv_lsq") {
        let (r, c) = (p.rows, p.columns);
        let (mut gram, mut work, mut x) = (vec![0; c * c + c], vec![0; c * (c + 2)], vec![Z; c]);
        let got = least_squares_exact(&p.a, r, c, &p.b, &mut gram, &mut work, &mut x);
        if !p.error.is_empty() {
            assert_eq!(got, Err(Error::RankDeficient), "{:?}", p.a);
            continue;
        }
        assert_eq!(got, Ok(()));
        let parts: Vec<&str> = p.value.split('|').collect();
        assert_eq!(x, fractions(parts[0]), "{:?}", p.a);
        let mut res = vec![Z; r];
        let norm = residual_exact(&p.a, r, c, &p.b, &x, &mut res).unwrap();
        assert_eq!(res, fractions(parts[1]));
        assert_eq!(norm, ratio(parts[2]));
        // D4.11: A' r = 0, and another x does not give a smaller norm.
        for j in 0..c {
            let mut s = Z;
            for (i, &ri) in res.iter().enumerate() {
                s = fadd(s, fmul(whole(p.a[i * c + j]), ri));
            }
            assert_eq!(s, Z, "{:?}", p.a);
        }
        for k in 0..c {
            let mut other = x.clone();
            other[k] = fadd(other[k], Fraction::new(1, 3).unwrap());
            let n2 = residual_exact(&p.a, r, c, &p.b, &other, &mut res).unwrap();
            assert!(n2 > norm, "{:?}", p.a);
        }
    }
}

#[test]
fn fresh_projection_points_agree_with_the_oracle() {
    // D2.14-D2.19, D4.5, D4.9, D4.11-D4.16
    for p in fresh("sv_proj") {
        let (r, c) = (p.rows, p.columns);
        let (mut gram, mut work, mut out) =
            (vec![0; c * c], vec![Z; 3 * c * c + r * c], vec![Z; r * r]);
        let got = projection_matrix(&p.a, r, c, &mut gram, &mut work, &mut out);
        if !p.error.is_empty() {
            assert_eq!(got, Err(Error::RankDeficient), "{:?}", p.a);
            continue;
        }
        assert_eq!(got, Ok(()));
        assert_eq!(out, fractions(p.value), "{:?}", p.a);
        // D4.12: symmetric, idempotent, and P A = A.
        for i in 0..r {
            for j in 0..r {
                assert_eq!(out[i * r + j], out[j * r + i]);
                let mut s = Z;
                for k in 0..r {
                    s = fadd(s, fmul(out[i * r + k], out[k * r + j]));
                }
                assert_eq!(s, out[i * r + j]);
            }
            for j in 0..c {
                let mut s = Z;
                for k in 0..r {
                    s = fadd(s, fmul(out[i * r + k], whole(p.a[k * c + j])));
                }
                assert_eq!(s, Fraction::new(i128::from(p.a[i * c + j]), 1).unwrap());
            }
        }
    }
}

#[test]
fn matrix_powers_zero_to_twelve_match_the_oracle() {
    // D2.10, D4.8, D4.16: A^e for e 0..12, A^-1 singular, A^-2 equals inverse squared.
    let rows = fresh("sv_power");
    assert!(rows.len() > 100);
    for p in rows {
        let n = p.rows;
        let mut out = vec![Z; n * n];
        let got = matrix_power(&p.a, n, p.b[0], &mut vec![Z; 5 * n * n], &mut out);
        if p.error == "singular" {
            assert_eq!(got, Err(Error::Singular), "{:?}", p.a);
        } else {
            assert_eq!(got, Ok(()), "{:?} {:?}", p.a, p.b);
            assert_eq!(out, fractions(p.value), "{:?} {:?}", p.a, p.b);
        }
    }
}

/// Small square matrices of size 1 to 7, some singular.
fn samples() -> Vec<(usize, Vec<i64>)> {
    let mut state = 77_u64;
    let mut all = Vec::new();
    for n in 1..=7_usize {
        for round in 0..6 {
            let mut a = matrix(&mut state, n);
            if round % 3 == 2 && n > 1 {
                let (first, last) = (a[..n].to_vec(), n * (n - 1));
                a[last..].copy_from_slice(&first);
            }
            all.push((n, a));
        }
    }
    all
}

/// The integer powers 0 to 12 of a matrix.
fn integer_powers(a: &[i64], n: usize) -> Vec<Vec<i128>> {
    let wide: Vec<i128> = a.iter().map(|&x| i128::from(x)).collect();
    let mut powers = vec![vec![0_i128; n * n]; 13];
    for i in 0..n {
        powers[0][i * n + i] = 1;
    }
    for e in 1..13 {
        powers[e] = mul(&powers[e - 1], &wide, n);
    }
    powers
}

/// The scaled integer rows of a reduced matrix.
fn scale_rows(red: &[Fraction], c: usize) -> Vec<i64> {
    let mut scaled = Vec::new();
    for row in red.chunks(c) {
        let l = row
            .iter()
            .fold(1_i128, |l, q| l / gcd(l, q.denom()) * q.denom());
        scaled.extend(
            row.iter()
                .map(|q| i64::try_from(q.numer() * (l / q.denom())).unwrap()),
        );
    }
    scaled
}

#[test]
fn power_addition_holds_for_sizes_one_to_seven() {
    // D2.10, D4.16: A^e A^f = A^(e+f) for e + f <= 12, singular matrices included.
    for (n, a) in samples() {
        let powers = integer_powers(&a, n);
        let pw = |e: usize| {
            let mut o = vec![Z; n * n];
            let p = i64::try_from(e).unwrap();
            matrix_power(&a, n, p, &mut vec![Z; 5 * n * n], &mut o).map(|()| o)
        };
        for (e, f) in [(0_usize, 0_usize), (1, 11), (3, 4), (6, 6), (5, 7)] {
            if let (Ok(x), Ok(y), Ok(z)) = (pw(e), pw(f), pw(e + f)) {
                let ints = |v: &[Fraction]| -> Vec<i128> { v.iter().map(|q| q.numer()).collect() };
                assert_eq!(ints(&z), powers[e + f], "n {n} {a:?}");
                assert_eq!(mul(&ints(&x), &ints(&y), n), powers[e + f]);
            }
        }
    }
}

#[test]
fn cayley_hamilton_holds_for_sizes_one_to_seven() {
    // D4.3: sum c_k A^(n-k) = 0.
    for (n, a) in samples() {
        let powers = integer_powers(&a, n);
        let mut c = vec![0_i128; n + 1];
        characteristic_polynomial(&a, n, &mut vec![0; 2 * n * n], &mut c).unwrap();
        let mut s = vec![0_i128; n * n];
        for (k, &ck) in c.iter().enumerate() {
            for (t, q) in s.iter_mut().zip(&powers[n - k]) {
                *t += ck * q;
            }
        }
        assert!(s.iter().all(|&x| x == 0), "n {n} {a:?}");
    }
}

#[test]
fn rref_is_idempotent_for_square_samples() {
    // D4.10: scale each row to integers and reduce again.
    for (n, a) in samples() {
        let mut red = vec![Z; n * n];
        let rk = rref(&a, n, n, &mut red).unwrap();
        let mut again = vec![Z; n * n];
        assert_eq!(rref(&scale_rows(&red, n), n, n, &mut again), Ok(rk));
        assert_eq!(again, red, "n {n} {a:?}");
    }
}

#[test]
fn inverse_round_trip_and_singular_cases() {
    // D4.8: A times its inverse is I; Singular exactly when the determinant is 0.
    for (n, a) in samples() {
        let wide: Vec<i128> = a.iter().map(|&x| i128::from(x)).collect();
        let d = determinant(&a, n, &mut vec![0; n * n]).unwrap();
        let mut inv = vec![Z; n * n];
        let got = inverse(&a, n, &mut vec![Z; 2 * n * n], &mut inv);
        if d == 0 {
            assert_eq!(got, Err(Error::Singular));
            continue;
        }
        assert_eq!(got, Ok(()));
        let l = inv
            .iter()
            .fold(1_i128, |l, q| l / gcd(l, q.denom()) * q.denom());
        let scaled_inv: Vec<i128> = inv.iter().map(|q| q.numer() * (l / q.denom())).collect();
        let prod = mul(&wide, &scaled_inv, n);
        for i in 0..n {
            for j in 0..n {
                assert_eq!(prod[i * n + j], if i == j { l } else { 0 }, "n {n} {a:?}");
            }
        }
        let ints = scaled_inv
            .iter()
            .map(|&q| i64::try_from(q))
            .collect::<Result<Vec<_>, _>>();
        let mut back = vec![Z; n * n];
        if ints.is_ok_and(|b| inverse(&b, n, &mut vec![Z; 2 * n * n], &mut back).is_ok()) {
            for (q, &x) in back.iter().zip(&a) {
                assert_eq!(*q, Fraction::new(i128::from(x), l).unwrap());
            }
        }
    }
}

#[test]
fn rectangular_rref_idempotence_and_primitive_null_vectors() {
    // D4.3, D4.5, D4.10 on singular and rectangular shapes
    let mut state = 5_u64;
    for (r, c) in [
        (1, 6),
        (6, 1),
        (2, 7),
        (7, 2),
        (3, 5),
        (5, 3),
        (4, 4),
        (7, 7),
    ] {
        let a: Vec<i64> = (0..r * c).map(|_| next(&mut state)).collect();
        let mut red = vec![Z; r * c];
        let rk = rref(&a, r, c, &mut red).unwrap();
        let mut scaled = Vec::new();
        for row in red.chunks(c) {
            let l = row
                .iter()
                .fold(1_i128, |l, q| l / gcd(l, q.denom()) * q.denom());
            scaled.extend(
                row.iter()
                    .map(|q| i64::try_from(q.numer() * (l / q.denom())).unwrap()),
            );
        }
        let mut again = vec![Z; r * c];
        assert_eq!(rref(&scaled, r, c, &mut again), Ok(rk));
        assert_eq!(again, red);
        let mut out = vec![0_i128; c * c];
        let nullity = nullspace_integer(&a, r, c, &mut vec![Z; r * c], &mut out).unwrap();
        assert_eq!(nullity, c - rk);
        for v in out[..nullity * c].chunks(c) {
            assert_eq!(v.iter().fold(0, |g, &x| gcd(g, x)), 1);
        }
    }
}

#[test]
fn workspace_lengths_exact_pass_and_one_short_fails_with_the_name() {
    // D3.2 for inverse, matrix_power, solve_general, spaces, least squares, projection.
    let a = [2_i64, 1, 0, 1, 3, 1, 0, 1, 4];
    let (n, r, c) = (3_usize, 3_usize, 3_usize);
    let long = |name: &'static str, e: Result<(), Error>| match e {
        Err(Error::Length { name: got, .. }) => assert_eq!(got, name),
        other => panic!("{name}: {other:?}"),
    };
    assert_eq!(inverse(&a, n, &mut [Z; 18], &mut [Z; 9]), Ok(()));
    long("work", inverse(&a, n, &mut [Z; 17], &mut [Z; 9]));
    long("out", inverse(&a, n, &mut [Z; 18], &mut [Z; 8]));
    assert_eq!(matrix_power(&a, n, 3, &mut [Z; 45], &mut [Z; 9]), Ok(()));
    long("work", matrix_power(&a, n, 3, &mut [Z; 44], &mut [Z; 9]));
    long("out", matrix_power(&a, n, 3, &mut [Z; 45], &mut [Z; 8]));
    let b = [1_i64, 2, 3];
    let sg = |w: usize, p: usize, o: usize| {
        solve_general(
            &a,
            r,
            c,
            &b,
            &mut vec![Z; w],
            &mut vec![Z; p],
            &mut vec![Z; o],
        )
        .map(|_| ())
    };
    assert_eq!(sg(12, 3, 9), Ok(()));
    long("work", sg(11, 3, 9));
    long("particular", sg(12, 2, 9));
}

#[test]
fn workspace_lengths_for_spaces_functions() {
    // D3.2
    let sing = [1_i64, 2, 3, 2, 4, 6, 1, 1, 1];
    let sg2 = |o: usize| {
        solve_general(
            &sing,
            3,
            3,
            &[6, 12, 3],
            &mut [Z; 12],
            &mut [Z; 3],
            &mut vec![Z; o],
        )
    };
    assert!(matches!(
        sg2(3),
        Ok(GeneralSolution::Solution { nullity: 1 })
    ));
    assert!(matches!(sg2(2), Err(Error::Length { name: "out", .. })));
    let ns = |w: usize, o: usize| nullspace(&sing, 3, 3, &mut vec![Z; w], &mut vec![Z; o]);
    assert_eq!(ns(9, 3), Ok(1));
    assert!(matches!(ns(8, 3), Err(Error::Length { name: "work", .. })));
    assert!(matches!(ns(9, 2), Err(Error::Length { name: "out", .. })));
    let cs = |w: usize, o: usize| column_space(&sing, 3, 3, &mut vec![Z; w], &mut vec![0; o]);
    assert_eq!(cs(9, 6), Ok(2));
    assert!(matches!(cs(8, 6), Err(Error::Length { name: "work", .. })));
    assert!(matches!(cs(9, 5), Err(Error::Length { name: "out", .. })));
    let rs = |w: usize, o: usize| row_space(&sing, 3, 3, &mut vec![Z; w], &mut vec![Z; o]);
    assert_eq!(rs(9, 6), Ok(2));
    assert!(matches!(rs(8, 6), Err(Error::Length { name: "work", .. })));
    assert!(matches!(rs(9, 5), Err(Error::Length { name: "out", .. })));
}

#[test]
fn workspace_lengths_for_least_squares_and_projection() {
    // D3.2
    let a = [2_i64, 1, 0, 1, 3, 1, 0, 1, 4];
    let b = [1_i64, 2, 3];
    let ls = |g: usize, w: usize, o: usize| {
        least_squares_exact(
            &a,
            3,
            3,
            &b,
            &mut vec![0; g],
            &mut vec![0; w],
            &mut vec![Z; o],
        )
    };
    assert_eq!(ls(12, 15, 3), Ok(()));
    assert!(matches!(
        ls(11, 15, 3),
        Err(Error::Length { name: "gram", .. })
    ));
    assert!(matches!(
        ls(12, 14, 3),
        Err(Error::Length { name: "work", .. })
    ));
    assert!(matches!(
        ls(12, 15, 2),
        Err(Error::Length { name: "out", .. })
    ));
    let pm = |g: usize, w: usize, o: usize| {
        projection_matrix(&a, 3, 3, &mut vec![0; g], &mut vec![Z; w], &mut vec![Z; o])
    };
    assert_eq!(pm(9, 36, 9), Ok(()));
    assert!(matches!(
        pm(8, 36, 9),
        Err(Error::Length { name: "gram", .. })
    ));
    assert!(matches!(
        pm(9, 35, 9),
        Err(Error::Length { name: "work", .. })
    ));
    assert!(matches!(
        pm(9, 36, 8),
        Err(Error::Length { name: "out", .. })
    ));
    let mut res = [Z; 3];
    assert!(residual_exact(&a, 3, 3, &b, &[Z; 3], &mut res).is_ok());
    assert!(matches!(
        residual_exact(&a, 3, 3, &b, &[Z; 3], &mut [Z; 2]),
        Err(Error::Length { name: "out", .. })
    ));
}

#[test]
fn spaces_functions_reject_empty_shapes() {
    // D3.7: empty matrices give InvalidInput in every spaces function.
    let e =
        |r: Result<usize, Error>| assert!(matches!(r, Err(Error::InvalidInput { .. })), "{r:?}");
    e(nullspace(&[], 0, 3, &mut [], &mut []));
    e(nullspace(&[], 3, 0, &mut [], &mut []));
    e(nullspace_integer(&[], 0, 3, &mut [], &mut []));
    e(column_space(&[], 0, 3, &mut [], &mut []));
    e(row_space(&[], 3, 0, &mut [], &mut []));
    e(solve_general(&[], 0, 2, &[], &mut [], &mut [], &mut []).map(|_| 0));
    let r = least_squares_exact(&[], 0, 2, &[], &mut [], &mut [], &mut []);
    assert!(matches!(r, Err(Error::InvalidInput { .. })));
    let r = projection_matrix(&[], 2, 0, &mut [], &mut [], &mut []);
    assert!(matches!(r, Err(Error::InvalidInput { .. })));
}

#[test]
fn determinant_exactly_i128_max_and_one_beyond() {
    // D3.15: i128::MAX = 2^127 - 1 is a different value from 2^126.
    assert_ne!(i128::MAX, 1_i128 << 126);
    let rows = fresh("sv_det_edge");
    assert_eq!(rows.len(), 2);
    for p in rows {
        let got = determinant(&p.a, 3, &mut [0; 9]);
        if p.error == "overflow" {
            assert!(is_overflow(&got), "{got:?}");
        } else {
            assert_eq!(p.value.parse::<i128>().unwrap(), i128::MAX);
            assert_eq!(got, Ok(i128::MAX));
        }
    }
}

#[test]
fn d5_all_five_reachable_variants_map_in_rust_c_and_go() {
    // D5.3/D5.6/D5.17: each reachable variant keeps its fields, text, C code and Go name.
    let root = env!("CARGO_MANIFEST_DIR");
    let invalid = Error::InvalidInput {
        name: "n",
        reason: "r",
    };
    assert_eq!(invalid.to_string(), "n: r");
    let length = determinant(&[1, 2, 3], 2, &mut [0; 4]).unwrap_err();
    assert_eq!(length.to_string(), "a: length 3, expected 4");
    let overflow = Error::Overflow { function: "f" };
    assert_eq!(overflow.to_string(), "f: the value does not fit");
    let singular = solve(&[0; 4], 2, &[1, 2], &mut [0; 6], &mut [0; 2]).unwrap_err();
    assert_eq!(singular, Error::Singular);
    assert_eq!(singular.to_string(), "a: the matrix is singular");
    assert_eq!(
        Error::RankDeficient.to_string(),
        "a: the matrix does not have full column rank"
    );
    // The C mapping: input 1, length 2, overflow 3; singular and rank deficient are input (1).
    if let Ok(c) = std::fs::read_to_string(format!("{root}/capi/src/lib.rs")) {
        for line in [
            "Error::InvalidInput { name, reason } => Self(1, name, reason)",
            "Error::Length { name, .. } => Self(2, name, \"wrong length\")",
            "Error::Overflow { function } => Self(3, function, \"the value does not fit\")",
            "Error::Singular => Self(1, \"a\", \"the matrix is singular\")",
            "Error::RankDeficient => Self(1, \"a\", \"the matrix has no full column rank\")",
        ] {
            assert!(c.contains(line), "{line}");
        }
    }
    // The Go names.
    if let Ok(g) = std::fs::read_to_string(format!("{root}/go/errors.go")) {
        for name in [
            "ErrInvalidInput",
            "ErrLength",
            "ErrOverflow",
            "ErrSingular",
            "ErrWrite",
        ] {
            assert!(g.contains(name), "{name}");
        }
    }
    // Write is reserved: no source line of src/ builds it outside error.rs.
    for f in [
        "determinant",
        "inverse",
        "polynomial",
        "solve",
        "spaces",
        "lib",
    ] {
        if let Ok(t) = std::fs::read_to_string(format!("{root}/src/{f}.rs")) {
            assert!(!t.contains("Error::Write"), "{f}");
        }
    }
}

#[test]
fn multiply_and_identity_fresh_points() {
    // D2.11: products of non-square shapes and identities equal the generated oracle values.
    use ricemath_linalg_small::inverse::identity;
    let rows = fresh("sv_multiply");
    assert!(rows.len() >= 14);
    for p in rows {
        let (r, c) = (p.rows, p.columns);
        let k = p.a.len() / r;
        let mut out = vec![0_i128; r * c];
        assert_eq!(multiply(&p.a, &p.b, (r, k, c), &mut out), Ok(()));
        assert_eq!(out, common::list::<i128>(p.value), "{:?}", p.a);
    }
    let ids = fresh("sv_identity");
    assert_eq!(ids.len(), 7);
    for p in ids {
        let mut out = vec![9_i64; p.rows * p.rows];
        assert_eq!(identity(p.rows, &mut out), Ok(()));
        assert_eq!(out, common::list::<i64>(p.value));
        // multiplying by the identity gives the matrix back (D4.13).
        let a: Vec<i64> = (0..p.rows * p.rows)
            .map(|i| i64::try_from(i).unwrap() - 5)
            .collect();
        let mut prod = vec![0_i128; a.len()];
        assert_eq!(
            multiply(&a, &out, (p.rows, p.rows, p.rows), &mut prod),
            Ok(())
        );
        assert_eq!(prod, a.iter().map(|&x| i128::from(x)).collect::<Vec<_>>());
    }
}

#[test]
fn transpose_twice_and_trace_of_products_for_sizes_one_to_seven() {
    // D4.13: transpose(transpose(A)) = A and trace(A B) = trace(B A).
    use ricemath_linalg_small::inverse::{trace, transpose};
    let mut state = 31_u64;
    for n in 1..=7_usize {
        for _ in 0..4 {
            let (a, b) = (matrix(&mut state, n), matrix(&mut state, n));
            let (mut t, mut tt) = (vec![0; n * n], vec![0; n * n]);
            assert_eq!(transpose(&a, n, n, &mut t), Ok(()));
            assert_eq!(transpose(&t, n, n, &mut tt), Ok(()));
            assert_eq!(tt, a);
            let (mut ab, mut ba) = (vec![0_i128; n * n], vec![0_i128; n * n]);
            assert_eq!(multiply(&a, &b, (n, n, n), &mut ab), Ok(()));
            assert_eq!(multiply(&b, &a, (n, n, n), &mut ba), Ok(()));
            let tr = |m: &[i128]| (0..n).map(|i| m[i * n + i]).sum::<i128>();
            assert_eq!(tr(&ab), tr(&ba));
            assert_eq!(
                trace(&a, n),
                Ok((0..n).map(|i| i128::from(a[i * n + i])).sum())
            );
        }
    }
}

#[test]
fn inverse_of_inverse_and_determinant_properties_up_to_size_seven() {
    // D3.2, D4.8: inverse of the inverse, inverse of the transpose, det(A B) = det A det B.
    let mut state = 4242_u64;
    let mut checked = [0_usize; 8];
    for n in 1..=7_usize {
        for _ in 0..10 {
            let (a, b) = (matrix(&mut state, n), matrix(&mut state, n));
            let mut work = vec![0_i128; n * n];
            let (da, db) = (
                determinant(&a, n, &mut work).unwrap(),
                determinant(&b, n, &mut work).unwrap(),
            );
            let wa: Vec<i128> = a.iter().map(|&x| i128::from(x)).collect();
            let wb: Vec<i128> = b.iter().map(|&x| i128::from(x)).collect();
            let ab = mul(&wa, &wb, n);
            if let Ok(small) = ab
                .iter()
                .map(|&x| i64::try_from(x))
                .collect::<Result<Vec<_>, _>>()
            {
                assert_eq!(determinant(&small, n, &mut work), Ok(da * db), "n {n}");
            }
            if da == 0 {
                continue;
            }
            let mut inv = vec![Z; n * n];
            assert_eq!(inverse(&a, n, &mut vec![Z; 2 * n * n], &mut inv), Ok(()));
            // inverse of A' is the transpose of the inverse of A.
            let mut at = vec![0; n * n];
            for i in 0..n {
                for j in 0..n {
                    at[i * n + j] = a[j * n + i];
                }
            }
            let mut inv_t = vec![Z; n * n];
            assert_eq!(inverse(&at, n, &mut vec![Z; 2 * n * n], &mut inv_t), Ok(()));
            for i in 0..n {
                for j in 0..n {
                    assert_eq!(inv_t[i * n + j], inv[j * n + i], "n {n} {a:?}");
                }
            }
            // inverse of (d A^-1) is A / d when d A^-1 is an integer matrix (adjugate).
            let mut adj = vec![0_i128; n * n];
            adjugate(&a, n, &mut vec![0; n * n * n], &mut adj).unwrap();
            if let Ok(ints) = adj
                .iter()
                .map(|&x| i64::try_from(x))
                .collect::<Result<Vec<_>, _>>()
            {
                let mut back = vec![Z; n * n];
                assert_eq!(
                    inverse(&ints, n, &mut vec![Z; 2 * n * n], &mut back),
                    Ok(())
                );
                for (q, &x) in back.iter().zip(&a) {
                    assert_eq!(*q, Fraction::new(i128::from(x), da).unwrap(), "n {n}");
                }
                // det(adj A) = det(A)^(n-1).
                let want = (0..n - 1).try_fold(1_i128, |p, _| p.checked_mul(da));
                if let Some(w) = want {
                    assert_eq!(determinant(&ints, n, &mut work), Ok(w), "n {n}");
                }
                checked[n] += 1;
            }
        }
    }
    assert!(checked[1..].iter().all(|&c| c > 0), "{checked:?}");
}

#[test]
fn short_buffers_for_inverse_power_and_general_solution_up_to_size_seven() {
    // D3.2, D3.7: the named Length error for one item short; the exact length passes.
    let long = |name: &str, e: Result<(), Error>| match e {
        Err(Error::Length { name: got, .. }) => assert_eq!(got, name),
        other => panic!("{name}: {other:?}"),
    };
    for n in 1..=7_usize {
        let a: Vec<i64> = (0..n * n)
            .map(|i| i64::from(i / n == i % n) * 2 + i64::from(i / n + 1 == i % n))
            .collect();
        let m = n * n;
        assert_eq!(inverse(&a, n, &mut vec![Z; 2 * m], &mut vec![Z; m]), Ok(()));
        long(
            "work",
            inverse(&a, n, &mut vec![Z; 2 * m - 1], &mut vec![Z; m]),
        );
        long(
            "out",
            inverse(&a, n, &mut vec![Z; 2 * m], &mut vec![Z; m - 1]),
        );
        let mp = |w: usize, o: usize| matrix_power(&a, n, 2, &mut vec![Z; w], &mut vec![Z; o]);
        assert_eq!(mp(5 * m, m), Ok(()));
        long("work", mp(5 * m - 1, m));
        long("out", mp(5 * m, m - 1));
        let b: Vec<i64> = (0..n).map(|i| i64::try_from(i).unwrap() + 1).collect();
        let sg = |w: usize, p: usize, o: usize| {
            solve_general(
                &a,
                n,
                n,
                &b,
                &mut vec![Z; w],
                &mut vec![Z; p],
                &mut vec![Z; o],
            )
            .map(|_| ())
        };
        assert_eq!(sg(n * (n + 1), n, m), Ok(()));
        long("work", sg(n * (n + 1) - 1, n, m));
        long("particular", sg(n * (n + 1), n - 1, m));
        // The basis is empty for a full-rank matrix, so a short out still passes here.
        assert_eq!(sg(n * (n + 1), n, 0), Ok(()));
    }
    // A zero n gives InvalidInput.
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
fn positive_definite_gram_matrices_and_non_positive_diagonals() {
    // D4.14: B' B is positive definite for full column rank B; a diagonal entry <= 0 gives false.
    use ricemath_linalg_small::inverse::{is_positive_definite_exact, transpose};
    let mut state = 909_u64;
    let mut seen = 0;
    for n in 1..=5_usize {
        for rows in [n, n + 2] {
            for _ in 0..6 {
                let b: Vec<i64> = (0..rows * n).map(|_| next(&mut state)).collect();
                if rank(&b, rows, n, &mut vec![0; rows * n]) != Ok(n) {
                    continue;
                }
                let mut bt = vec![0; rows * n];
                transpose(&b, rows, n, &mut bt).unwrap();
                let mut g = vec![0_i128; n * n];
                multiply(&bt, &b, (n, rows, n), &mut g).unwrap();
                let g: Vec<i64> = g.iter().map(|&x| i64::try_from(x).unwrap()).collect();
                let pd = |m: &[i64]| is_positive_definite_exact(m, n, &mut vec![Z; n * n]);
                assert_eq!(pd(&g), Ok(true), "{b:?}");
                for k in 0..n {
                    let mut h = g.clone();
                    h[k * n + k] = 0;
                    assert_eq!(pd(&h), Ok(false));
                    h[k * n + k] = -1;
                    assert_eq!(pd(&h), Ok(false));
                }
                seen += 1;
            }
        }
    }
    assert!(seen > 10);
}

#[test]
fn column_row_spaces_and_general_solution_properties_up_to_size_seven() {
    // D4.15, D4.16: column space vectors are columns of A; A x0 = b; A times each basis vector is 0.
    let mut state = 606_u64;
    for (r, c) in [
        (1, 7),
        (7, 1),
        (3, 5),
        (5, 3),
        (4, 4),
        (6, 7),
        (7, 7),
        (2, 2),
    ] {
        for round in 0..4 {
            let mut a: Vec<i64> = (0..r * c).map(|_| next(&mut state)).collect();
            if round % 2 == 1 && r > 1 {
                let first = a[..c].to_vec();
                a[(r - 1) * c..].copy_from_slice(&first);
            }
            let mut rk_work = vec![0; r * c];
            let rk = rank(&a, r, c, &mut rk_work).unwrap();
            let mut cols = vec![0_i64; r * c];
            assert_eq!(
                column_space(&a, r, c, &mut vec![Z; r * c], &mut cols),
                Ok(rk)
            );
            for v in cols[..rk * r].chunks(r) {
                assert!(
                    (0..c).any(|j| (0..r).all(|i| a[i * c + j] == v[i])),
                    "{a:?}"
                );
            }
            let mut rows_out = vec![Z; r * c];
            assert_eq!(
                row_space(&a, r, c, &mut vec![Z; r * c], &mut rows_out),
                Ok(rk)
            );
            assert!(
                rows_out[..rk * c]
                    .chunks(c)
                    .all(|row| row.iter().any(|&q| q != Z))
            );
            // b = A x0 is consistent; b with a bumped entry may be inconsistent.
            let x0: Vec<i64> = (0..c).map(|_| next(&mut state)).collect();
            let b: Vec<i64> = (0..r)
                .map(|i| (0..c).map(|j| a[i * c + j] * x0[j]).sum())
                .collect();
            let (mut part, mut basis) = (vec![Z; c], vec![Z; c * c]);
            let got = solve_general(
                &a,
                r,
                c,
                &b,
                &mut vec![Z; r * (c + 1)],
                &mut part,
                &mut basis,
            );
            assert_eq!(
                got,
                Ok(GeneralSolution::Solution { nullity: c - rk }),
                "{a:?}"
            );
            let bf: Vec<Fraction> = b.iter().map(|&q| whole(q)).collect();
            assert_eq!(apply(&a, r, c, &part), bf, "{a:?}");
            for v in basis[..(c - rk) * c].chunks(c) {
                assert!(apply(&a, r, c, v).iter().all(|&q| q == Z));
            }
        }
    }
}
