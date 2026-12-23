using System.Runtime.InteropServices;

namespace RiceMath.LinalgSmall;

/// <summary>A reduced fraction with a positive denominator.</summary>
/// <param name="Numerator">The exact numerator.</param>
/// <param name="Denominator">The exact denominator, above zero.</param>
public readonly record struct Rational(Int128 Numerator, Int128 Denominator);

/// <summary>The exact solution of a linear system with one common denominator.</summary>
/// <param name="Numerators">The numerators, in variable order.</param>
/// <param name="Denominator">The common denominator, above zero.</param>
public readonly record struct Solution(Int128[] Numerators, Int128 Denominator);

/// <summary>A reduced row echelon form and its rank.</summary>
/// <param name="Values">The reduced fractions, in row order.</param>
/// <param name="Rank">The rank over the rational numbers.</param>
public readonly record struct RowReduction(Rational[] Values, long Rank);

/// <summary>
/// Exact linear algebra through the C library. Inputs have no physical units.
/// A matrix is a flat span in row order. Calls with separate inputs can run on many threads.
/// </summary>
public static unsafe class LinalgSmall
{
    static LinalgSmall()
    {
        Loader.Register();
    }

    /// <summary>Find the determinant. The empty determinant is 1.</summary>
    /// <param name="a">Signed 64-bit entries in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>The exact determinant.</returns>
    /// <exception cref="LinalgException">The input is invalid, a length is wrong, or a value overflows.</exception>
    public static Int128 Determinant(ReadOnlySpan<long> a, int n)
    {
        using var call = new Call(a, n, n, 0, 0, 0);
        NativeInteger result = default;
        call.Check(Native.Determinant(call.Matrix, call.Work, &result, call.Detail));
        return ToInt128(result);
    }

    /// <summary>Solve A x = b. The numerators and the denominator have no common factor.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <param name="b">The right side, with n entries.</param>
    /// <returns>The numerators and their positive common denominator.</returns>
    /// <exception cref="LinalgException">The input is invalid, the matrix is singular, a length is wrong, or a value overflows.</exception>
    public static Solution Solve(ReadOnlySpan<long> a, int n, ReadOnlySpan<long> b)
    {
        using var call = new Call(a, n, n, n, 2L * n, 16);
        NativeInput input = call.CopyInput(b);
        NativeInteger result = default;
        call.Check(Native.Solve(call.Matrix, input, call.Work, call.Integers, &result, call.Detail));
        return new Solution(call.ReadIntegers(), ToInt128(result));
    }

    /// <summary>Find the adjugate. A singular matrix is valid.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>The exact adjugate entries in row order.</returns>
    /// <exception cref="LinalgException">The input is invalid, a length is wrong, or a value overflows.</exception>
    public static Int128[] Adjugate(ReadOnlySpan<long> a, int n)
    {
        using var call = new Call(a, n, n, a.Length, a.Length, 16);
        call.Check(Native.Adjugate(call.Matrix, call.Work, call.Integers, call.Detail));
        return call.ReadIntegers();
    }

    /// <summary>Count the independent rows over the rational numbers. An empty matrix has rank 0.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The rank.</returns>
    /// <exception cref="LinalgException">The input is invalid, a length is wrong, or a value overflows.</exception>
    public static long Rank(ReadOnlySpan<long> a, int rows, int columns)
    {
        using var call = new Call(a, rows, columns, 0, 0, 0);
        nuint result = 0;
        call.Check(Native.Rank(call.Matrix, call.Work, &result, call.Detail));
        return checked((long)result);
    }

    /// <summary>Reduce a matrix to reduced row echelon form with exact fractions.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The fractions in row order and the rank. Zero is 0/1.</returns>
    /// <exception cref="LinalgException">The input is invalid, a length is wrong, or a value overflows.</exception>
    public static RowReduction Rref(ReadOnlySpan<long> a, int rows, int columns)
    {
        using var call = new Call(a, rows, columns, a.Length, 2L * a.Length, 32);
        nuint result = 0;
        call.Check(Native.Rref(call.Matrix, call.Work, call.Rationals, &result, call.Detail));
        return new RowReduction(call.ReadRationals(), checked((long)result));
    }

