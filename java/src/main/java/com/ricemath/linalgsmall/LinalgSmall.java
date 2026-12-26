package com.ricemath.linalgsmall;

import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemoryLayout;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/** Exact linear algebra through the C library. Inputs have no physical units.
 * All matrices use row order. Each call owns a confined arena and returns Java values.
 * Independent calls can run on different threads.
 */
public final class LinalgSmall {
    private LinalgSmall() {}

    /** A signed 128-bit C integer: high * 2^64 plus the unsigned low word.
     * @param low low word, interpreted as unsigned
     * @param high signed high word
     */
    public record Integer128(long low, long high) {
        /** Convert without rounding. For example, low=-1 and high=-1 gives -1.
         * @return the exact integer; this method does not throw
         */
        public BigInteger value() {
            BigInteger unsigned = BigInteger.valueOf(low & Long.MAX_VALUE);
            if (low < 0) unsigned = unsigned.setBit(63);
            return BigInteger.valueOf(high).shiftLeft(64).add(unsigned);
        }
    }

    /** A reduced C rational with a positive denominator.
     * @param numerator exact numerator
     * @param denominator exact denominator
     */
    public record Rational(Integer128 numerator, Integer128 denominator) {}

    /** Exact solution with one positive common denominator.
     * @param numerators immutable numerators in variable order
     * @param denominator positive common denominator
     */
    public record Solution(List<Integer128> numerators, Integer128 denominator) {
        /** Copy the numerators. A null list throws NullPointerException.
         * @param numerators numerators, for example [3] for 2x=3
         * @param denominator common denominator, for example 2
         */
        public Solution { numerators = List.copyOf(numerators); }
    }

    /** Reduced row echelon form and its rank.
     * @param values immutable reduced fractions in row order
     * @param rank rank over the rationals
     */
    public record RowReduction(List<Rational> values, long rank) {
        /** Copy the fractions. A null list throws NullPointerException.
         * @param values fractions, for example [1/1] for a nonzero 1 by 1 matrix
         * @param rank rank, for example 1
         */
        public RowReduction { values = List.copyOf(values); }
    }

    /** Find the determinant. The empty determinant is 1.
     * Example: determinant(new long[]{3,8,4,6}, 2).value() is -14.
     * @param a signed 64-bit entries in row order
     * @param n square dimension
     * @return exact signed 128-bit determinant
     * @throws LinalgException for invalid input, wrong lengths, or overflow
     */
    public static Integer128 determinant(long[] a, int n) {
        return compute(Operation.DETERMINANT, a, n, n, new long[0]).scalar;
    }

    /** Solve A x = b. The numerators and denominator have no common factor.
     * Example: solve(new long[]{2}, 1, new long[]{3}) gives numerator 3, denominator 2.
     * @param a square matrix in row order
     * @param n square dimension
     * @param b right side, with n entries
     * @return numerators and their positive common denominator
     * @throws LinalgException for invalid input, singular matrix, lengths, or overflow
     */
    public static Solution solve(long[] a, int n, long[] b) {
        var result = compute(Operation.SOLVE, a, n, n, b);
        return new Solution(result.integers, result.scalar);
    }

    /** Find the adjugate, including for a singular matrix.
     * Example: adjugate(new long[]{2}, 1) has the single value 1.
     * @param a square matrix in row order
     * @param n square dimension
     * @return exact adjugate entries in row order
     * @throws LinalgException for invalid input, wrong lengths, or overflow
     */
    public static List<Integer128> adjugate(long[] a, int n) {
        return compute(Operation.ADJUGATE, a, n, n, new long[0]).integers;
    }

    /** Count independent rows over the rationals. Empty matrices have rank zero.
     * Example: rank(new long[]{1,2,2,4}, 2, 2) is 1.
     * @param a rectangular matrix in row order
     * @param rows row count
     * @param columns column count
     * @return rank over the rationals
     * @throws LinalgException for invalid input, wrong lengths, or overflow
     */
    public static long rank(long[] a, int rows, int columns) {
        return compute(Operation.RANK, a, rows, columns, new long[0]).rank;
    }

