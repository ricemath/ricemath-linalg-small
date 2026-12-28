<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/**
 * Exact linear algebra through the C library. Inputs have no physical units.
 * A matrix is a flat PHP array of integers in row order.
 */
final class LinalgSmall
{
    private const MAX_OUTPUT = 1 << 24;

    private function __construct()
    {
    }

    /**
     * Find the determinant. The empty determinant is 1.
     *
     * @param list<int> $a entries in row order
     */
    public static function determinant(array $a, int $n): Integer128
    {
        self::shape($a, $n, $n);
        $ffi = Native::ffi();
        $result = $ffi->new('rm_linalgsmall_integer[1]');
        $detail = $ffi->new('rm_linalgsmall_detail[1]');
        $work = self::work(count($a));
        $status = $ffi->rm_linalgsmall_determinant(self::matrix($a, $n, $n), $work[0], $result, $detail);
        self::check($status, $detail);
        return Native::integer($result[0]);
    }

    /**
     * Solve A x = b exactly.
     *
     * @param list<int> $a
     * @param list<int> $b
     */
    public static function solve(array $a, int $n, array $b): Solution
    {
        self::shape($a, $n, $n);
        $ffi = Native::ffi();
        $result = $ffi->new('rm_linalgsmall_integer[1]');
        $detail = $ffi->new('rm_linalgsmall_detail[1]');
        $out = self::integersOut($n);
        $input = Native::pair('rm_linalgsmall_input', Native::int64Array($b, 'b'), count($b));
        $work = self::work(count($a) + 2 * $n);
        $status = $ffi->rm_linalgsmall_solve(self::matrix($a, $n, $n), $input, $work[0], $out[0], $result, $detail);
        self::check($status, $detail);
        return new Solution(self::integers($out[1], $n), Native::integer($result[0]));
    }

    /**
     * Find the adjugate, also for a singular matrix.
     *
     * @param list<int> $a
     * @return list<Integer128>
     */
    public static function adjugate(array $a, int $n): array
    {
        self::shape($a, $n, $n);
        $ffi = Native::ffi();
        $detail = $ffi->new('rm_linalgsmall_detail[1]');
        $out = self::integersOut(count($a));
        $work = self::work(2 * count($a));
        $status = $ffi->rm_linalgsmall_adjugate(self::matrix($a, $n, $n), $work[0], $out[0], $detail);
        self::check($status, $detail);
        return self::integers($out[1], count($a));
    }

    /**
     * Count the independent rows over the rationals.
     *
     * @param list<int> $a
     */
    public static function rank(array $a, int $rows, int $columns): int
    {
        self::shape($a, $rows, $columns);
        $ffi = Native::ffi();
        $result = $ffi->new('size_t[1]');
        $detail = $ffi->new('rm_linalgsmall_detail[1]');
        $work = self::work(count($a));
        $status = $ffi->rm_linalgsmall_rank(self::matrix($a, $rows, $columns), $work[0], $result, $detail);
        self::check($status, $detail);
        return (int) $result[0];
    }

    /**
     * Reduce a matrix to reduced row echelon form with exact fractions.
     *
     * @param list<int> $a
     */
    public static function rref(array $a, int $rows, int $columns): RowReduction
    {
        self::shape($a, $rows, $columns);
        $ffi = Native::ffi();
        $result = $ffi->new('size_t[1]');
        $detail = $ffi->new('rm_linalgsmall_detail[1]');
        $out = self::rationalsOut(count($a));
        $work = self::work(2 * count($a));
        $status = $ffi->rm_linalgsmall_rref(
            self::matrix($a, $rows, $columns),
            $work[0],
            $out[0],
            $result,
            $detail,
        );
        self::check($status, $detail);
        return new RowReduction(self::rationals($out[1], count($a)), (int) $result[0]);
    }

