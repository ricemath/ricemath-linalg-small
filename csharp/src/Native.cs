using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;

namespace RiceMath.LinalgSmall;

[StructLayout(LayoutKind.Sequential)]
internal struct NativeInteger
{
    public ulong Low;
    public long High;
}

[StructLayout(LayoutKind.Sequential)]
internal struct NativeRational
{
    public NativeInteger Numerator;
    public NativeInteger Denominator;
}

[StructLayout(LayoutKind.Sequential)]
internal unsafe struct NativeMatrix
{
    public long* Data;
    public nuint Len;
    public nuint Rows;
    public nuint Columns;
}

[StructLayout(LayoutKind.Sequential)]
internal unsafe struct NativeInput
{
    public long* Data;
    public nuint Len;
}

[StructLayout(LayoutKind.Sequential)]
internal unsafe struct NativeBuffer
{
    public byte* Data;
    public nuint Len;
}

[StructLayout(LayoutKind.Sequential)]
internal unsafe struct NativeIntegers
{
    public NativeInteger* Data;
    public nuint Len;
}

[StructLayout(LayoutKind.Sequential)]
internal unsafe struct NativeRationals
{
    public NativeRational* Data;
    public nuint Len;
}

[InlineArray(32)]
internal struct Argument32
{
    private byte first;
}

[InlineArray(96)]
internal struct Reason96
{
    private byte first;
}

[StructLayout(LayoutKind.Sequential)]
internal struct NativeDetail
{
    public int Kind;
    public Argument32 Argument;
    public Reason96 Reason;
}

internal static unsafe partial class Native
{
    private const string Library = Loader.Name;

    [LibraryImport(Library, EntryPoint = "rm_linalgsmall_determinant")]
    internal static partial int Determinant(NativeMatrix a, NativeBuffer work, NativeInteger* result, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_linalgsmall_solve")]
    internal static partial int Solve(NativeMatrix a, NativeInput b, NativeBuffer work, NativeIntegers output, NativeInteger* result, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_linalgsmall_adjugate")]
    internal static partial int Adjugate(NativeMatrix a, NativeBuffer work, NativeIntegers output, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_linalgsmall_rank")]
    internal static partial int Rank(NativeMatrix a, NativeBuffer work, nuint* result, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_linalgsmall_rref")]
    internal static partial int Rref(NativeMatrix a, NativeBuffer work, NativeRationals output, nuint* result, NativeDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_linalgsmall_characteristic_polynomial")]
    internal static partial int CharacteristicPolynomial(NativeMatrix a, NativeBuffer work, NativeIntegers output, NativeDetail* detail);
}
