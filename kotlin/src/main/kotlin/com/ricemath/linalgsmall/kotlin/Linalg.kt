package com.ricemath.linalgsmall.kotlin

import com.ricemath.linalgsmall.LinalgSmall as Java

/** Error of a call. Read `kind()`, `argument()` and `reason()`. */
typealias LinalgException = com.ricemath.linalgsmall.LinalgException

/** A signed 128-bit integer. Call `value()` for its exact `BigInteger`. */
typealias Integer128 = Java.Integer128

/** A reduced fraction with `numerator` and positive `denominator`. */
typealias Rational = Java.Rational

/** Result of [Linalg.solve]: `numerators` and one positive common `denominator`. */
typealias Solution = Java.Solution

/** Result of [Linalg.rref]: `values` and `rank`. */
typealias RowReduction = Java.RowReduction

/** Result with `values` and a `count` (vectors in a basis). */
typealias Counted = Java.Counted

/** Result of [Linalg.inverseWithDeterminant]: `inverse` and `determinant`. */
typealias InverseWithDeterminant = Java.InverseWithDeterminant

/** Result of [Linalg.rankNullity]: `rank` and `nullity`. */
typealias RankNullity = Java.RankNullity

/** Result of [Linalg.solveGeneral]: `particular` and `basis`. */
typealias GeneralSolution = Java.GeneralSolution

/** Result of [Linalg.residualExact]: `residual` and `squaredNorm`. */
typealias Residual = Java.Residual

/**
 * Exact linear algebra for small integer matrices.
 * Each function calls the Java package. This layer does no calculation.
 * Matrices are flat `LongArray` values in row order. Each function throws [LinalgException]
 * for invalid input, a wrong length or an overflow. All values have no physical units.
 */
object Linalg {

    /** Find the exact determinant. The empty determinant is 1. */
    fun determinant(a: LongArray, n: Int): Integer128 = Java.determinant(a, n)

    /** Solve `A x = b` exactly. Fails when the matrix is singular. */
    fun solve(a: LongArray, n: Int, b: LongArray): Solution = Java.solve(a, n, b)

    /** Find the adjugate matrix in row order. */
    fun adjugate(a: LongArray, n: Int): List<Integer128> = Java.adjugate(a, n)

    /** Find the rank. */
    fun rank(a: LongArray, rows: Int, columns: Int): Long = Java.rank(a, rows, columns)

    /** Find the reduced row echelon form with exact fractions. */
    fun rref(a: LongArray, rows: Int, columns: Int): RowReduction = Java.rref(a, rows, columns)

    /** Find the coefficients of det(x I - A), highest power first. */
    fun characteristicPolynomial(a: LongArray, n: Int): List<Integer128> = Java.characteristicPolynomial(a, n)

    /** Find the exact inverse in row order. */
    fun inverse(a: LongArray, n: Int): List<Rational> = Java.inverse(a, n)

    /** Find the exact inverse and the determinant. */
    fun inverseWithDeterminant(a: LongArray, n: Int): InverseWithDeterminant = Java.inverseWithDeterminant(a, n)

    /** Raise a square matrix to an integer power. The default power is 2. */
    fun matrixPower(a: LongArray, n: Int, power: Long = 2): List<Rational> = Java.matrixPower(a, n, power)

    /** Find the sum of the diagonal. */
    fun trace(a: LongArray, n: Int): Integer128 = Java.trace(a, n)

    /** Find the transpose in row order. */
    fun transpose(a: LongArray, rows: Int, columns: Int): List<Integer128> = Java.transpose(a, rows, columns)

    /** Multiply a `rows` by `k` matrix by a `k` by `columns` matrix. */
    fun multiply(a: LongArray, rows: Int, k: Int, b: LongArray, columns: Int): List<Integer128> = Java.multiply(a, rows, k, b, columns)

    /** Make the identity matrix of size `n`. */
    fun identity(n: Int): List<Integer128> = Java.identity(n)

    /** Tell if the matrix equals its transpose. */
    fun isSymmetric(a: LongArray, n: Int): Boolean = Java.isSymmetric(a, n)

    /** Tell, exactly, if a symmetric matrix is positive definite. */
    fun isPositiveDefiniteExact(a: LongArray, n: Int): Boolean = Java.isPositiveDefiniteExact(a, n)

    /** Find a null space basis; `count` is the number of vectors. */
    fun nullspace(a: LongArray, rows: Int, columns: Int): Counted = Java.nullspace(a, rows, columns)

    /** Find a null space basis with whole numbers; `count` is the number of vectors. */
    fun nullspaceInteger(a: LongArray, rows: Int, columns: Int): Counted = Java.nullspaceInteger(a, rows, columns)

    /** Find a column space basis; `count` is the number of vectors. */
    fun columnSpace(a: LongArray, rows: Int, columns: Int): Counted = Java.columnSpace(a, rows, columns)

    /** Find a row space basis; `count` is the number of vectors. */
    fun rowSpace(a: LongArray, rows: Int, columns: Int): Counted = Java.rowSpace(a, rows, columns)

    /** Find the rank and the nullity. */
    fun rankNullity(a: LongArray, rows: Int, columns: Int): RankNullity = Java.rankNullity(a, rows, columns)

    /** Find all solutions of `A x = b`. Returns `null` when there is none. */
    fun solveGeneral(a: LongArray, rows: Int, columns: Int, b: LongArray): GeneralSolution? = Java.solveGeneral(a, rows, columns, b).orElse(null)

    /** Find the exact least squares solution. */
    fun leastSquaresExact(a: LongArray, rows: Int, columns: Int, b: LongArray): List<Rational> = Java.leastSquaresExact(a, rows, columns, b)

    /** Find the exact residual `b - A x` and its squared length. */
    fun residualExact(a: LongArray, rows: Int, columns: Int, b: LongArray, x: List<Rational>): Residual = Java.residualExact(a, rows, columns, b, x)

    /** Find the exact matrix that projects onto the column space. */
    fun projectionMatrix(a: LongArray, rows: Int, columns: Int): List<Rational> = Java.projectionMatrix(a, rows, columns)
}
