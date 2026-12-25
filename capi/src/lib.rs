//! C99 boundary for exact integer linear algebra.
//!
//! See `docs/c-api.md` for buffer sizes and the C example.
pub mod spaces_api;
use core::{mem, ptr, slice};
use ricemath_linalg_small::{
    Error, Ratio,
    determinant::determinant,
    polynomial::characteristic_polynomial,
    rank, rref,
    solve::{adjugate, solve},
};

/// A signed two's-complement integer: low word first.
#[repr(C)]
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Integer {
    /// Low 64 bits.
    pub low: u64,
    /// High 64 bits, interpreted as signed.
    pub high: i64,
}
impl From<i128> for Integer {
    fn from(value: i128) -> Self {
        let bytes = value.to_le_bytes();
        let mut low = [0; 8];
        let mut high = [0; 8];
        for (to, from) in low.iter_mut().chain(high.iter_mut()).zip(bytes) {
            *to = from;
        }
        Self {
            low: u64::from_le_bytes(low),
            high: i64::from_le_bytes(high),
        }
    }
}
/// A reduced rational number with a positive denominator.
#[repr(C)]
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Rational {
    /// Signed numerator.
    pub numerator: Integer,
    /// Positive denominator.
    pub denominator: Integer,
}
/// An integer matrix in row order.
#[repr(C)]
#[derive(Debug, Clone, Copy)]
pub struct Matrix {
    /// Input entries.
    pub data: *const i64,
    /// Number of entries.
    pub len: usize,
    /// Row count.
    pub rows: usize,
    /// Column count.
    pub columns: usize,
}
/// An input vector.
#[repr(C)]
#[derive(Debug, Clone, Copy)]
pub struct Input {
    /// Input entries.
    pub data: *const i64,
    /// Number of entries.
    pub len: usize,
}
/// Caller scratch memory. Its contents have no meaning after a call.
#[repr(C)]
#[derive(Debug, Clone, Copy)]
pub struct Buffer {
    /// Writable bytes; no alignment requirement.
    pub data: *mut u8,
    /// Size in bytes.
    pub len: usize,
}
/// An integer output buffer.
#[repr(C)]
#[derive(Debug, Clone, Copy)]
pub struct Integers {
    /// Writable entries.
    pub data: *mut Integer,
    /// Capacity in entries.
    pub len: usize,
}
/// A rational output buffer.
#[repr(C)]
#[derive(Debug, Clone, Copy)]
pub struct Rationals {
    /// Writable entries.
    pub data: *mut Rational,
    /// Capacity in entries.
    pub len: usize,
}
/// Error detail. Text fields are zero-terminated UTF-8, with no owned storage.
#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Detail {
    /// Status: 0 success, 1 input, 2 length, 3 overflow, 4 null, 5 internal.
    pub kind: i32,
    /// Argument name, or function name for overflow.
    pub argument: [u8; 32],
    /// Reason for the error.
    pub reason: [u8; 96],
}
#[derive(Clone, Copy)]
struct Fault(i32, &'static str, &'static str);
impl From<Error> for Fault {
    fn from(error: Error) -> Self {
        match error {
            Error::InvalidInput { name, reason } => Self(1, name, reason),
            Error::Length { name, .. } => Self(2, name, "wrong length"),
            Error::Overflow { function } => Self(3, function, "the value does not fit"),
            Error::Singular => Self(1, "a", "the matrix is singular"),
            Error::RankDeficient => Self(1, "a", "the matrix has no full column rank"),
            _ => Self(5, "", "internal error"),
        }
    }
}
fn validate<T>(data: *const T, len: usize, name: &'static str) -> Result<(), Fault> {
    if len == 0 {
        return Ok(());
    }
    if data.is_null() {
        return Err(Fault(4, name, "null pointer"));
    }
    if !data.is_aligned() {
        return Err(Fault(1, name, "misaligned pointer"));
    }
    let size = len
        .checked_mul(size_of::<T>())
        .ok_or(Fault(3, name, "size overflow"))?;
    if size > isize::MAX as usize || (data as usize).checked_add(size).is_none() {
        return Err(Fault(3, name, "size overflow"));
    }
    Ok(())
}
/// Borrow validated input. The caller provides live, disjoint memory.
unsafe fn input<'a>(data: *const i64, len: usize) -> &'a [i64] {
    if len == 0 {
        return &[];
    }
    // SAFETY: The entry point validated size and alignment; the caller guarantees readable memory.
    unsafe { slice::from_raw_parts(data, len) }
}
/// Initialize aligned typed storage within caller scratch.
unsafe fn storage<'a, T: Copy>(
    buffer: Buffer,
    count: usize,
    zero: T,
) -> Result<&'a mut [T], Fault> {
    let offset = buffer.data.align_offset(align_of::<T>());
    let bytes = count
        .checked_mul(size_of::<T>())
        .and_then(|n| n.checked_add(offset))
        .ok_or(Fault(3, "work", "size overflow"))?;
    if bytes > buffer.len {
        return Err(Fault(2, "work", "scratch buffer too short"));
    }
    if count == 0 {
        return Ok(&mut []);
    }
    // SAFETY: The checked offset and size fit inside the caller's writable scratch buffer.
    let data = unsafe { buffer.data.add(offset) }.cast::<T>();
    for i in 0..count {
        // SAFETY: Each entry is inside the checked, aligned allocation and is written before use.
        unsafe {
            data.wrapping_add(i).write(zero);
        }
    }
    // SAFETY: All entries are initialized; the caller guarantees exclusive scratch access.
    Ok(unsafe { slice::from_raw_parts_mut(data, count) })
}
#[derive(Clone, Copy)]
enum Operation {
    Determinant,
    Solve,
    Adjugate,
    Rank,
    Rref,
    Polynomial,
}
#[derive(Clone, Copy)]
struct Request {
    a: Matrix,
    b: Input,
    work: Buffer,
    out: Integers,
    ratios: Rationals,
    result: *mut Integer,
    pivots: *mut usize,
    op: Operation,
}
impl Request {
    fn new(a: Matrix, work: Buffer, op: Operation) -> Self {
        Self {
            a,
            work,
            op,
            b: Input {
                data: ptr::null(),
                len: 0,
            },
            out: Integers {
                data: ptr::null_mut(),
                len: 0,
            },
            ratios: Rationals {
                data: ptr::null_mut(),
                len: 0,
            },
            result: ptr::null_mut(),
            pivots: ptr::null_mut(),
        }
    }
}
/// Validate pointers and shape before borrowing caller memory.
fn check(q: &Request) -> Result<(), Fault> {
    validate(q.a.data, q.a.len, "a")?;
    validate(q.b.data, q.b.len, "b")?;
    validate(q.work.data, q.work.len, "work")?;
    validate(q.out.data, q.out.len, "out")?;
    validate(q.ratios.data, q.ratios.len, "out")?;
    match q.op {
        Operation::Determinant | Operation::Solve => validate(q.result, 1, "result")?,
        Operation::Rank | Operation::Rref => validate(q.pivots, 1, "result")?,
        _ => (),
    }
    if !matches!(q.op, Operation::Rank | Operation::Rref) && q.a.rows != q.a.columns {
        return Err(Fault(1, "a", "matrix must be square"));
    }
    let size =
        q.a.rows
            .checked_mul(q.a.columns)
            .ok_or(Fault(3, "a", "size overflow"))?;
    if q.a.len != size {
        return Err(Fault(2, "a", "wrong length"));
    }
    Ok(())
}
/// Stage the rational matrix before writing the result.
unsafe fn compute_rref(q: Request, a: &[i64]) -> Result<(), Fault> {
    let n = q.a.rows;
    if q.ratios.len < a.len() {
        return Err(Fault(2, "out", "wrong length"));
    }
    // SAFETY: The caller provides exclusive scratch memory, validated by check.
    let stage = unsafe {
        storage(
            q.work,
            a.len(),
            Ratio {
                numerator: 0,
                denominator: 1,
            },
        )
    }?;
    let value = rref(a, n, q.a.columns, stage)?;
    for (i, x) in stage.iter().enumerate() {
        let value = Rational {
            numerator: x.numerator.into(),
            denominator: x.denominator.into(),
        };
        // SAFETY: The output has enough entries and is disjoint from scratch and inputs.
        unsafe {
            q.ratios.data.wrapping_add(i).write(value);
        }
    }
    // SAFETY: check validated the scalar output, which the caller guarantees is writable.
    unsafe {
        q.pivots.write(value);
    }
    Ok(())
}
/// Compute in scratch, then commit the outputs only on success.
unsafe fn compute(q: Request) -> Result<(), Fault> {
    check(&q)?;
    // SAFETY: check validated the input; the caller guarantees its readable extent.
    let a = unsafe { input(q.a.data, q.a.len) };
    let n = q.a.rows;
    if matches!(q.op, Operation::Rref) {
        // SAFETY: check validated the request and the caller provides disjoint buffers.
        return unsafe { compute_rref(q, a) };
    }
    let needed = match q.op {
        Operation::Solve => n,
        Operation::Adjugate => a.len(),
        Operation::Polynomial => n.checked_add(1).ok_or(Fault(3, "a", "size overflow"))?,
        _ => 0,
    };
    if q.out.len < needed {
        return Err(Fault(2, "out", "wrong length"));
    }
    let work_len = match q.op {
        Operation::Solve => n.checked_add(1).and_then(|v| n.checked_mul(v)),
        Operation::Polynomial => a.len().checked_mul(2),
        _ => Some(a.len()),
    }
    .ok_or(Fault(3, "work", "size overflow"))?;
    let total = work_len
        .checked_add(needed)
        .ok_or(Fault(3, "work", "size overflow"))?;
    // SAFETY: The caller provides exclusive scratch memory, validated by check.
    let storage = unsafe { storage(q.work, total, 0_i128) }?;
    let (work, stage) = storage.split_at_mut(work_len);
    let scalar = match q.op {
        Operation::Determinant => Some(determinant(a, n, work)?),
        Operation::Solve => {
            // SAFETY: check validated b; the caller guarantees readable memory.
            let b = unsafe { input(q.b.data, q.b.len) };
            Some(solve(a, n, b, work, stage)?)
        }
        Operation::Adjugate => {
            adjugate(a, n, work, stage)?;
            None
        }
        Operation::Polynomial => {
            characteristic_polynomial(a, n, work, stage)?;
            None
        }
        Operation::Rank => {
            let value = rank(a, n, q.a.columns, work)?;
            // SAFETY: check validated the writable, disjoint scalar output.
            unsafe {
                q.pivots.write(value);
            }
            None
        }
        Operation::Rref => None,
    };
    for (i, &x) in stage.iter().enumerate() {
        // SAFETY: The checked output capacity covers stage and is disjoint from scratch.
        unsafe {
            q.out.data.wrapping_add(i).write(x.into());
        }
    }
    if let Some(value) = scalar {
        // SAFETY: check validated the writable, disjoint scalar output.
        unsafe {
            q.result.write(value.into());
        }
    }
    Ok(())
}
/// Translate a fault into a fixed-size, zero-terminated detail.
fn describe(fault: Fault) -> Detail {
    let mut detail = Detail {
        kind: fault.0,
        argument: [0; 32],
        reason: [0; 96],
    };
    for (to, from) in detail.argument.iter_mut().take(31).zip(fault.1.bytes()) {
        *to = from;
    }
    for (to, from) in detail.reason.iter_mut().take(95).zip(fault.2.bytes()) {
        *to = from;
    }
    detail
}
/// Catch an internal unwind and report status without thread-local state.
unsafe fn execute(q: Request, detail: *mut Detail) -> i32 {
    if let Err(fault) = validate(detail, usize::from(!detail.is_null()), "detail") {
        return fault.0;
    }
    let result = std::panic::catch_unwind(|| {
        // SAFETY: The exported function passes through its caller's buffer contract.
        unsafe { compute(q) }
    });
    let fault = match result {
        Ok(Ok(())) => Fault(0, "", ""),
        Ok(Err(fault)) => fault,
        Err(payload) => {
            mem::forget(payload);
            Fault(5, "", "internal panic")
        }
    };
    if !detail.is_null() {
        // SAFETY: detail was validated and the caller provides a writable, disjoint object.
        unsafe {
            detail.write(describe(fault));
        }
    }
    fault.0
}