    /** Reduce a matrix to reduced row echelon form with exact fractions.
     * Example: rref(new long[]{2}, 1, 1) gives [1/1] and rank 1.
     * @param a rectangular matrix in row order
     * @param rows row count
     * @param columns column count
     * @return fractions in row order and rank; zero is 0/1
     * @throws LinalgException for invalid input, wrong lengths, or overflow
     */
    public static RowReduction rref(long[] a, int rows, int columns) {
        var result = compute(Operation.RREF, a, rows, columns, new long[0]);
        return new RowReduction(result.rationals, result.rank);
    }

    /** Find coefficients of det(x I - A), highest power first.
     * Example: characteristicPolynomial(new long[]{2}, 1) gives [1,-2].
     * @param a square matrix in row order
     * @param n square dimension
     * @return n+1 exact coefficients
     * @throws LinalgException for invalid input, wrong lengths, or overflow
     */
    public static List<Integer128> characteristicPolynomial(long[] a, int n) {
        return compute(Operation.POLYNOMIAL, a, n, n, new long[0]).integers;
    }

    /** Exact fractions of a space function and its main count.
     * @param values immutable fractions in row order
     * @param count the rank, the nullity, the vector count or a flag, by function
     */
    public record Counted(List<Rational> values, long count) {
        /** Copy the fractions. A null list throws NullPointerException.
         * @param values fractions, for example [1/1]
         * @param count main count, for example 1
         */
        public Counted { values = List.copyOf(values); }
    }

    /** The inverse of a matrix and its determinant.
     * @param inverse immutable fractions in row order
     * @param determinant exact determinant
     */
    public record InverseWithDeterminant(List<Rational> inverse, Integer128 determinant) {
        /** Copy the fractions. A null list throws NullPointerException.
         * @param inverse fractions, for example [1/2]
         * @param determinant determinant, for example 2
         */
        public InverseWithDeterminant { inverse = List.copyOf(inverse); }
    }

    /** The rank and the nullity of a matrix.
     * @param rank rank over the rationals
     * @param nullity column count minus the rank
     */
    public record RankNullity(long rank, long nullity) {}

    /** All solutions of A x = b: one particular solution and a null space basis.
     * @param particular immutable fractions, one for each column
     * @param basis immutable null space basis, one row for each basis vector
     */
    public record GeneralSolution(List<Rational> particular, List<Rational> basis) {
        /** Copy the fractions. A null list throws NullPointerException.
         * @param particular fractions, for example [3/2]
         * @param basis fractions, for example []
         */
        public GeneralSolution {
            particular = List.copyOf(particular);
            basis = List.copyOf(basis);
        }
    }

    /** The residual b - A x and its squared length.
     * @param residual immutable fractions, one for each row
     * @param squaredNorm sum of the squares of the residual
     */
    public record Residual(List<Rational> residual, Rational squaredNorm) {
        /** Copy the fractions. A null list throws NullPointerException.
         * @param residual fractions, for example [0/1]
         * @param squaredNorm squared length, for example 0/1
         */
        public Residual { residual = List.copyOf(residual); }
    }

    /** Find the exact inverse of a square matrix.
     * Example: inverse(new long[]{2,1,5,3}, 2) starts with 3/1.
     * @param a square matrix in row order
     * @param n square dimension
     * @return n by n fractions in row order
     * @throws LinalgException when the matrix is not square or is singular, or a value overflows
     */
    public static List<Rational> inverse(long[] a, int n) {
        return space(Space.INVERSE, a, n, n, (long) n * n, null, null, 0).values();
    }

    /** Find the inverse and the determinant of a square matrix.
     * Example: inverseWithDeterminant(new long[]{2}, 1) gives [1/2] and 2.
     * @param a square matrix in row order
     * @param n square dimension
     * @return the inverse and the determinant
     * @throws LinalgException when the matrix is not square or is singular, or a value overflows
     */
    public static InverseWithDeterminant inverseWithDeterminant(long[] a, int n) {
        var all = space(Space.INVERSE_WITH_DETERMINANT, a, n, n, (long) n * n + 1, null, null, 0).values();
        return new InverseWithDeterminant(all.subList(0, all.size() - 1), all.get(all.size() - 1).numerator());
    }

