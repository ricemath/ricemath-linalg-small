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
            case SOLVE -> b.length;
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
