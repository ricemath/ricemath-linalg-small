//! Exact wide intermediate arithmetic for integer and rational elimination steps.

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

/// A magnitude for the three-factor products in a rational row update.
#[derive(Clone, Copy, PartialEq, Eq)]
struct Triple([u128; 3]);

impl Triple {
    /// A single-limb magnitude.
    fn new(value: u128) -> Self {
        Self([value, 0, 0])
    }

    /// Whether the magnitude is zero.
    fn is_zero(self) -> bool {
        self.0 == [0; 3]
    }

    /// Compare from the most significant limb.
    fn less(self, other: Self) -> bool {
        self.0.iter().rev().cmp(other.0.iter().rev()).is_lt()
    }

    /// Multiply by one factor. The callers use at most three 128-bit factors.
    fn times(self, factor: u128) -> Self {
        let mut result = [0; 3];
        let mut carry = 0;
        for (to, limb) in result.iter_mut().zip(self.0) {
            let (high, low) = mul_wide(limb, factor);
            let (sum, overflow) = low.overflowing_add(carry);
            *to = sum;
            carry = high.wrapping_add(u128::from(overflow));
        }
        Self(result)
    }

    /// Add magnitudes whose sum fits in three limbs.
    fn plus(self, other: Self) -> Self {
        let mut result = [0; 3];
        let mut carry = false;
        for ((to, a), b) in result.iter_mut().zip(self.0).zip(other.0) {
            let (sum, first) = a.overflowing_add(b);
            let (sum, second) = sum.overflowing_add(u128::from(carry));
            *to = sum;
            carry = first || second;
        }
        Self(result)
    }

    /// Subtract a magnitude no larger than this one.
    fn minus(self, other: Self) -> Self {
        let mut result = [0; 3];
        let mut borrow = false;
        for ((to, a), b) in result.iter_mut().zip(self.0).zip(other.0) {
            let (diff, first) = a.overflowing_sub(b);
            let (diff, second) = diff.overflowing_sub(u128::from(borrow));
            *to = diff;
            borrow = first || second;
        }
        Self(result)
    }

    /// Divide by two, discarding the low bit.
    fn half(self) -> Self {
        let [low, middle, high] = self.0;
        Self([
            (low >> 1) | (middle << 127),
            (middle >> 1) | (high << 127),
            high >> 1,
        ])
    }

    /// Multiply by two when the result fits in three limbs.
    fn twice(self) -> Self {
        let [low, middle, high] = self.0;
        Self([
            low << 1,
            (middle << 1) | (low >> 127),
            (high << 1) | (middle >> 127),
        ])
    }

    /// Whether the magnitude is even.
    fn even(self) -> bool {
        let [low, _, _] = self.0;
        low & 1 == 0
    }

    /// The greatest common divisor, using shifts and subtraction.
    fn gcd(mut self, mut other: Self) -> Self {
        if self.is_zero() {
            return other;
        }
        let mut common = 0;
        while self.even() && other.even() {
            self = self.half();
            other = other.half();
            common += 1;
        }
        while self.even() {
            self = self.half();
        }
        while !other.is_zero() {
            while other.even() {
                other = other.half();
            }
            if other.less(self) {
                core::mem::swap(&mut self, &mut other);
            }
            other = other.minus(self);
        }
        for _ in 0..common {
            self = self.twice();
        }
        self
    }

    /// Divide exactly, returning only quotients that fit in one limb.
    fn quotient(self, divisor: Self) -> Option<u128> {
        if divisor.is_zero() {
            return None;
        }
        let mut rest = Self::new(0);
        let mut quotient = 0;
        let mut position = 384_u32;
        for limb in self.0.iter().rev() {
            for bit in (0..128).rev() {
                position -= 1;
                rest = rest.twice().plus(Self::new((limb >> bit) & 1));
                if !rest.less(divisor) {
                    rest = rest.minus(divisor);
                    if position >= 128 {
                        return None;
                    }
                    quotient |= 1_u128 << position;
                }
            }
        }
        if rest.is_zero() { Some(quotient) } else { None }
    }
}

/// Compute `a - b * c` before narrowing either product to a fraction.
/// Three signed 128-bit factors and their sum need at most 382 magnitude bits.
pub(crate) fn fraction_step(
    a: num_core::Fraction,
    b: num_core::Fraction,
    c: num_core::Fraction,
) -> Option<num_core::Fraction> {
    let left = Triple::new(a.numer().unsigned_abs())
        .times(b.denom().unsigned_abs())
        .times(c.denom().unsigned_abs());
    let right = Triple::new(b.numer().unsigned_abs())
        .times(c.numer().unsigned_abs())
        .times(a.denom().unsigned_abs());
    let left_negative = a.numer() < 0;
    let right_negative = (b.numer() < 0) == (c.numer() < 0);
    let (numerator, negative) = if left_negative == right_negative {
        (left.plus(right), left_negative)
    } else if left.less(right) {
        (right.minus(left), right_negative)
    } else {
        (left.minus(right), left_negative)
    };
    let denominator = Triple::new(a.denom().unsigned_abs())
        .times(b.denom().unsigned_abs())
        .times(c.denom().unsigned_abs());
    let common = numerator.gcd(denominator);
    let magnitude = numerator.quotient(common)?;
    let n = if negative && magnitude == i128::MIN.unsigned_abs() {
        i128::MIN
    } else {
        let value = i128::try_from(magnitude).ok()?;
        if negative {
            value.checked_neg()?
        } else {
            value
        }
    };
    let d = i128::try_from(denominator.quotient(common)?).ok()?;
    num_core::Fraction::new(n, d)
}

#[cfg(test)]
mod tests {
    use super::fraction_step;
    use num_core::Fraction;

    #[test]
    fn rational_step_cancels_wide_products_with_both_signs() {
        let max = Fraction::from_int(i128::MAX);
        let min = Fraction::from_int(i128::MIN);
        let two = Fraction::from_int(2);
        let minus_one = Fraction::from_int(-1);
        assert_eq!(
            fraction_step(max, max, two),
            Some(Fraction::from_int(-i128::MAX))
        );
        assert_eq!(fraction_step(max, min, minus_one), Some(minus_one));
        assert_eq!(fraction_step(min, min, Fraction::ONE), Some(Fraction::ZERO));
        assert_eq!(fraction_step(Fraction::ZERO, min, minus_one), Some(min));
        assert_eq!(fraction_step(Fraction::ZERO, min, Fraction::ONE), None);
        assert_eq!(fraction_step(min, Fraction::ONE, Fraction::ONE), None);
    }

    #[test]
    fn rational_step_reduces_wide_denominators() {
        let a = Fraction::new(1, i128::MAX).unwrap_or(Fraction::ZERO);
        let b = Fraction::new(1, i128::MAX - 1).unwrap_or(Fraction::ZERO);
        assert!(!a.is_zero() && !b.is_zero());
        assert_eq!(fraction_step(a, a, Fraction::ONE), Some(Fraction::ZERO));
        assert_eq!(
            fraction_step(a, a, Fraction::from_int(-1)),
            Fraction::new(2, i128::MAX)
        );
        assert_eq!(fraction_step(a, b, b), None);
        let almost_one = Fraction::new(i128::MAX - 1, i128::MAX).unwrap_or(Fraction::ZERO);
        let reciprocal = Fraction::new(i128::MAX, i128::MAX - 1).unwrap_or(Fraction::ZERO);
        assert!(!almost_one.is_zero() && !reciprocal.is_zero());
        assert_eq!(
            fraction_step(a, almost_one, reciprocal),
            Fraction::new(1 - i128::MAX, i128::MAX)
        );
    }
}