    /** Raise a square matrix to an integer power. A negative power uses the inverse.
     * Example: matrixPower(new long[]{1,1,0,1}, 2, 2) is [1,2,0,1].
     * @param a square matrix in row order
     * @param n square dimension
     * @param power the power
     * @return n by n fractions in row order
     * @throws LinalgException when the matrix is not square, a negative power meets a singular matrix, or a value overflows
     */
    public static List<Rational> matrixPower(long[] a, int n, long power) {
        return space(Space.MATRIX_POWER, a, n, n, (long) n * n, null, null, power).values();
    }

    /** Find the sum of the diagonal of a square matrix.
     * Example: trace(new long[]{1,2,3,4}, 2) is 5.
     * @param a square matrix in row order
     * @param n square dimension
     * @return the trace
     * @throws LinalgException when the matrix is not square, or a value overflows
     */
    public static Integer128 trace(long[] a, int n) {
        return space(Space.TRACE, a, n, n, 1, null, null, 0).values().get(0).numerator();
    }

    /** Find the transpose of a matrix.
     * Example: transpose(new long[]{1,2,3,4,5,6}, 2, 3) is [1,4,2,5,3,6].
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @return columns by rows entries in row order
     * @throws LinalgException when a length is wrong
     */
    public static List<Integer128> transpose(long[] a, int rows, int columns) {
        return wholes(space(Space.TRANSPOSE, a, rows, columns, (long) rows * columns, null, null, 0));
    }

    /** Multiply a rows by k matrix by a k by columns matrix.
     * Example: multiply(new long[]{1,2}, 1, 2, new long[]{3,4}, 1) is [11].
     * @param a left matrix in row order
     * @param rows row count of a
     * @param k column count of a and row count of b
     * @param b right matrix in row order
     * @param columns column count of b
     * @return rows by columns entries in row order
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static List<Integer128> multiply(long[] a, int rows, int k, long[] b, int columns) {
        dimension(columns, "columns");
        return wholes(space(Space.MULTIPLY, a, rows, k, (long) rows * columns, b, null, columns));
    }

    /** Make the n by n identity matrix.
     * Example: identity(2) is [1,0,0,1].
     * @param n dimension
     * @return n by n entries in row order
     * @throws LinalgException when the dimension is negative
     */
    public static List<Integer128> identity(int n) {
        dimension(n, "n");
        return wholes(space(Space.IDENTITY, new long[0], 0, 0, (long) n * n, null, null, n));
    }

    /** Test if a square matrix equals its transpose.
     * Example: isSymmetric(new long[]{1,2,2,1}, 2) is true.
     * @param a square matrix in row order
     * @param n square dimension
     * @return true when the matrix is symmetric
     * @throws LinalgException when the matrix is not square
     */
    public static boolean isSymmetric(long[] a, int n) {
        return space(Space.IS_SYMMETRIC, a, n, n, 0, null, null, 0).count() == 1;
    }

    /** Test exactly if a square matrix is symmetric and positive definite.
     * Example: isPositiveDefiniteExact(new long[]{2,0,0,2}, 2) is true.
     * @param a square matrix in row order
     * @param n square dimension
     * @return true when all leading minors are above zero
     * @throws LinalgException when the matrix is not square, or a value overflows
     */
    public static boolean isPositiveDefiniteExact(long[] a, int n) {
        return space(Space.IS_POSITIVE_DEFINITE_EXACT, a, n, n, 0, null, null, 0).count() == 1;
    }

