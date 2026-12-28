import CRiceMathLinalgSmall

/// Exact linear algebra for small integer matrices.
///
/// Each function calls the C library. Matrices are flat `[Int64]` arrays in row order.
/// A function throws ``LinalgError`` for invalid input, a wrong length or an overflow.
/// All values have no physical units. The library has no `Double` or `Float` form.
public enum LinalgSmall {
    // MARK: Group 1: functions with a work buffer

    /// Find the exact determinant. The empty determinant is 1.
    public static func determinant(_ a: [Int64], n: Int) throws -> Integer128 {
        try compute(.determinant, a, rows: n, columns: n, b: []).scalar
    }

    /// Solve `A x = b` exactly. Throws when the matrix is singular.
    public static func solve(_ a: [Int64], n: Int, b: [Int64]) throws -> Solution {
        let r = try compute(.solve, a, rows: n, columns: n, b: b)
        return Solution(numerators: r.integers, denominator: r.scalar)
    }

    /// Find the adjugate matrix in row order.
    public static func adjugate(_ a: [Int64], n: Int) throws -> [Integer128] {
        try compute(.adjugate, a, rows: n, columns: n, b: []).integers
    }

    /// Find the rank.
    public static func rank(_ a: [Int64], rows: Int, columns: Int) throws -> Int {
        try compute(.rank, a, rows: rows, columns: columns, b: []).rank
    }

    /// Find the reduced row echelon form with exact fractions.
    public static func rref(_ a: [Int64], rows: Int, columns: Int) throws -> RowReduction {
        let r = try compute(.rref, a, rows: rows, columns: columns, b: [])
        return RowReduction(values: r.rationals, rank: r.rank)
    }

    /// Find the coefficients of det(x I - A), highest power first.
    public static func characteristicPolynomial(_ a: [Int64], n: Int) throws -> [Integer128] {
        try compute(.polynomial, a, rows: n, columns: n, b: []).integers
    }

    // MARK: Group 2: functions with one shape

    /// Find the exact inverse in row order.
    public static func inverse(_ a: [Int64], n: Int) throws -> [Rational] {
        try space(rm_python_inverse, a, rows: n, columns: n, capacity: n * n).values
    }

    /// Find the exact inverse and the determinant.
    public static func inverseWithDeterminant(_ a: [Int64], n: Int) throws -> InverseWithDeterminant {
        let all = try space(rm_python_inverse_with_determinant, a, rows: n, columns: n, capacity: n * n + 1).values
        guard let last = all.last else { throw internalFault("out") }
        return InverseWithDeterminant(inverse: Array(all.dropLast()), determinant: last.numerator)
    }

    /// Raise a square matrix to an integer power. The default power is 2.
    public static func matrixPower(_ a: [Int64], n: Int, power: Int64 = 2) throws -> [Rational] {
        try space(rm_python_matrix_power, a, rows: n, columns: n, capacity: n * n, param: power).values
    }

    /// Find the sum of the diagonal.
    public static func trace(_ a: [Int64], n: Int) throws -> Integer128 {
        let all = try space(rm_python_trace, a, rows: n, columns: n, capacity: 1).values
        guard let first = all.first else { throw internalFault("out") }
        return first.numerator
    }

    /// Find the transpose in row order.
    public static func transpose(_ a: [Int64], rows: Int, columns: Int) throws -> [Integer128] {
        try space(rm_python_transpose, a, rows: rows, columns: columns, capacity: rows * columns).values.map(\.numerator)
    }

    /// Multiply a `rows` by `k` matrix by a `k` by `columns` matrix.
    public static func multiply(_ a: [Int64], rows: Int, k: Int, b: [Int64], columns: Int) throws -> [Integer128] {
        try dimension(columns, "columns")
        return try space(rm_python_multiply, a, rows: rows, columns: k, capacity: rows * columns, b: b,
                         param: Int64(columns)).values.map(\.numerator)
    }

    /// Make the identity matrix of size `n`.
    public static func identity(_ n: Int) throws -> [Integer128] {
        try dimension(n, "n")
        return try space(rm_python_identity, [], rows: 0, columns: 0, capacity: n * n, param: Int64(n)).values.map(\.numerator)
    }

    /// Tell if the matrix equals its transpose.
    public static func isSymmetric(_ a: [Int64], n: Int) throws -> Bool {
        try space(rm_python_is_symmetric, a, rows: n, columns: n, capacity: 0).count == 1
    }

    /// Tell, exactly, if a symmetric matrix is positive definite.
    public static func isPositiveDefiniteExact(_ a: [Int64], n: Int) throws -> Bool {
        try space(rm_python_is_positive_definite_exact, a, rows: n, columns: n, capacity: 0).count == 1
    }

    /// Find a null space basis; `count` is the number of vectors.
    public static func nullspace(_ a: [Int64], rows: Int, columns: Int) throws -> Counted {
        try space(rm_python_nullspace, a, rows: rows, columns: columns, capacity: columns * columns)
    }