/// Compute `determinant` with the same rule as the Rust function.
/// Errors return status 1 through 5 and leave result buffers unchanged.
/// The C smoke test exercises this entry point; see `docs/c-api.md`.
///
/// # Examples
/// ```
/// use core::ptr;
/// use ricemath_linalg_small_capi::*;
/// let a = Matrix { data: ptr::null(), len: 1, rows: 1, columns: 1 };
/// let work = Buffer { data: ptr::null_mut(), len: 0 };
/// // SAFETY: The null matrix is rejected before any pointer is accessed.
/// let status = unsafe { rm_linalgsmall_determinant(a, work, ptr::null_mut(), ptr::null_mut()) };
/// assert_eq!(status, 4);
/// ```
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. All buffers and
/// scalar outputs, including detail, must be disjoint. Outputs must be writable.
/// Null is permitted only for zero-length buffers and optional detail.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_linalgsmall_determinant(
    a: Matrix,
    work: Buffer,
    result: *mut Integer,
    detail: *mut Detail,
) -> i32 {
    let mut q = Request::new(a, work, Operation::Determinant);
    q.result = result;
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(q, detail) }
}

/// Compute `solve` with the same rule as the Rust function.
/// Errors return status 1 through 5 and leave result buffers unchanged.
/// The C smoke test exercises this entry point; see `docs/c-api.md`.
///
/// # Examples
/// ```
/// use core::ptr;
/// use ricemath_linalg_small_capi::*;
/// let a = Matrix { data: ptr::null(), len: 1, rows: 1, columns: 1 };
/// let work = Buffer { data: ptr::null_mut(), len: 0 };
/// // SAFETY: The null matrix is rejected before any pointer is accessed.
/// let status = unsafe { rm_linalgsmall_solve(a, Input { data: ptr::null(), len: 0 }, work, Integers { data: ptr::null_mut(), len: 0 }, ptr::null_mut(), ptr::null_mut()) };
/// assert_eq!(status, 4);
/// ```
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. All buffers and
/// scalar outputs, including detail, must be disjoint. Outputs must be writable.
/// Null is permitted only for zero-length buffers and optional detail.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_linalgsmall_solve(
    a: Matrix,
    b: Input,
    work: Buffer,
    out: Integers,
    result: *mut Integer,
    detail: *mut Detail,
) -> i32 {
    let mut q = Request::new(a, work, Operation::Solve);
    q.b = b;
    q.out = out;
    q.result = result;
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(q, detail) }
}