    /** Find a basis of the null space. Its vectors are rows of the result.
     * Example: nullspace(new long[]{1,1}, 1, 2).count() is 1.
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @return the basis fractions and the nullity
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static Counted nullspace(long[] a, int rows, int columns) {
        return space(Space.NULLSPACE, a, rows, columns, (long) columns * columns, null, null, 0);
    }

    /** Find a null space basis of whole numbers with no common factor in a vector.
     * Example: nullspaceInteger(new long[]{1,1}, 1, 2) has the vector [-1,1].
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @return the basis (all denominators are 1) and the nullity
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static Counted nullspaceInteger(long[] a, int rows, int columns) {
        return space(Space.NULLSPACE_INTEGER, a, rows, columns, (long) columns * columns, null, null, 0);
    }

    /** Find the pivot columns of a matrix as a basis of its column space.
     * Example: columnSpace(new long[]{1,2,2,4}, 2, 2).count() is 1.
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @return the basis vectors (one for each rank, denominators 1) and the rank
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static Counted columnSpace(long[] a, int rows, int columns) {
        return space(Space.COLUMN_SPACE, a, rows, columns, (long) rows * columns, null, null, 0);
    }

    /** Find the nonzero rows of the reduced row echelon form as a basis of the row space.
     * Example: rowSpace(new long[]{1,2,2,4}, 2, 2).count() is 1.
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @return the basis vectors (one for each rank) and the rank
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static Counted rowSpace(long[] a, int rows, int columns) {
        return space(Space.ROW_SPACE, a, rows, columns, (long) rows * columns, null, null, 0);
    }

    /** Find the rank and the nullity of a matrix.
     * Example: rankNullity(new long[]{1,2,2,4}, 2, 2) is rank 1, nullity 1.
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @return the rank and the nullity
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static RankNullity rankNullity(long[] a, int rows, int columns) {
        var result = space(Space.RANK_NULLITY, a, rows, columns, 1, null, null, 0);
        return new RankNullity(result.count(), result.values().get(0).numerator().value().longValueExact());
    }

    /** Solve A x = b for every solution: one particular solution and a null space basis.
     * Example: solveGeneral(new long[]{2}, 1, 1, new long[]{3}) has the particular solution 3/2.
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @param b right side, with rows entries
     * @return empty for an inconsistent system, else the solution
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static Optional<GeneralSolution> solveGeneral(long[] a, int rows, int columns, long[] b) {
        var result = space(Space.SOLVE_GENERAL, a, rows, columns, columns + (long) columns * columns, b, null, 0);
        if (result.count() == 0) return Optional.empty();
        var all = result.values();
        return Optional.of(new GeneralSolution(all.subList(0, columns), all.subList(columns, all.size())));
    }

    /** Find the exact least-squares solution of A x = b for a matrix of full column rank.
     * Example: leastSquaresExact(new long[]{1,1}, 2, 1, new long[]{1,3}) is [2/1].
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @param b right side, with rows entries
     * @return one fraction for each column
     * @throws LinalgException when the rank is not full, a length is wrong, or a value overflows
     */
    public static List<Rational> leastSquaresExact(long[] a, int rows, int columns, long[] b) {
        return space(Space.LEAST_SQUARES_EXACT, a, rows, columns, columns, b, null, 0).values();
    }

    /** Find the residual b - A x and its squared length.
     * Example: residualExact(new long[]{1}, 1, 1, new long[]{3}, List.of(rational of 2/1)) is [1/1] with norm 1/1.
     * @param a matrix in row order
     * @param rows row count
     * @param columns column count
     * @param b right side, with rows entries
     * @param x one fraction for each column
     * @return the residual and its squared norm
     * @throws LinalgException when a length is wrong, or a value overflows
     */
    public static Residual residualExact(long[] a, int rows, int columns, long[] b, List<Rational> x) {
        if (x == null) throw new LinalgException(LinalgException.Kind.NULL_POINTER, "x", "must not be null");
        var all = space(Space.RESIDUAL_EXACT, a, rows, columns, rows + 1L, b, x, 0).values();
        return new Residual(all.subList(0, all.size() - 1), all.get(all.size() - 1));
    }

    /** Find the exact matrix of the projection onto the column space.
     * Example: projectionMatrix(new long[]{1,0}, 2, 1) is [1,0,0,0].
     * @param a matrix in row order, with full column rank
     * @param rows row count
     * @param columns column count
     * @return rows by rows fractions in row order
     * @throws LinalgException when the rank is not full, a length is wrong, or a value overflows
     */
    public static List<Rational> projectionMatrix(long[] a, int rows, int columns) {
        return space(Space.PROJECTION_MATRIX, a, rows, columns, (long) rows * rows, null, null, 0).values();
    }

