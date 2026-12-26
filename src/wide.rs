//! Exact 256-bit intermediate arithmetic for the fraction-free elimination steps.

/// The 256-bit product of two 128-bit magnitudes as `(high, low)`.
fn mul_wide(a: u128, b: u128) -> (u128, u128) {
    let mask = u128::from(u64::MAX);
    let (a1, a0) = (a >> 64, a & mask);
    let (b1, b0) = (b >> 64, b & mask);
    let p00 = a0.wrapping_mul(b0);
    let p01 = a0.wrapping_mul(b1);
    let p10 = a1.wrapping_mul(b0);
    let p11 = a1.wrapping_mul(b1);
    let mid = (p00 >> 64)
        .wrapping_add(p01 & mask)
        .wrapping_add(p10 & mask);
    let low = (p00 & mask) | (mid << 64);
    let high = p11
        .wrapping_add(p01 >> 64)
        .wrapping_add(p10 >> 64)
        .wrapping_add(mid >> 64);
    (high, low)
}

/// A sign and a 256-bit magnitude.
#[derive(Clone, Copy)]
struct Wide {
    negative: bool,
    high: u128,
    low: u128,
}

/// The exact signed product of two `i128` values (below 2^254 in magnitude).
fn product(a: i128, b: i128) -> Wide {
    let (high, low) = mul_wide(a.unsigned_abs(), b.unsigned_abs());
    Wide {
        negative: (a < 0) != (b < 0),
        high,
        low,
    }
}

/// `a - b` for products; the result is below 2^255 in magnitude, so nothing is lost.
fn subtract(a: Wide, b: Wide) -> Wide {
    let b_negative = !b.negative;
    if a.negative == b_negative {
        let (low, carry) = a.low.overflowing_add(b.low);
        let high = a.high.wrapping_add(b.high).wrapping_add(u128::from(carry));
        return Wide {
            negative: a.negative,
            high,
            low,
        };
    }
    let a_bigger = (a.high, a.low) >= (b.high, b.low);
    let (big, small, negative) = if a_bigger {
        (a, b, a.negative)
    } else {
        (b, a, b_negative)
    };
    let (low, borrow) = big.low.overflowing_sub(small.low);
    let high = big
        .high
        .wrapping_sub(small.high)
        .wrapping_sub(u128::from(borrow));
    Wide {
        negative,
        high,
        low,
    }
}

/// Divide the magnitude by `d`; `None` when `d` is 0 or the quotient needs more than 128 bits.
fn divide(w: Wide, d: u128) -> Option<u128> {
    if d == 0 {
        return None;
    }
    if w.high == 0 {
        return w.low.checked_div(d);
    }
    let mut rest = 0_u128;
    let mut quotient = 0_u128;
    for i in (0..256_u32).rev() {
        let bit = if i >= 128 {
            (w.high >> (i - 128)) & 1
        } else {
            (w.low >> i) & 1
        };
        let carry = rest >> 127;
        rest = (rest << 1) | bit;
        if carry == 1 || rest >= d {
            rest = rest.wrapping_sub(d);
            if i >= 128 {
                return None;
            }
            quotient |= 1 << i;
        }
    }
    Some(quotient)
}

/// The exact value `(x * pivot - factor * p) / previous`, or `None` when the exact quotient
/// does not fit in `i128` (or `previous` is 0). The division is exact in a Bareiss step.
pub(crate) fn step(x: i128, pivot: i128, factor: i128, p: i128, previous: i128) -> Option<i128> {
    let diff = subtract(product(x, pivot), product(factor, p));
    let q = divide(diff, previous.unsigned_abs())?;
    let negative = diff.negative != (previous < 0);
    if negative {
        if q == i128::MIN.unsigned_abs() {
            Some(i128::MIN)
        } else {
            i128::try_from(q).ok()?.checked_neg()
        }
    } else {
        i128::try_from(q).ok()
    }
}
