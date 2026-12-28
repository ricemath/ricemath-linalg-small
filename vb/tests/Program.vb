Imports System.IO
Imports System.Numerics
Imports System.Reflection
Imports System.Text.RegularExpressions
Imports RiceMath.LinalgSmall

' A plain console test. Run it from the top folder of the repository.
Module Program
    Sub Check(condition As Boolean, message As String)
        If Not condition Then Throw New InvalidOperationException(message)
    End Sub

    Function Longs(text As String) As Long()
        If text.Length = 0 Then Return New Long() {}
        Return text.Split(","c).Select(Function(s) Long.Parse(s)).ToArray()
    End Function

    Function Integers(text As String) As BigInteger()
        If text.Length = 0 Then Return New BigInteger() {}
        Return text.Split(","c).Select(Function(s) BigInteger.Parse(s)).ToArray()
    End Function

    Function Values(list As Int128()) As BigInteger()
        Return list.Select(Function(v) CType(v, BigInteger)).ToArray()
    End Function

    ' Given the page, when its function names are read, then each one is in the assembly.
    Sub Names()
        Dim methods As New HashSet(Of String)(GetType(LinalgSmall).GetMethods().Select(Function(m) m.Name))
        Dim text As String = File.ReadAllText("vb/README.md")
        Dim count As Integer = 0
        For Each m As Match In Regex.Matches(text, "^\| `(\w+)\(", RegexOptions.Multiline)
            Check(methods.Contains(m.Groups(1).Value), "Not in the assembly: " & m.Groups(1).Value)
            count += 1
        Next
        Check(count = 24, "Function rows on the page: " & count.ToString())
    End Sub

    ' Given values.tsv, when Visual Basic calls the assembly, then each value agrees exactly.
    Sub Replay()
        Dim lines As String() = File.ReadAllLines("tests/fixtures/values.tsv")
        Dim done As Integer = 0
        For Each line As String In lines.Skip(2)
            Dim fields As String() = line.Split(vbTab(0))
            Dim args As String() = fields(1).Split(";"c)
            Dim name As String = fields(0)
            Dim rows As Integer = Integer.Parse(args(0))
            Dim rectangular As Boolean = (name = "rank" OrElse name = "rref")
            Dim columns As Integer = rows
            If rectangular Then columns = Integer.Parse(args(1))
            Dim a As Long() = Longs(args(If(rectangular, 2, 1)))
            Try
                Select Case name
                    Case "determinant"
                        Dim d As BigInteger = LinalgSmall.Determinant(a, rows)
                        Check(fields(2).Length = 0 AndAlso d = BigInteger.Parse(fields(3)), line)
                    Case "solve"
                        Dim s As Solution = LinalgSmall.Solve(a, rows, Longs(args(2)))
                        Dim expected As BigInteger() = Integers(fields(3))
                        Check(fields(2).Length = 0, line)
                        Check(Values(s.Numerators).SequenceEqual(expected.Take(expected.Length - 1)), line)
                        Check(CType(s.Denominator, BigInteger) = expected(expected.Length - 1), line)
                    Case "adjugate"
                        Dim adj As BigInteger() = Values(LinalgSmall.Adjugate(a, rows))
                        Check(fields(2).Length = 0 AndAlso adj.SequenceEqual(Integers(fields(3))), line)
                    Case "rank"
                        Dim rk As Long = LinalgSmall.Rank(a, rows, columns)
                        Check(fields(2).Length = 0 AndAlso rk = Long.Parse(fields(3)), line)
                    Case "rref"
                        Dim r As RowReduction = LinalgSmall.Rref(a, rows, columns)
                        Dim expected As String() = If(fields(3).Length = 0, New String() {}, fields(3).Split(","c))
                        Check(fields(2).Length = 0 AndAlso r.Values.Length = expected.Length, line)
                        For i As Integer = 0 To expected.Length - 1
                            Dim pair As String() = expected(i).Split("/"c)
                            Check(CType(r.Values(i).Numerator, BigInteger) = BigInteger.Parse(pair(0)), line)
                            Check(CType(r.Values(i).Denominator, BigInteger) = If(pair.Length = 1, BigInteger.One, BigInteger.Parse(pair(1))), line)
                        Next
                        Check(r.Rank = LinalgSmall.Rank(a, rows, columns), line)
                    Case "characteristic_polynomial"
                        Dim cp As BigInteger() = Values(LinalgSmall.CharacteristicPolynomial(a, rows))
                        Check(fields(2).Length = 0 AndAlso cp.SequenceEqual(Integers(fields(3))), line)
                    Case Else
                        Throw New InvalidOperationException("Unknown fixture " & name)
                End Select
            Catch ex As LinalgException
                Dim overflow As Boolean = (fields(2) = "overflow")
                Check(fields(2).Length <> 0, "Unexpected error: " & line & " " & ex.ToString())
                Check(ex.Kind = If(overflow, LinalgErrorKind.Overflow, LinalgErrorKind.Input), line)
                Check(ex.Argument = If(overflow, name, "a"), line)
                Check(ex.Reason = If(overflow, "the value does not fit", "the matrix is singular"), line)
            End Try
            done += 1
        Next
        Check(done > 0, "No fixture rows")
    End Sub

    ' Given spaces.tsv, when Visual Basic calls the assembly, then inverse, rank and nullity agree exactly.
    Sub Spaces()
        Dim done As Integer = 0
        For Each line As String In File.ReadAllLines("tests/fixtures/spaces.tsv").Skip(2)
            Dim fields As String() = line.Split(vbTab(0))
            Dim args As String() = fields(1).Split(";"c)
            If fields(0) = "inverse" AndAlso fields(2).Length = 0 Then
                Dim got As Rational() = LinalgSmall.Inverse(Longs(args(1)), Integer.Parse(args(0)))
                Dim want As String() = fields(3).Split(","c)
                For i As Integer = 0 To want.Length - 1
                    Dim parts As String() = want(i).Split("/"c)
                    Check(got(i).Numerator = Int128.Parse(parts(0)), "inverse numerator")
                    Check(got(i).Denominator = If(parts.Length = 2, Int128.Parse(parts(1)), Int128.One), "inverse denominator")
                Next
                done += 1
            ElseIf fields(0) = "rank_nullity" Then
                Dim rn = LinalgSmall.RankNullity(Longs(args(2)), Integer.Parse(args(0)), Integer.Parse(args(1)))
                Dim want As String() = fields(3).Split(","c)
                Check(rn.Rank = Long.Parse(want(0)) AndAlso rn.Nullity = Long.Parse(want(1)), "rank nullity")
                done += 1
            End If
        Next
        Check(done > 40, "Spaces rows")
    End Sub

    ' Given input that C rejects, when Visual Basic calls it, then the exception has the kind and the field.
    Sub Errors()
        Dim caught As Boolean = False
        Try
            LinalgSmall.Solve(New Long() {0}, 1, New Long() {1})
        Catch ex As LinalgException
            caught = True
            Check(ex.Kind = LinalgErrorKind.Input, "kind")
            Check(ex.Argument = "a", "argument")
            Check(ex.Reason = "the matrix is singular", "reason")
            Check(ex.Message.Contains("Input") AndAlso ex.Message.Contains("a"), ex.Message)
        End Try
        Check(caught, "Invalid input accepted")
        caught = False
        Try
            LinalgSmall.Determinant(New Long() {}, 1)
        Catch ex As LinalgException
            caught = True
            Check(ex.Kind = LinalgErrorKind.Length AndAlso ex.Argument = "a", "length error")
        End Try
        Check(caught, "Wrong length accepted")
        Check(CType(LinalgSmall.Determinant(New Long() {3, 8, 4, 6}, 2), BigInteger) = -14, "Page example")
    End Sub

    Function Main(args As String()) As Integer
        Replay()
        Spaces()
        Names()
        Errors()
        Console.WriteLine("VB GREEN: fixtures, spaces, names, errors")
        Return 0
    End Function
End Module