    private enum Space {
        INVERSE, INVERSE_WITH_DETERMINANT, MATRIX_POWER, TRACE, TRANSPOSE, MULTIPLY, IDENTITY, IS_SYMMETRIC,
        IS_POSITIVE_DEFINITE_EXACT, NULLSPACE, NULLSPACE_INTEGER, COLUMN_SPACE, ROW_SPACE, RANK_NULLITY,
        SOLVE_GENERAL, LEAST_SQUARES_EXACT, RESIDUAL_EXACT, PROJECTION_MATRIX
    }

    private static List<Integer128> wholes(Counted result) {
        return result.values().stream().map(Rational::numerator).toList();
    }

    // Lazy initialization, as for Native: the handles of the rm_python_ functions.
    private static final class SpaceNative {
        static final MethodHandle[] CALLS = calls();

        // FFM requires this restricted entry point. All 18 functions have one C shape.
        @SuppressWarnings("restricted")
        private static MethodHandle[] calls() {
            var lookup = NativeLibrary.load();
            var address = ValueLayout.ADDRESS;
            var handles = new MethodHandle[Space.values().length];
            for (Space space : Space.values()) {
                String symbol = "rm_python_" + space.name().toLowerCase(java.util.Locale.ROOT);
                var entry = lookup.find(symbol).orElseThrow(() -> new UnsatisfiedLinkError("Missing C function " + symbol));
                handles[space.ordinal()] = Native.LINKER.downcallHandle(entry, FunctionDescriptor.of(ValueLayout.JAVA_INT,
                    Native.MATRIX, Native.PAIR, Native.PAIR, ValueLayout.JAVA_LONG, Native.PAIR, address, address));
            }
            return handles;
        }
    }

    private static Counted space(Space op, long[] a, int rows, int columns, long capacity, long[] b, List<Rational> x, long param) {
        dimension(rows, "rows");
        dimension(columns, "columns");
        if (a == null) throw new LinalgException(LinalgException.Kind.NULL_POINTER, "a", "must not be null");
        long[] second = b == null ? new long[0] : b;
        if ((long) rows * columns != a.length) throw new LinalgException(LinalgException.Kind.LENGTH, "a", "wrong length");
        if (capacity < 0 || capacity > (1L << 24)) throw new LinalgException(LinalgException.Kind.OVERFLOW, "out", "size overflow");
        int given = x == null ? 0 : x.size();
        try (Arena arena = Arena.ofConfined()) {
            var matrix = arena.allocate(Native.MATRIX);
            matrix.set(ValueLayout.ADDRESS, 0, copy(arena, a));
            putSize(matrix, ValueLayout.ADDRESS.byteSize(), a.length);
            putSize(matrix, ValueLayout.ADDRESS.byteSize() + Native.SIZE.byteSize(), rows);
            putSize(matrix, ValueLayout.ADDRESS.byteSize() + 2 * Native.SIZE.byteSize(), columns);
            var xs = arena.allocate(Math.max(1, 32L * given), 8);
            for (int i = 0; i < given; i++) {
                var v = x.get(i);
                xs.set(ValueLayout.JAVA_LONG, 32L * i, v.numerator().low());
                xs.set(ValueLayout.JAVA_LONG, 32L * i + 8, v.numerator().high());
                xs.set(ValueLayout.JAVA_LONG, 32L * i + 16, v.denominator().low());
                xs.set(ValueLayout.JAVA_LONG, 32L * i + 24, v.denominator().high());
            }
            var output = arena.allocate(Math.max(1, 32 * capacity), 8);
            var counts = arena.allocate(2 * Native.SIZE.byteSize(), 8);
            var detail = arena.allocate(132, 4);
            List<Object> arguments = new ArrayList<>();
            arguments.add(matrix);
            arguments.add(pair(arena, copy(arena, second), second.length));
            arguments.add(pair(arena, xs, given));
            arguments.add(param);
            arguments.add(pair(arena, output, capacity));
            arguments.add(counts);
            arguments.add(detail);
            int status = invoke(SpaceNative.CALLS[op.ordinal()], arguments);
            if (status != 0) {
                int kind = detail.get(ValueLayout.JAVA_INT, 0);
                LinalgException.Kind category = switch (kind) {
                    case 1 -> LinalgException.Kind.INPUT;
                    case 2 -> LinalgException.Kind.LENGTH;
                    case 3 -> LinalgException.Kind.OVERFLOW;
                    case 4 -> LinalgException.Kind.NULL_POINTER;
                    default -> LinalgException.Kind.INTERNAL;
                };
                throw new LinalgException(category, detail.getString(4), detail.getString(36));
            }
            long written = getSize(counts, Native.SIZE.byteSize());
            var values = new ArrayList<Rational>();
            for (long i = 0; i < written; i++) {
                values.add(new Rational(integer(output, 32 * i), integer(output, 32 * i + 16)));
            }
            return new Counted(values, getSize(counts, 0));
        }
    }

