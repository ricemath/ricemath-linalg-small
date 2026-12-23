using System.Text;

namespace RiceMath.LinalgSmall;

/// <summary>The kinds of error that the C library reports.</summary>
public enum LinalgErrorKind
{
    /// <summary>The input is invalid. A singular solve is in this kind.</summary>
    Input,

    /// <summary>An input or output length is wrong.</summary>
    Length,

    /// <summary>A size or an exact value does not fit.</summary>
    Overflow,

    /// <summary>A required pointer or array is null.</summary>
    NullPointer,

    /// <summary>An internal error of the native library.</summary>
    Internal,
}

/// <summary>A rejected call, with the kind, argument and reason of the C error detail.</summary>
public sealed class LinalgException : Exception
{
    internal LinalgException(LinalgErrorKind kind, string argument, string reason)
        : base($"{kind} {argument}: {reason}")
    {
        Kind = kind;
        Argument = argument;
        Reason = reason;
    }

    /// <summary>Gets the error kind.</summary>
    public LinalgErrorKind Kind { get; }

    /// <summary>Gets the name of the argument that the library rejected.</summary>
    public string Argument { get; }

    /// <summary>Gets the reason text of the C library.</summary>
    public string Reason { get; }

    internal static LinalgErrorKind KindFromCode(int code) => code switch
    {
        1 => LinalgErrorKind.Input,
        2 => LinalgErrorKind.Length,
        3 => LinalgErrorKind.Overflow,
        4 => LinalgErrorKind.NullPointer,
        _ => LinalgErrorKind.Internal,
    };

    internal static string Text(ReadOnlySpan<byte> field)
    {
        int end = field.IndexOf((byte)0);
        return Encoding.UTF8.GetString(end < 0 ? field : field[..end]);
    }
}