    /// <summary>Find the coefficients of det(x I - A), highest power first.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>The n + 1 exact coefficients.</returns>
    /// <exception cref="LinalgException">The input is invalid, a length is wrong, or a value overflows.</exception>
    public static Int128[] CharacteristicPolynomial(ReadOnlySpan<long> a, int n)
    {
        using var call = new Call(a, n, n, (long)n + 1, (2L * a.Length) + n + 1, 16);
        call.Check(Native.CharacteristicPolynomial(call.Matrix, call.Work, call.Integers, call.Detail));
        return call.ReadIntegers();
    }

    private static Int128 ToInt128(NativeInteger value) => new((ulong)value.High, value.Low);

    // One call owns all its native memory and frees it on every path.
    private sealed class Call : IDisposable
    {
        private readonly List<IntPtr> blocks = [];
        private readonly long outputCount;
        private readonly byte* output;

        internal Call(ReadOnlySpan<long> a, int rows, int columns, long outputCount, long workUnits, int outputSize)
        {
            if (rows < 0)
            {
                throw new LinalgException(LinalgErrorKind.Input, "rows", "must be nonnegative");
            }

            if (columns < 0)
            {
                throw new LinalgException(LinalgErrorKind.Input, "columns", "must be nonnegative");
            }

            // A wrong shape must fail before any output is allocated.
            if ((long)rows * columns != a.Length)
            {
                throw new LinalgException(LinalgErrorKind.Length, "a", "wrong length");
            }

            this.outputCount = outputCount;
            Matrix = new NativeMatrix
            {
                Data = (long*)CopyBlock(a),
                Len = (nuint)a.Length,
                Rows = (nuint)rows,
                Columns = (nuint)columns,
            };
            long workBytes = (16 * (workUnits == 0 ? a.Length : workUnits)) + 15;
            Work = new NativeBuffer { Data = (byte*)Allocate(workBytes), Len = (nuint)workBytes };
            output = (byte*)Allocate(Math.Max(1, outputCount * outputSize));
            Detail = (NativeDetail*)Allocate(sizeof(NativeDetail));
            *Detail = default;
        }

        internal NativeMatrix Matrix { get; }

        internal NativeBuffer Work { get; }

        internal NativeDetail* Detail { get; }

        internal NativeIntegers Integers => new() { Data = (NativeInteger*)output, Len = (nuint)outputCount };

        internal NativeRationals Rationals => new() { Data = (NativeRational*)output, Len = (nuint)outputCount };

        public void Dispose()
        {
            foreach (IntPtr block in blocks)
            {
                NativeMemory.AlignedFree((void*)block);
            }

            blocks.Clear();
        }

        internal NativeInput CopyInput(ReadOnlySpan<long> b) =>
            new() { Data = (long*)CopyBlock(b), Len = (nuint)b.Length };

        internal void Check(int status)
        {
            if (status == 0)
            {
                return;
            }

            ReadOnlySpan<byte> argument = new(Detail->Argument.ToArrayBytes());
            ReadOnlySpan<byte> reason = new(Detail->Reason.ToArrayBytes());
            throw new LinalgException(
                LinalgException.KindFromCode(Detail->Kind),
                LinalgException.Text(argument),
                LinalgException.Text(reason));
        }

        internal Int128[] ReadIntegers()
        {
            var values = new Int128[outputCount];
            for (long i = 0; i < outputCount; i++)
            {
                values[i] = ToInt128(((NativeInteger*)output)[i]);
            }

            return values;
        }

        internal Rational[] ReadRationals()
        {
            var values = new Rational[outputCount];
            for (long i = 0; i < outputCount; i++)
            {
                NativeRational item = ((NativeRational*)output)[i];
                values[i] = new Rational(ToInt128(item.Numerator), ToInt128(item.Denominator));
            }

            return values;
        }

        private void* Allocate(long bytes)
        {
            void* block = NativeMemory.AlignedAlloc((nuint)bytes, 16);
            new Span<byte>(block, checked((int)Math.Min(bytes, int.MaxValue))).Clear();
            blocks.Add((IntPtr)block);
            return block;
        }

        // An empty input still gets a valid block; its C length stays zero.
        private void* CopyBlock(ReadOnlySpan<long> values)
        {
            void* block = Allocate(Math.Max(1, 8L * values.Length));
            values.CopyTo(new Span<long>(block, values.Length));
            return block;
        }
    }
}