    /**
     * Find the coefficients of det(x I - A), highest power first.
     *
     * @param list<int> $a
     * @return list<Integer128>
     */
    public static function characteristicPolynomial(array $a, int $n): array
    {
        self::shape($a, $n, $n);
        $ffi = Native::ffi();
        $detail = $ffi->new('rm_linalgsmall_detail[1]');
        $out = self::integersOut($n + 1);
        $work = self::work(2 * count($a) + $n + 1);
        $status = $ffi->rm_linalgsmall_characteristic_polynomial(
            self::matrix($a, $n, $n),
            $work[0],
            $out[0],
            $detail,
        );
        self::check($status, $detail);
        return self::integers($out[1], $n + 1);
    }

    /**
     * Find the exact inverse of a square matrix.
     *
     * @param list<int> $a
     * @return list<Rational>
     */
    public static function inverse(array $a, int $n): array
    {
        return self::space('inverse', $a, $n, $n, $n * $n)->values;
    }

    /**
     * Find the inverse and the determinant of a square matrix.
     *
     * @param list<int> $a
     */
    public static function inverseWithDeterminant(array $a, int $n): InverseWithDeterminant
    {
        $all = self::space('inverse_with_determinant', $a, $n, $n, $n * $n + 1)->values;
        return new InverseWithDeterminant(array_slice($all, 0, -1), $all[count($all) - 1]->numerator);
    }

    /**
     * Raise a square matrix to an integer power. A negative power uses the inverse.
     *
     * @param list<int> $a
     * @return list<Rational>
     */
    public static function matrixPower(array $a, int $n, int $power): array
    {
        return self::space('matrix_power', $a, $n, $n, $n * $n, param: $power)->values;
    }

    /**
     * Find the sum of the diagonal of a square matrix.
     *
     * @param list<int> $a
     */
    public static function trace(array $a, int $n): Integer128
    {
        return self::space('trace', $a, $n, $n, 1)->values[0]->numerator;
    }

    /**
     * Find the transpose of a matrix.
     *
     * @param list<int> $a
     * @return list<Integer128>
     */
    public static function transpose(array $a, int $rows, int $columns): array
    {
        return self::wholes(self::space('transpose', $a, $rows, $columns, $rows * $columns));
    }

    /**
     * Multiply a rows by k matrix by a k by columns matrix.
     *
     * @param list<int> $a
     * @param list<int> $b
     * @return list<Integer128>
     */
    public static function multiply(array $a, int $rows, int $k, array $b, int $columns): array
    {
        self::dimension($columns, 'columns');
        return self::wholes(self::space('multiply', $a, $rows, $k, $rows * $columns, $b, null, $columns));
    }

    /**
     * Make the n by n identity matrix.
     *
     * @return list<Integer128>
     */
    public static function identity(int $n): array
    {
        self::dimension($n, 'n');
        return self::wholes(self::space('identity', [], 0, 0, $n * $n, param: $n));
    }

    /**
     * Test if a square matrix equals its transpose.
     *
     * @param list<int> $a
     */
    public static function isSymmetric(array $a, int $n): bool
    {
        return self::space('is_symmetric', $a, $n, $n, 0)->count === 1;
    }

    /**
     * Test exactly if a square matrix is symmetric and positive definite.
     *
     * @param list<int> $a
     */
    public static function isPositiveDefiniteExact(array $a, int $n): bool
    {
        return self::space('is_positive_definite_exact', $a, $n, $n, 0)->count === 1;
    }

    /**
     * Find a basis of the null space. Its vectors are rows of the result.
     *
     * @param list<int> $a
     */
    public static function nullspace(array $a, int $rows, int $columns): Counted
    {
        return self::space('nullspace', $a, $rows, $columns, $columns * $columns);
    }

    /**
     * Find a null space basis of whole numbers with no common factor in a vector.
     *
     * @param list<int> $a
     */
    public static function nullspaceInteger(array $a, int $rows, int $columns): Counted
    {
        return self::space('nullspace_integer', $a, $rows, $columns, $columns * $columns);
    }