/// Compute `adjugate` with the same rule as the Rust function.
/// Errors return status 1 through 5 and leave result buffers unchanged.
/// The C smoke test exercises this entry point; see `docs/c-api.md`.
///
/// # Examples
/// ```
/// use core::ptr;
/// use ricemath_linalg_small_capi::*;
/// let a = Matrix { data: ptr::null(), len: 1, rows: 1, columns: 1 };
/// let work = Buffer { data: ptr::null_mut(), len: 0 };
/// // SAFETY: The null matrix is rejected before any pointer is accessed.
/// let status = unsafe { rm_linalgsmall_adjugate(a, work, Integers { data: ptr::null_mut(), len: 0 }, ptr::null_mut()) };
/// assert_eq!(status, 4);
/// ```
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. All buffers and
/// scalar outputs, including detail, must be disjoint. Outputs must be writable.
/// Null is permitted only for zero-length buffers and optional detail.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_linalgsmall_adjugate(
    a: Matrix,
    work: Buffer,
    out: Integers,
    detail: *mut Detail,
) -> i32 {
    let mut q = Request::new(a, work, Operation::Adjugate);
    q.out = out;
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(q, detail) }
}

/// Compute `rank` with the same rule as the Rust function.
/// Errors return status 1 through 5 and leave result buffers unchanged.
/// The C smoke test exercises this entry point; see `docs/c-api.md`.
///
/// # Examples
/// ```
/// use core::ptr;
/// use ricemath_linalg_small_capi::*;
/// let a = Matrix { data: ptr::null(), len: 1, rows: 1, columns: 1 };
/// let work = Buffer { data: ptr::null_mut(), len: 0 };
/// // SAFETY: The null matrix is rejected before any pointer is accessed.
/// let status = unsafe { rm_linalgsmall_rank(a, work, ptr::null_mut(), ptr::null_mut()) };
/// assert_eq!(status, 4);
/// ```
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. All buffers and
/// scalar outputs, including detail, must be disjoint. Outputs must be writable.
/// Null is permitted only for zero-length buffers and optional detail.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_linalgsmall_rank(
    a: Matrix,
    work: Buffer,
    result: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let mut q = Request::new(a, work, Operation::Rank);
    q.pivots = result;
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(q, detail) }
}