    /// Find a null space basis with whole numbers; `count` is the number of vectors.
    public static func nullspaceInteger(_ a: [Int64], rows: Int, columns: Int) throws -> Counted {
        try space(rm_python_nullspace_integer, a, rows: rows, columns: columns, capacity: columns * columns)
    }

    /// Find a column space basis; `count` is the number of vectors.
    public static func columnSpace(_ a: [Int64], rows: Int, columns: Int) throws -> Counted {
        try space(rm_python_column_space, a, rows: rows, columns: columns, capacity: rows * columns)
    }

    /// Find a row space basis; `count` is the number of vectors.
    public static func rowSpace(_ a: [Int64], rows: Int, columns: Int) throws -> Counted {
        try space(rm_python_row_space, a, rows: rows, columns: columns, capacity: rows * columns)
    }

    /// Find the rank and the nullity.
    public static func rankNullity(_ a: [Int64], rows: Int, columns: Int) throws -> RankNullity {
        let r = try space(rm_python_rank_nullity, a, rows: rows, columns: columns, capacity: 1)
        guard let first = r.values.first, let nullity = Int(exactly: first.numerator.value) else { throw internalFault("out") }
        return RankNullity(rank: r.count, nullity: nullity)
    }

    /// Find all solutions of `A x = b`. Returns `nil` when there is none.
    public static func solveGeneral(_ a: [Int64], rows: Int, columns: Int, b: [Int64]) throws -> GeneralSolution? {
        let r = try space(rm_python_solve_general, a, rows: rows, columns: columns,
                          capacity: columns + columns * columns, b: b)
        if r.count == 0 { return nil }
        let split = min(columns, r.values.count)
        return GeneralSolution(particular: Array(r.values[..<split]), basis: Array(r.values[split...]))
    }

    /// Find the exact least squares solution.
    public static func leastSquaresExact(_ a: [Int64], rows: Int, columns: Int, b: [Int64]) throws -> [Rational] {
        try space(rm_python_least_squares_exact, a, rows: rows, columns: columns, capacity: columns, b: b).values
    }

    /// Find the exact residual `b - A x` and its squared length.
    public static func residualExact(_ a: [Int64], rows: Int, columns: Int, b: [Int64], x: [Rational]) throws -> Residual {
        let all = try space(rm_python_residual_exact, a, rows: rows, columns: columns, capacity: rows + 1, b: b, x: x).values
        guard let last = all.last else { throw internalFault("out") }
        return Residual(residual: Array(all.dropLast()), squaredNorm: last)
    }

    /// Find the exact matrix that projects onto the column space.
    public static func projectionMatrix(_ a: [Int64], rows: Int, columns: Int) throws -> [Rational] {
        try space(rm_python_projection_matrix, a, rows: rows, columns: columns, capacity: rows * rows).values
    }
}

// MARK: - Internal helpers

private func internalFault(_ argument: String) -> LinalgError {
    LinalgError(kind: .internalFault, argument: argument, reason: "unexpected result")
}

private func dimension(_ value: Int, _ name: String) throws {
    if value < 0 { throw LinalgError(kind: .input, argument: name, reason: "must be nonnegative") }
}

/// Read the error of a C call from its detail record: kind at 0, argument at 4, reason at 36.
private func error(from detail: rm_linalgsmall_detail) -> LinalgError {
    withUnsafeBytes(of: detail) { raw in
        func text(_ offset: Int, _ limit: Int) -> String {
            var bytes: [UInt8] = []
            for i in offset..<(offset + limit) {
                let byte = raw[i]
                if byte == 0 { break }
                bytes.append(byte)
            }
            return String(decoding: bytes, as: UTF8.self)
        }
        let kind: LinalgErrorKind
        switch raw.load(fromByteOffset: 0, as: Int32.self) {
        case 1: kind = .input
        case 2: kind = .length
        case 3: kind = .overflow
        case 4: kind = .nullPointer
        default: kind = .internalFault
        }
        return LinalgError(kind: kind, argument: text(4, 32), reason: text(36, 96))
    }
}

private func integer128(_ value: rm_linalgsmall_integer) -> Integer128 {
    Integer128(low: value.low, high: value.high)
}

/// Pass an array to C. An empty array gets one dummy element: C reads none of it.
private func withPointer<R>(_ values: [Int64], _ body: (UnsafePointer<Int64>) throws -> R) rethrows -> R {
    if values.isEmpty {
        var dummy: Int64 = 0
        return try withUnsafePointer(to: &dummy, body)
    }
    return try values.withUnsafeBufferPointer { try body($0.baseAddress!) }
}

private enum Operation { case determinant, solve, adjugate, rank, rref, polynomial }

private struct Raw {
    var scalar = Integer128(low: 0, high: 0)
    var integers: [Integer128] = []
    var rationals: [Rational] = []
    var rank = 0
}

