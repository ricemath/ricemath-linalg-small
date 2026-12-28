/// The kind of an error. It tells which rule of the library the call broke.
public enum LinalgErrorKind: Sendable, Equatable {
    /// A value is not valid, for example a negative size or a singular matrix.
    case input
    /// An array has the wrong length.
    case length
    /// A size or an exact result does not fit.
    case overflow
    /// A required value is missing.
    case nullPointer
    /// The library found a fault in itself.
    case internalFault
}

/// The error of a call. Read `kind`, `argument` and `reason`.
public struct LinalgError: Error, Sendable, Equatable, CustomStringConvertible {
    public let kind: LinalgErrorKind
    public let argument: String
    public let reason: String

    public init(kind: LinalgErrorKind, argument: String, reason: String) {
        self.kind = kind
        self.argument = argument
        self.reason = reason
    }

    public var description: String { "\(kind) \(argument): \(reason)" }
}

/// A signed 128-bit integer, as the two words of the C library.
public struct Integer128: Sendable, Equatable, Hashable, CustomStringConvertible {
    public let low: UInt64
    public let high: Int64

    public init(low: UInt64, high: Int64) {
        self.low = low
        self.high = high
    }

    /// The exact value.
    public var value: Int128 { (Int128(high) << 64) | Int128(low) }

    public var description: String { String(value) }
}

/// A reduced fraction with a positive denominator.
public struct Rational: Sendable, Equatable, Hashable, CustomStringConvertible {
    public let numerator: Integer128
    public let denominator: Integer128

    public init(numerator: Integer128, denominator: Integer128) {
        self.numerator = numerator
        self.denominator = denominator
    }

    public var description: String {
        denominator.value == 1 ? "\(numerator)" : "\(numerator)/\(denominator)"
    }
}

/// Result of `solve`: numerators and one positive common denominator.
public struct Solution: Sendable, Equatable {
    public let numerators: [Integer128]
    public let denominator: Integer128
}

/// Result of `rref`: the reduced entries in row order and the rank.
public struct RowReduction: Sendable, Equatable {
    public let values: [Rational]
    public let rank: Int
}

/// Result with values and a count of vectors in a basis.
public struct Counted: Sendable, Equatable {
    public let values: [Rational]
    public let count: Int
}

/// Result of `inverseWithDeterminant`.
public struct InverseWithDeterminant: Sendable, Equatable {
    public let inverse: [Rational]
    public let determinant: Integer128
}

/// Result of `rankNullity`.
public struct RankNullity: Sendable, Equatable {
    public let rank: Int
    public let nullity: Int
}

/// Result of `solveGeneral`: one solution and a basis of the null space.
public struct GeneralSolution: Sendable, Equatable {
    public let particular: [Rational]
    public let basis: [Rational]
}

/// Result of `residualExact`: the residual and its squared length.
public struct Residual: Sendable, Equatable {
    public let residual: [Rational]
    public let squaredNorm: Rational
}