/// Compute `rref` with the same rule as the Rust function.
/// Errors return status 1 through 5 and leave result buffers unchanged.
/// The C smoke test exercises this entry point; see `docs/c-api.md`.
///
/// # Examples
/// ```
/// use core::ptr;
/// use ricemath_linalg_small_capi::*;
/// let a = Matrix { data: ptr::null(), len: 1, rows: 1, columns: 1 };
/// let work = Buffer { data: ptr::null_mut(), len: 0 };
/// // SAFETY: The null matrix is rejected before any pointer is accessed.
/// let status = unsafe { rm_linalgsmall_rref(a, work, Rationals { data: ptr::null_mut(), len: 0 }, ptr::null_mut(), ptr::null_mut()) };
/// assert_eq!(status, 4);
/// ```
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. All buffers and
/// scalar outputs, including detail, must be disjoint. Outputs must be writable.
/// Null is permitted only for zero-length buffers and optional detail.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_linalgsmall_rref(
    a: Matrix,
    work: Buffer,
    out: Rationals,
    result: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let mut q = Request::new(a, work, Operation::Rref);
    q.ratios = out;
    q.pivots = result;
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(q, detail) }
}

/// Compute `characteristic_polynomial` with the same rule as the Rust function.
/// Errors return status 1 through 5 and leave result buffers unchanged.
/// The C smoke test exercises this entry point; see `docs/c-api.md`.
///
/// # Examples
/// ```
/// use core::ptr;
/// use ricemath_linalg_small_capi::*;
/// let a = Matrix { data: ptr::null(), len: 1, rows: 1, columns: 1 };
/// let work = Buffer { data: ptr::null_mut(), len: 0 };
/// // SAFETY: The null matrix is rejected before any pointer is accessed.
/// let status = unsafe { rm_linalgsmall_characteristic_polynomial(a, work, Integers { data: ptr::null_mut(), len: 0 }, ptr::null_mut()) };
/// assert_eq!(status, 4);
/// ```
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. All buffers and
/// scalar outputs, including detail, must be disjoint. Outputs must be writable.
/// Null is permitted only for zero-length buffers and optional detail.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_linalgsmall_characteristic_polynomial(
    a: Matrix,
    work: Buffer,
    out: Integers,
    detail: *mut Detail,
) -> i32 {
    let mut q = Request::new(a, work, Operation::Polynomial);
    q.out = out;
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(q, detail) }
}