private func compute(_ op: Operation, _ a: [Int64], rows: Int, columns: Int, b: [Int64]) throws -> Raw {
    try dimension(rows, "rows")
    try dimension(columns, "columns")
    let (product, overflowed) = rows.multipliedReportingOverflow(by: columns)
    if overflowed || product != a.count { throw LinalgError(kind: .length, argument: "a", reason: "wrong length") }
    let count: Int
    let workUnits: Int
    switch op {
    case .solve: count = rows; workUnits = a.count + 2 * rows
    case .adjugate, .rref: count = a.count; workUnits = 2 * a.count
    case .polynomial: count = rows + 1; workUnits = 2 * a.count + rows + 1
    default: count = 0; workUnits = a.count
    }
    let workBytes = 16 * workUnits + 15
    let work = UnsafeMutableRawPointer.allocate(byteCount: workBytes, alignment: 16)
    defer { work.deallocate() }
    let integers = UnsafeMutablePointer<rm_linalgsmall_integer>.allocate(capacity: max(1, count))
    defer { integers.deallocate() }
    let rationals = UnsafeMutablePointer<rm_linalgsmall_rational>.allocate(capacity: max(1, count))
    defer { rationals.deallocate() }
    var detail = rm_linalgsmall_detail()
    var scalar = rm_linalgsmall_integer(low: 0, high: 0)
    var size = 0
    let status: Int32 = withPointer(a) { ap in
        withPointer(b) { bp in
            let matrix = rm_linalgsmall_matrix(data: ap, len: a.count, rows: rows, columns: columns)
            let buffer = rm_linalgsmall_buffer(data: work.assumingMemoryBound(to: UInt8.self), len: workBytes)
            let outIntegers = rm_linalgsmall_integers(data: integers, len: count)
            let outRationals = rm_linalgsmall_rationals(data: rationals, len: count)
            switch op {
            case .determinant: return rm_linalgsmall_determinant(matrix, buffer, &scalar, &detail)
            case .solve:
                let input = rm_linalgsmall_input(data: bp, len: b.count)
                return rm_linalgsmall_solve(matrix, input, buffer, outIntegers, &scalar, &detail)
            case .adjugate: return rm_linalgsmall_adjugate(matrix, buffer, outIntegers, &detail)
            case .rank: return rm_linalgsmall_rank(matrix, buffer, &size, &detail)
            case .rref: return rm_linalgsmall_rref(matrix, buffer, outRationals, &size, &detail)
            case .polynomial: return rm_linalgsmall_characteristic_polynomial(matrix, buffer, outIntegers, &detail)
            }
        }
    }
    if status != 0 { throw error(from: detail) }
    var result = Raw()
    result.scalar = integer128(scalar)
    result.rank = size
    for i in 0..<count {
        if op == .rref {
            result.rationals.append(Rational(numerator: integer128(rationals[i].numerator),
                                             denominator: integer128(rationals[i].denominator)))
        } else {
            result.integers.append(integer128(integers[i]))
        }
    }
    return result
}

private typealias SpaceCall = (
    rm_linalgsmall_matrix, rm_linalgsmall_input, rm_linalgsmall_rationals, Int64,
    rm_linalgsmall_rationals, UnsafeMutablePointer<Int>?, UnsafeMutablePointer<rm_linalgsmall_detail>?
) -> Int32

private func space(
    _ call: SpaceCall, _ a: [Int64], rows: Int, columns: Int, capacity: Int,
    b: [Int64] = [], x: [Rational] = [], param: Int64 = 0
) throws -> Counted {
    try dimension(rows, "rows")
    try dimension(columns, "columns")
    let (product, overflowed) = rows.multipliedReportingOverflow(by: columns)
    if overflowed || product != a.count { throw LinalgError(kind: .length, argument: "a", reason: "wrong length") }
    if capacity < 0 || capacity > (1 << 24) { throw LinalgError(kind: .overflow, argument: "out", reason: "size overflow") }
    let given = x.count
    let xs = UnsafeMutablePointer<rm_linalgsmall_rational>.allocate(capacity: max(1, given))
    defer { xs.deallocate() }
    for (i, v) in x.enumerated() {
        xs[i] = rm_linalgsmall_rational(
            numerator: rm_linalgsmall_integer(low: v.numerator.low, high: v.numerator.high),
            denominator: rm_linalgsmall_integer(low: v.denominator.low, high: v.denominator.high))
    }
    let output = UnsafeMutablePointer<rm_linalgsmall_rational>.allocate(capacity: max(1, capacity))
    defer { output.deallocate() }
    var counts = [0, 0]
    var detail = rm_linalgsmall_detail()
    let status: Int32 = withPointer(a) { ap in
        withPointer(b) { bp in
            counts.withUnsafeMutableBufferPointer { cp in
                call(rm_linalgsmall_matrix(data: ap, len: a.count, rows: rows, columns: columns),
                     rm_linalgsmall_input(data: bp, len: b.count),
                     rm_linalgsmall_rationals(data: xs, len: given), param,
                     rm_linalgsmall_rationals(data: output, len: capacity), cp.baseAddress, &detail)
            }
        }
    }
    if status != 0 { throw error(from: detail) }
    var values: [Rational] = []
    if counts[1] > capacity { throw internalFault("out") }
    for i in 0..<counts[1] {
        values.append(Rational(numerator: integer128(output[i].numerator), denominator: integer128(output[i].denominator)))
    }
    return Counted(values: values, count: counts[0])
}
