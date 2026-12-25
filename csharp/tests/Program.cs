using System.Numerics;
using System.Text.RegularExpressions;
using RiceMath.LinalgSmall;

// A plain console test. It returns a non-zero exit code on a failure.
// Run it from the top folder of the repository.
static void Check(bool condition, string message)
{
    if (!condition)
    {
        throw new InvalidOperationException(message);
    }
}

static long[] Longs(string text) =>
    text.Length == 0 ? [] : text.Split(',').Select(long.Parse).ToArray();

static BigInteger[] Integers(string text) =>
    text.Length == 0 ? [] : text.Split(',').Select(BigInteger.Parse).ToArray();

static BigInteger[] Values(Int128[] list) => list.Select(v => (BigInteger)v).ToArray();

static void Coverage()
{
    // Given each header function, when the exports are read, then each has a method or a named reason.
    string header = File.ReadAllText("capi/include/ricemath_linalg_small.h");
    string page = File.ReadAllText("csharp/README.md");
    var methods = typeof(LinalgSmall).GetMethods().Select(m => m.Name).ToHashSet();
    int count = 0;
    foreach (Match match in Regex.Matches(header, @"int32_t rm_linalgsmall_(\w+)\("))
    {
        string export = match.Groups[1].Value;
        string pascal = string.Concat(export.Split('_').Select(w => char.ToUpperInvariant(w[0]) + w[1..]));
        Check(methods.Contains(pascal) || page.Contains($"Unavailable: `{export}` — "), export);
        Check(page.Contains($"`{pascal}("), "The page omits " + export);
        count++;
    }

    Check(count == 6, "Header function count");
}

static void Replay()
{
    // Given the generated fixtures, when C# calls C, then each value agrees exactly.
    string[] lines = File.ReadAllLines("tests/fixtures/values.tsv");
    int checkedRows = 0;
    foreach (string line in lines.Skip(2))
    {
        string[] fields = line.Split('\t');
        string[] args = fields[1].Split(';');
        string name = fields[0];
        int rows = int.Parse(args[0]);
        bool rectangular = name is "rank" or "rref";
        int columns = rectangular ? int.Parse(args[1]) : rows;
        long[] a = Longs(args[rectangular ? 2 : 1]);
        try
        {
            switch (name)
            {
                case "determinant":
                    BigInteger d = LinalgSmall.Determinant(a, rows);
                    Check(fields[2].Length == 0 && d == BigInteger.Parse(fields[3]), line);
                    break;
                case "solve":
                    {
                        Solution s = LinalgSmall.Solve(a, rows, Longs(args[2]));
                        BigInteger[] expected = Integers(fields[3]);
                        Check(fields[2].Length == 0, line);
                        Check(Values(s.Numerators).SequenceEqual(expected[..^1]), line);
                        Check((BigInteger)s.Denominator == expected[^1], line);
                        break;
                    }

                case "adjugate":
                    BigInteger[] adj = Values(LinalgSmall.Adjugate(a, rows));
                    Check(fields[2].Length == 0 && adj.SequenceEqual(Integers(fields[3])), line);
                    break;
                case "rank":
                    long rk = LinalgSmall.Rank(a, rows, columns);
                    Check(fields[2].Length == 0 && rk == long.Parse(fields[3]), line);
                    break;
                case "rref":
                    {
                        RowReduction r = LinalgSmall.Rref(a, rows, columns);
                        string[] expected = fields[3].Length == 0 ? [] : fields[3].Split(',');
                        Check(fields[2].Length == 0 && r.Values.Length == expected.Length, line);
                        for (int i = 0; i < expected.Length; i++)
                        {
                            string[] pair = expected[i].Split('/');
                            Check((BigInteger)r.Values[i].Numerator == BigInteger.Parse(pair[0]), line);
                            Check((BigInteger)r.Values[i].Denominator == (pair.Length == 1 ? BigInteger.One : BigInteger.Parse(pair[1])), line);
                        }

                        Check(r.Rank == LinalgSmall.Rank(a, rows, columns), line);
                        break;
                    }

                case "characteristic_polynomial":
                    BigInteger[] cp = Values(LinalgSmall.CharacteristicPolynomial(a, rows));
                    Check(fields[2].Length == 0 && cp.SequenceEqual(Integers(fields[3])), line);
                    break;
                default:
                    throw new InvalidOperationException("Unknown fixture " + name);
            }
        }
        catch (LinalgException error)
        {
            bool overflow = fields[2] == "overflow";
            Check(fields[2].Length != 0, "Unexpected error: " + line + " " + error);
            Check(error.Kind == (overflow ? LinalgErrorKind.Overflow : LinalgErrorKind.Input), line);
            Check(error.Argument == (overflow ? name : "a"), line);
            Check(error.Reason == (overflow ? "the value does not fit" : "the matrix is singular"), line);
        }

        checkedRows++;
    }

    Check(checkedRows > 0, "No fixture rows");
}

static void Rejected(Action call, LinalgErrorKind kind, string argument, string reason)
{
    try
    {
        call();
    }
    catch (LinalgException error)
    {
        Check(error.Kind == kind && error.Argument == argument && error.Reason == reason, error.ToString());
        Check(error.Message.Contains(kind.ToString()) && error.Message.Contains(argument) && error.Message.Contains(reason), error.Message);
        return;
    }

    throw new InvalidOperationException("Invalid input accepted");
}

