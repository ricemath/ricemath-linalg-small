//! The exact input numbers and the tool that checks number-form lists.

use ricemath_linalg_small::{ExactNumber, Fraction};

#[test]
fn an_integer_that_f64_cannot_hold_is_refused() {
    let limit = 9_007_199_254_740_992_i64;
    assert_eq!(limit.to_f64(), Some(9_007_199_254_740_992.0));
    assert_eq!(9_007_199_254_740_993_i64.to_f64(), None);
    assert_eq!(u64::MAX.to_f64(), None);
    assert_eq!(i32::MIN.to_f64(), Some(-2_147_483_648.0));
    assert_eq!(7_u32.to_f64(), Some(7.0));
    assert_eq!(
        (1, 3).to_f64(),
        Fraction::new(1, 3).and_then(Fraction::to_float::<f64>)
    );
    assert_eq!((1, 0).to_f64(), None);
}

#[test]
fn the_complete_check_accepts_the_repository_lists() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("tools").is_dir() {
        eprintln!("number_forms: tools/ is not in this package; check is unavailable");
        return;
    }
    let output = std::process::Command::new("python3")
        .current_dir(root)
        .args(["-I", "tools/gen_number_forms.py", "--check", "--complete"])
        .output()
        .expect("python3 runs");
    let text = format!(
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
    assert!(output.status.success(), "{text}");
    assert!(
        text.contains("number forms: ok, 6 modules; without a list: none"),
        "{text}"
    );
}
