namespace RiceMath.LinalgSmall;

using System.Runtime.InteropServices;

/// <summary>Rationals from an exact space function, and the main count of the function.</summary>
/// <param name="Values">The fractions, in row order.</param>
/// <param name="Count">The rank, the nullity, the number of basis vectors or a flag, by function.</param>
public readonly record struct Counted(Rational[] Values, long Count);

internal static unsafe partial class Native
{
    [LibraryImport(Library, EntryPoint = "rm_python_inverse")]
    internal static partial int Inverse(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_inverse_with_determinant")]
    internal static partial int InverseWithDeterminant(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_matrix_power")]
    internal static partial int MatrixPower(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_trace")]
    internal static partial int Trace(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_transpose")]
    internal static partial int Transpose(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_multiply")]
    internal static partial int Multiply(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_identity")]
    internal static partial int Identity(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_is_symmetric")]
    internal static partial int IsSymmetric(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_is_positive_definite_exact")]
    internal static partial int IsPositiveDefiniteExact(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_nullspace")]
    internal static partial int Nullspace(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_nullspace_integer")]
    internal static partial int NullspaceInteger(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_column_space")]
    internal static partial int ColumnSpace(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_row_space")]
    internal static partial int RowSpace(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_rank_nullity")]
    internal static partial int RankNullity(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_solve_general")]
    internal static partial int SolveGeneral(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_least_squares_exact")]
    internal static partial int LeastSquaresExact(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_residual_exact")]
    internal static partial int ResidualExact(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_python_projection_matrix")]
    internal static partial int ProjectionMatrix(NativeMatrix a, NativeInput b, NativeRationals x, long param, NativeRationals output, nuint* counts, NativeDetail* detail);
}

public static unsafe partial class LinalgSmall
{
    private delegate* managed<NativeMatrix, NativeInput, NativeRationals, long, NativeRationals, nuint*, NativeDetail*, int> Dummy => null;

    // One shared path: the C functions have one shape (matrix, second input, rationals, number).
    private static Counted Run(
        delegate* managed<NativeMatrix, NativeInput, NativeRationals, long, NativeRationals, nuint*, NativeDetail*, int> function,
        ReadOnlySpan<long> a,
        int rows,
        int columns,
        long capacity,
        ReadOnlySpan<long> b = default,
        ReadOnlySpan<Rational> x = default,
        long param = 0)
    {
        using var call = new Call(a, rows, columns, Math.Max(1, capacity), 0, 32);
        NativeInput input = call.CopyInput(b);
        var xs = new NativeRational[Math.Max(1, x.Length)];
        for (int i = 0; i < x.Length; i++)
        {
            xs[i] = new NativeRational { Numerator = ToNative(x[i].Numerator), Denominator = ToNative(x[i].Denominator) };
        }

        nuint* counts = stackalloc nuint[2];
        fixed (NativeRational* xp = xs)
        {
            var native = new NativeRationals { Data = xp, Len = (nuint)x.Length };
            call.Check(function(call.Matrix, input, native, param, call.Rationals, counts, call.Detail));
        }

        Rational[] all = call.ReadRationals();
        return new Counted(all[..checked((int)counts[1])], checked((long)counts[0]));
    }

    private static NativeInteger ToNative(Int128 value) => new() { Low = (ulong)(value & ulong.MaxValue), High = (long)(value >> 64) };

    private static Int128[] Wholes(Rational[] values) => Array.ConvertAll(values, v => v.Numerator);

    /// <summary>Find the exact inverse of a square matrix.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>The n by n fractions in row order.</returns>
    /// <exception cref="LinalgException">The matrix is not square or is singular, or a value overflows.</exception>
    public static Rational[] Inverse(ReadOnlySpan<long> a, int n) =>
        Run(&Native.Inverse, a, n, n, (long)n * n).Values;

    /// <summary>Find the inverse and the determinant of a square matrix.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>The inverse in row order, and the determinant.</returns>
    /// <exception cref="LinalgException">The matrix is not square or is singular, or a value overflows.</exception>
    public static (Rational[] Inverse, Int128 Determinant) InverseWithDeterminant(ReadOnlySpan<long> a, int n)
    {
        Rational[] all = Run(&Native.InverseWithDeterminant, a, n, n, ((long)n * n) + 1).Values;
        return (all[..^1], all[^1].Numerator);
    }

    /// <summary>Raise a square matrix to an integer power. A negative power uses the inverse.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <param name="power">The power.</param>
    /// <returns>The n by n fractions in row order.</returns>
    /// <exception cref="LinalgException">The matrix is not square, a negative power meets a singular matrix, or a value overflows.</exception>
    public static Rational[] MatrixPower(ReadOnlySpan<long> a, int n, long power) =>
        Run(&Native.MatrixPower, a, n, n, (long)n * n, param: power).Values;

    /// <summary>Find the trace of a square matrix.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>The sum of the diagonal.</returns>
    /// <exception cref="LinalgException">The matrix is not square, or a value overflows.</exception>
    public static Int128 Trace(ReadOnlySpan<long> a, int n) => Run(&Native.Trace, a, n, n, 1).Values[0].Numerator;

    /// <summary>Find the transpose of a matrix.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The columns by rows entries in row order.</returns>
    /// <exception cref="LinalgException">The length is wrong.</exception>
    public static Int128[] Transpose(ReadOnlySpan<long> a, int rows, int columns) =>
        Wholes(Run(&Native.Transpose, a, rows, columns, (long)rows * columns).Values);

    /// <summary>Multiply a rows by k matrix by a k by columns matrix.</summary>
    /// <param name="a">The left matrix in row order.</param>
    /// <param name="rows">The row count of a.</param>
    /// <param name="k">The column count of a and the row count of b.</param>
    /// <param name="b">The right matrix in row order.</param>
    /// <param name="columns">The column count of b.</param>
    /// <returns>The rows by columns entries in row order.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static Int128[] Multiply(ReadOnlySpan<long> a, int rows, int k, ReadOnlySpan<long> b, int columns) =>
        Wholes(Run(&Native.Multiply, a, rows, k, (long)rows * columns, b, param: columns).Values);

    /// <summary>Make the n by n identity matrix.</summary>
    /// <param name="n">The dimension.</param>
    /// <returns>The n by n entries in row order.</returns>
    /// <exception cref="LinalgException">The dimension is negative.</exception>
    public static Int128[] Identity(int n) =>
        Wholes(Run(&Native.Identity, default, 0, 0, (long)n * n, param: n).Values);

    /// <summary>Test if a square matrix equals its transpose.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>True when the matrix is symmetric.</returns>
    /// <exception cref="LinalgException">The matrix is not square.</exception>
    public static bool IsSymmetric(ReadOnlySpan<long> a, int n) => Run(&Native.IsSymmetric, a, n, n, 0).Count == 1;

    /// <summary>Test exactly if a square matrix is symmetric and positive definite.</summary>
    /// <param name="a">The square matrix in row order.</param>
    /// <param name="n">The square dimension.</param>
    /// <returns>True when all leading minors are above zero.</returns>
    /// <exception cref="LinalgException">The matrix is not square, or a value overflows.</exception>
    public static bool IsPositiveDefiniteExact(ReadOnlySpan<long> a, int n) =>
        Run(&Native.IsPositiveDefiniteExact, a, n, n, 0).Count == 1;

    /// <summary>Find a basis of the null space. Its vectors are rows of the result.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The basis fractions (nullity vectors of the column count) and the nullity.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static Counted Nullspace(ReadOnlySpan<long> a, int rows, int columns) =>
        Run(&Native.Nullspace, a, rows, columns, (long)columns * columns);

    /// <summary>Find a null space basis of whole numbers with no common factor in a vector.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The basis (denominators are 1) and the nullity.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static Counted NullspaceInteger(ReadOnlySpan<long> a, int rows, int columns) =>
        Run(&Native.NullspaceInteger, a, rows, columns, (long)columns * columns);

    /// <summary>Find the pivot columns of a matrix as a basis of its column space.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The basis vectors (rank vectors of the row count, denominators 1) and the rank.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static Counted ColumnSpace(ReadOnlySpan<long> a, int rows, int columns) =>
        Run(&Native.ColumnSpace, a, rows, columns, (long)rows * columns);

    /// <summary>Find the nonzero rows of the reduced row echelon form as a basis of the row space.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The basis vectors (rank vectors of the column count) and the rank.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static Counted RowSpace(ReadOnlySpan<long> a, int rows, int columns) =>
        Run(&Native.RowSpace, a, rows, columns, (long)rows * columns);

    /// <summary>Find the rank and the nullity of a matrix.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The rank and the nullity.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static (long Rank, long Nullity) RankNullity(ReadOnlySpan<long> a, int rows, int columns)
    {
        Counted result = Run(&Native.RankNullity, a, rows, columns, 1);
        return (result.Count, (long)result.Values[0].Numerator);
    }

    /// <summary>Solve A x = b for every solution: one particular solution and a null space basis.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <param name="b">The right side, with rows entries.</param>
    /// <returns>Null for an inconsistent system. Else the particular solution and the basis rows.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static (Rational[] Particular, Rational[] Basis)? SolveGeneral(ReadOnlySpan<long> a, int rows, int columns, ReadOnlySpan<long> b)
    {
        Counted result = Run(&Native.SolveGeneral, a, rows, columns, columns + ((long)columns * columns), b);
        if (result.Count == 0)
        {
            return null;
        }

        return (result.Values[..columns], result.Values[columns..]);
    }

    /// <summary>Find the exact least-squares solution of A x = b for a matrix of full column rank.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <param name="b">The right side, with rows entries.</param>
    /// <returns>The columns fractions.</returns>
    /// <exception cref="LinalgException">The matrix has no full column rank, a length is wrong, or a value overflows.</exception>
    public static Rational[] LeastSquaresExact(ReadOnlySpan<long> a, int rows, int columns, ReadOnlySpan<long> b) =>
        Run(&Native.LeastSquaresExact, a, rows, columns, columns, b).Values;

    /// <summary>Find the residual b - A x and its squared length.</summary>
    /// <param name="a">The matrix in row order.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <param name="b">The right side, with rows entries.</param>
    /// <param name="x">The columns fractions.</param>
    /// <returns>The residual entries and the squared norm.</returns>
    /// <exception cref="LinalgException">A length is wrong, or a value overflows.</exception>
    public static (Rational[] Residual, Rational SquaredNorm) ResidualExact(ReadOnlySpan<long> a, int rows, int columns, ReadOnlySpan<long> b, ReadOnlySpan<Rational> x)
    {
        Rational[] all = Run(&Native.ResidualExact, a, rows, columns, rows + 1L, b, x).Values;
        return (all[..^1], all[^1]);
    }

    /// <summary>Find the exact matrix of the projection onto the column space.</summary>
    /// <param name="a">The matrix in row order, with full column rank.</param>
    /// <param name="rows">The row count.</param>
    /// <param name="columns">The column count.</param>
    /// <returns>The rows by rows fractions in row order.</returns>
    /// <exception cref="LinalgException">The matrix has no full column rank, a length is wrong, or a value overflows.</exception>
    public static Rational[] ProjectionMatrix(ReadOnlySpan<long> a, int rows, int columns) =>
        Run(&Native.ProjectionMatrix, a, rows, columns, (long)rows * rows).Values;
}