    private enum Operation { DETERMINANT, SOLVE, ADJUGATE, RANK, RREF, POLYNOMIAL }

    private record Result(Integer128 scalar, List<Integer128> integers, List<Rational> rationals, long rank) {}

    // Lazy initialization lets Java validate arguments before loading native code.
    private static final class Native {
        static final Linker LINKER = Linker.nativeLinker();
        static final ValueLayout SIZE = (ValueLayout) LINKER.canonicalLayouts().get("size_t");
        static final MemoryLayout PAIR = MemoryLayout.structLayout(ValueLayout.ADDRESS, SIZE);
        static final MemoryLayout MATRIX = MemoryLayout.structLayout(ValueLayout.ADDRESS, SIZE, SIZE, SIZE);
        static final MethodHandle[] CALLS = calls();

        // FFM requires this restricted entry point. Layouts follow the generated C header.
        @SuppressWarnings("restricted")
        private static MethodHandle[] calls() {
            var lookup = NativeLibrary.load();
            var address = ValueLayout.ADDRESS;
            String[] names = {"determinant", "solve", "adjugate", "rank", "rref", "characteristic_polynomial"};
            MemoryLayout[][] arguments = {
                {MATRIX, PAIR, address, address},
                {MATRIX, PAIR, PAIR, PAIR, address, address},
                {MATRIX, PAIR, PAIR, address},
                {MATRIX, PAIR, address, address},
                {MATRIX, PAIR, PAIR, address, address},
                {MATRIX, PAIR, PAIR, address}
            };
            var handles = new MethodHandle[names.length];
            for (int i = 0; i < names.length; i++) {
                String symbol = "rm_linalgsmall_" + names[i];
                var entry = lookup.find(symbol).orElseThrow(() -> new UnsatisfiedLinkError("Missing C function " + symbol));
                handles[i] = LINKER.downcallHandle(entry, FunctionDescriptor.of(ValueLayout.JAVA_INT, arguments[i]));
            }
            return handles;
        }
    }

