Imports RiceMath.LinalgSmall

Module Program
    Sub Main()
        Dim a As Long() = {3, 8, 4, 6}
        Console.WriteLine(LinalgSmall.Determinant(a, 2))
        Try
            LinalgSmall.Solve(New Long() {0}, 1, New Long() {1})
        Catch ex As LinalgException
            Console.WriteLine($"{ex.Kind} {ex.Argument} {ex.Reason}")
        End Try
    End Sub
End Module