    /**
     * Find the pivot columns of a matrix as a basis of its column space.
     *
     * @param list<int> $a
     */
    public static function columnSpace(array $a, int $rows, int $columns): Counted
    {
        return self::space('column_space', $a, $rows, $columns, $rows * $columns);
    }

    /**
     * Find the nonzero rows of the reduced row echelon form as a basis of the row space.
     *
     * @param list<int> $a
     */
    public static function rowSpace(array $a, int $rows, int $columns): Counted
    {
        return self::space('row_space', $a, $rows, $columns, $rows * $columns);
    }

    /**
     * Find the rank and the nullity of a matrix.
     *
     * @param list<int> $a
     */
    public static function rankNullity(array $a, int $rows, int $columns): RankNullity
    {
        $result = self::space('rank_nullity', $a, $rows, $columns, 1);
        return new RankNullity($result->count, (int) $result->values[0]->numerator->toString());
    }

    /**
     * Solve A x = b for every solution. Returns null for an inconsistent system.
     *
     * @param list<int> $a
     * @param list<int> $b
     */
    public static function solveGeneral(array $a, int $rows, int $columns, array $b): ?GeneralSolution
    {
        $result = self::space('solve_general', $a, $rows, $columns, $columns + $columns * $columns, $b);
        if ($result->count === 0) {
            return null;
        }
        return new GeneralSolution(
            array_slice($result->values, 0, $columns),
            array_slice($result->values, $columns),
        );
    }

    /**
     * Find the exact least-squares solution of A x = b for a matrix of full column rank.
     *
     * @param list<int> $a
     * @param list<int> $b
     * @return list<Rational>
     */
    public static function leastSquaresExact(array $a, int $rows, int $columns, array $b): array
    {
        return self::space('least_squares_exact', $a, $rows, $columns, $columns, $b)->values;
    }

    /**
     * Find the residual b - A x and its squared length.
     *
     * @param list<int> $a
     * @param list<int> $b
     * @param list<Rational> $x
     */
    public static function residualExact(array $a, int $rows, int $columns, array $b, array $x): Residual
    {
        $all = self::space('residual_exact', $a, $rows, $columns, $rows + 1, $b, $x)->values;
        return new Residual(array_slice($all, 0, -1), $all[count($all) - 1]);
    }

    /**
     * Find the exact matrix of the projection onto the column space.
     *
     * @param list<int> $a
     * @return list<Rational>
     */
    public static function projectionMatrix(array $a, int $rows, int $columns): array
    {
        return self::space('projection_matrix', $a, $rows, $columns, $rows * $rows)->values;
    }

    private static function dimension(int $value, string $name): void
    {
        if ($value < 0) {
            throw new LinalgException(ErrorKind::Input, $name, 'must be nonnegative');
        }
    }

    /** @param array<int, mixed> $a */
    private static function shape(array $a, int $rows, int $columns): void
    {
        self::dimension($rows, 'rows');
        self::dimension($columns, 'columns');
        if ($rows * $columns !== count($a)) {
            throw new LinalgException(ErrorKind::Length, 'a', 'wrong length');
        }
    }

    /** @param array<int, mixed> $a */
    private static function matrix(array $a, int $rows, int $columns): \FFI\CData
    {
        return Native::matrix(Native::int64Array($a, 'a'), count($a), $rows, $columns);
    }

    /** Make a work buffer of 16 bytes for each unit, and 15 more bytes for the alignment. */
    private static function work(int $units): \FFI\CData
    {
        $size = 16 * $units + 15;
        $bytes = Native::ffi()->new('uint8_t[' . $size . ']');
        $buffer = Native::ffi()->new('rm_linalgsmall_buffer[1]');
        $buffer[0]->data = $bytes;
        $buffer[0]->len = $size;
        // The buffer value keeps the bytes alive: store them in a property of a holder.
        return new WorkHolder($buffer, $bytes) instanceof WorkHolder ? $buffer : $buffer;
    }

    private static function check(int $status, \FFI\CData $detail): void
    {
        if ($status !== 0) {
            throw Native::error($detail[0]);
        }
    }
}