    private static Result compute(Operation op, long[] a, int rows, int columns, long[] b) {
        dimension(rows, "rows");
        dimension(columns, "columns");
        if (a == null) throw new LinalgException(LinalgException.Kind.NULL_POINTER, "a", "must not be null");
        if (b == null) throw new LinalgException(LinalgException.Kind.NULL_POINTER, "b", "must not be null");
        // Bound output and scratch by actual input lengths. C checks shape before use.
        long count = switch (op) {
            case SOLVE -> rows;
            case ADJUGATE, RREF -> a.length;
            case POLYNOMIAL -> (long) rows + 1;
            default -> 0;
        };
        // A malformed huge dimension must be rejected before allocating its output.
        if ((long) rows * columns != a.length) {
            throw new LinalgException(LinalgException.Kind.LENGTH, "a", "wrong length");
        }
        long workUnits = switch (op) {
            case SOLVE -> (long) a.length + 2L * rows;
            case ADJUGATE, RREF -> 2L * a.length;
            case POLYNOMIAL -> 2L * a.length + rows + 1;
            default -> a.length;
        };
        try (Arena arena = Arena.ofConfined()) {
            var matrix = arena.allocate(Native.MATRIX);
            matrix.set(ValueLayout.ADDRESS, 0, copy(arena, a));
            putSize(matrix, ValueLayout.ADDRESS.byteSize(), a.length);
            putSize(matrix, ValueLayout.ADDRESS.byteSize() + Native.SIZE.byteSize(), rows);
            putSize(matrix, ValueLayout.ADDRESS.byteSize() + 2 * Native.SIZE.byteSize(), columns);
            var work = pair(arena, arena.allocate(16 * workUnits + 15, 16), 16 * workUnits + 15);
            var output = arena.allocate(Math.max(1, count * (op == Operation.RREF ? 32 : 16)), 8);
            var out = pair(arena, output, count);
            var scalar = arena.allocate(16, 8);
            var detail = arena.allocate(132, 4);
            List<Object> arguments = new ArrayList<>();
            arguments.add(matrix);
            if (op == Operation.SOLVE) arguments.add(pair(arena, copy(arena, b), b.length));
            arguments.add(work);
            if (op == Operation.SOLVE || op == Operation.ADJUGATE || op == Operation.RREF || op == Operation.POLYNOMIAL) arguments.add(out);
            if (op == Operation.DETERMINANT || op == Operation.SOLVE || op == Operation.RANK || op == Operation.RREF) arguments.add(scalar);
            arguments.add(detail);
            int status = invoke(Native.CALLS[op.ordinal()], arguments);
            if (status != 0) {
                int kind = detail.get(ValueLayout.JAVA_INT, 0);
                LinalgException.Kind category = switch (kind) {
                    case 1 -> LinalgException.Kind.INPUT;
                    case 2 -> LinalgException.Kind.LENGTH;
                    case 3 -> LinalgException.Kind.OVERFLOW;
                    case 4 -> LinalgException.Kind.NULL_POINTER;
                    default -> LinalgException.Kind.INTERNAL;
                };
                throw new LinalgException(category, detail.getString(4), detail.getString(36));
            }
            var integers = new ArrayList<Integer128>();
            var rationals = new ArrayList<Rational>();
            for (long i = 0; i < count; i++) {
                if (op == Operation.RREF) rationals.add(new Rational(integer(output, 32 * i), integer(output, 32 * i + 16)));
                else integers.add(integer(output, 16 * i));
            }
            long rank = op == Operation.RANK || op == Operation.RREF ? getSize(scalar, 0) : 0;
            return new Result(integer(scalar, 0), List.copyOf(integers), List.copyOf(rationals), rank);
        }
    }

    private static void dimension(int value, String name) {
        if (value < 0) throw new LinalgException(LinalgException.Kind.INPUT, name, "must be nonnegative");
    }

    private static int invoke(MethodHandle call, List<Object> arguments) {
        try { return (int) call.invokeWithArguments(arguments); }
        catch (RuntimeException | Error error) { throw error; }
        catch (Throwable error) { throw new IllegalStateException("Cannot call C library", error); }
    }

    private static MemorySegment copy(Arena arena, long[] values) {
        // Allocate one byte for empty input; its declared C length remains zero.
        var memory = arena.allocate(Math.max(1, 8L * values.length), 8);
        MemorySegment.copy(values, 0, memory, ValueLayout.JAVA_LONG, 0, values.length);
        return memory;
    }

    private static MemorySegment pair(Arena arena, MemorySegment data, long length) {
        var pair = arena.allocate(Native.PAIR);
        pair.set(ValueLayout.ADDRESS, 0, data);
        putSize(pair, ValueLayout.ADDRESS.byteSize(), length);
        return pair;
    }

    private static void putSize(MemorySegment memory, long offset, long value) {
        if (Native.SIZE instanceof ValueLayout.OfLong layout) memory.set(layout, offset, value);
        else if (Native.SIZE instanceof ValueLayout.OfInt layout) {
            if (value > 0xffff_ffffL) throw new LinalgException(LinalgException.Kind.OVERFLOW, "work", "size overflow");
            memory.set(layout, offset, (int) value);
        } else throw new UnsupportedOperationException("Unsupported C size_t");
    }

    private static long getSize(MemorySegment memory, long offset) {
        if (Native.SIZE instanceof ValueLayout.OfLong layout) return memory.get(layout, offset);
        if (Native.SIZE instanceof ValueLayout.OfInt layout) return Integer.toUnsignedLong(memory.get(layout, offset));
        throw new UnsupportedOperationException("Unsupported C size_t");
    }

    private static Integer128 integer(MemorySegment memory, long offset) {
        return new Integer128(memory.get(ValueLayout.JAVA_LONG, offset), memory.get(ValueLayout.JAVA_LONG, offset + 8));
    }
}