static void Errors()
{
    // Given input that C rejects, when a method is called, then the exception keeps each field.
    Rejected(() => LinalgSmall.Determinant([], 1), LinalgErrorKind.Length, "a", "wrong length");
    Rejected(() => LinalgSmall.Solve([0], 1, [1]), LinalgErrorKind.Input, "a", "the matrix is singular");
    Rejected(() => LinalgSmall.Solve([1], 1, []), LinalgErrorKind.Length, "b", "wrong length");
    Rejected(() => LinalgSmall.Determinant([], -1), LinalgErrorKind.Input, "rows", "must be nonnegative");
    Rejected(() => LinalgSmall.Rank([], 0, -1), LinalgErrorKind.Input, "columns", "must be nonnegative");
    Check((BigInteger)LinalgSmall.Determinant([2], 1) == 2, "The process continues after errors");
}

static void Boundaries()
{
    foreach (long value in new[] { long.MinValue, long.MaxValue })
    {
        Check(LinalgSmall.Determinant([value], 1) == value, "i64 boundary");
    }

    Check(LinalgSmall.Determinant([], 0) == 1, "Empty determinant");
    Check(LinalgSmall.Solve([], 0, []).Numerators.Length == 0, "Empty solve");
    Check(LinalgSmall.Adjugate([], 0).Length == 0, "Empty adjugate");
    Check(LinalgSmall.CharacteristicPolynomial([], 0).SequenceEqual([(Int128)1]), "Empty polynomial");
    foreach ((int rows, int columns) in new[] { (0, 0), (0, 3), (3, 0) })
    {
        Check(LinalgSmall.Rank([], rows, columns) == 0, "Empty rank");
        RowReduction r = LinalgSmall.Rref([], rows, columns);
        Check(r.Rank == 0 && r.Values.Length == 0, "Empty rref");
    }

    Check(LinalgSmall.Determinant([3, 8, 4, 6], 2) == -14, "Page example");
}

static void Page()
{
    // Given the user page, when it is read, then it has its frame, example, output and error example.
    string text = File.ReadAllText("csharp/README.md");
    Check(text.Contains("<!-- user-page -->") && text.Contains("Languages:"), "Page frame");
    Check(text.Contains("## Errors") && text.Contains("## Release notes") && text.Contains("## Functions"), "Page sections");
    Check(text.Contains("```csharp") && text.Contains("```fsharp") && text.Contains("```vb"), "Page examples");
    Check(text.Contains("-14") && text.Contains("Input a the matrix is singular"), "Page outputs");
    Check(text.Contains("https://github.com/ricemath/ricemath-linalg-small/tree/main/csharp"), "Page link");
}

static void Spaces()
{
    // Given spaces.tsv, when C# calls C, then inverse, rank and nullity agree exactly; a non-square inverse fails.
    int checkedRows = 0;
    foreach (string line in File.ReadAllLines("tests/fixtures/spaces.tsv").Skip(2))
    {
        string[] fields = line.Split('\t');
        string[] args = fields[1].Split(';');
        if (fields[0] == "inverse" && fields[2].Length == 0)
        {
            int n = int.Parse(args[0]);
            Rational[] got = LinalgSmall.Inverse(Longs(args[1]), n);
            string[] want = fields[3].Split(',');
            for (int i = 0; i < want.Length; i++)
            {
                string[] parts = want[i].Split('/');
                Check(got[i].Numerator == Int128.Parse(parts[0]), "inverse numerator");
                Check(got[i].Denominator == (parts.Length == 2 ? Int128.Parse(parts[1]) : 1), "inverse denominator");
            }

            checkedRows++;
        }
        else if (fields[0] == "rank_nullity")
        {
            (long rank, long nullity) = LinalgSmall.RankNullity(Longs(args[2]), int.Parse(args[0]), int.Parse(args[1]));
            string[] want = fields[3].Split(',');
            Check(rank == long.Parse(want[0]) && nullity == long.Parse(want[1]), "rank nullity");
            checkedRows++;
        }
    }

    Check(checkedRows > 40, "Spaces rows");
    Check(LinalgSmall.Inverse([2, 1, 5, 3], 2)[0] == new Rational(3, 1), "Inverse page example");
    try
    {
        LinalgSmall.Inverse([1, 2, 3, 4, 5, 6], 2);
        Check(false, "A wrong length must fail");
    }
    catch (LinalgException error)
    {
        Check(error.Kind == LinalgErrorKind.Length, "Inverse error kind");
    }
}

Replay();
Spaces();
Coverage();
Errors();
Boundaries();
Page();

// Four threads replay the fixtures at the same time.
using var barrier = new Barrier(4);
Task[] tasks = Enumerable.Range(0, 4).Select(_ => Task.Run(() =>
{
    barrier.SignalAndWait();
    Replay();
    Boundaries();
})).ToArray();
Task.WaitAll(tasks);
Console.WriteLine("CSHARP GREEN: coverage, fixtures, errors, boundaries, page, four threads");
