# Ada library

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

The Ada crate `ricemath_linalg_small` does exact arithmetic on small tables of whole numbers, called matrices. It gives exact answers: it never rounds. It is written in Ada 2022 and has no dependency. It uses no heap memory and raises no exception. Each call gives a result record. See the [functions page](pages/functions.md) for each function in plain words.

You can find the determinant of a square matrix, solve a system of linear equations, find the adjugate, count the rank, reduce a matrix to its row echelon form, and get the characteristic polynomial. A number that needs more than 128 bits gives an overflow error.

## Install

Install with `alr with ricemath_linalg_small=0.1.0`.

If the registry does not have this version, build it from the source:

Option 1: use Alire with a local path. Make a copy of this repository. In your own crate, run this command. Replace `<path of the copy>` with the folder of the copy:

```sh
alr with ricemath_linalg_small --use=<path of the copy>/ada
```

Option 2: use the project file. Add it to your own project file, then build with `gprbuild`:

```ada
with "ricemath-linalg-small/ada/ricemath_linalg_small.gpr";
```

The project file is `ada/ricemath_linalg_small.gpr`. The crate file is `ada/alire.toml`.

You need GNAT with Ada 2022 support (GCC 13 or later) and `gprbuild`.

## Quick start

A matrix is an `Int64_Array` of whole numbers in row order. You give the work buffers. A call never raises an exception. It fills a result record. Test `Result.Ok`: if it is true, read `Result.Value`. If it is false, read `Result.Failure`.

```ada
   function Show_Determinant return String is
      A      : constant Int64_Array := [3, 8, 4, 6];
      Work   : Int128_Array (0 .. 3);
      Result : Int128_Result;
   begin
      Determinant.Determinant (A, 2, Work, Result);
      return "determinant=" & Img (Result.Value);
   end Show_Determinant;
```

Here is an error. The array has 3 items but the matrix needs 4:

```ada
   function Show_Error return String is
      A      : constant Int64_Array := [1, 2, 3];
      Work   : Int128_Array (0 .. 3);
      Result : Int128_Result;
   begin
      Determinant.Determinant (A, 2, Work, Result);
      if Result.Ok then
         return "no error";
      end if;
      return "error=" & Error_Text (Result.Failure);
   end Show_Error;
```

`Img` writes an `Int128` without the leading space. The full program is `ada/examples/linalg_example.adb`. Build it with `gprbuild -P ada/examples/ricemath_linalg_small_examples.gpr`. The program prints all examples of this page:

<!-- expected output of ada/examples/linalg_example.adb -->

```text
determinant=-14
error=a: length 3, expected 4
solve=4,7 over 5
adjugate=6,-8,-4,3
rank=1
rref rank=2 first row=1/1 2/1 0/1
polynomial=1,-4,3
```

## Functions

All functions are in child packages of `Ricemath_Linalg_Small`. They are procedures that fill a result record. There are no physical units: all values are pure numbers. An `Int64_Array` is a list of `Int64` items. An `Int128_Array` is a list of `Int128` items.

### Determinant

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `Ricemath_Linalg_Small.Determinant.Determinant (A, N, Work, Result);`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `A` | `Int64_Array` | none | The matrix, row by row. | Exactly `N * N` items. Any `Int64` value. |
| `N` | `Natural` | none | The number of rows and columns. | `N = 0` is allowed. |
| `Work` | `Int128_Array`, in out | none | A buffer for the steps. | At least `N * N` items. Its content after the call has no meaning. |
| `Result` | `Int128_Result`, out | none | The result record. | |

**Result:** `Result.Value`, the determinant, as an `Int128`. The determinant of the 0 by 0 matrix is 1.

**Errors:**

| Status | Cause | Fix |
|---|---|---|
| `Length` | `A` has not `N * N` items, or `Work` has fewer than `N * N` items. | Give buffers of the right size. |
| `Overflow` | `N * N` does not fit in `Natural`, or a value does not fit in 128 bits. | Use a smaller matrix or smaller numbers. |

**Example:**

```ada
   function Show_Determinant return String is
      A      : constant Int64_Array := [3, 8, 4, 6];
      Work   : Int128_Array (0 .. 3);
      Result : Int128_Result;
   begin
      Determinant.Determinant (A, 2, Work, Result);
      return "determinant=" & Img (Result.Value);
   end Show_Determinant;
```

It prints `determinant=-14`. This is `3 * 6 - 8 * 4`.

**Method:** Fraction-free elimination of Bareiss.

### Solve

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `Ricemath_Linalg_Small.Solve.Solve (A, N, B, Work, Output, Result);`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `A` | `Int64_Array` | none | The matrix of the left sides, row by row. | Exactly `N * N` items. |
| `N` | `Natural` | none | The number of equations and unknowns. | `N = 0` is allowed. |
| `B` | `Int64_Array` | none | The right sides. | Exactly `N` items. |
| `Work` | `Int128_Array`, in out | none | A buffer for the steps. | At least `N * (N + 1)` items. |
| `Output` | `Int128_Array`, in out | none | The numerators of the answer. | At least `N` items. |
| `Result` | `Int128_Result`, out | none | The result record. | |

**Result:** `Result.Value` is the common denominator, above 0. `Output` holds the numerators. The numerators and the denominator have no common factor, so `x(I) = Output(I) / Result.Value`. For `N = 0` the denominator is 1.

**Errors:**

| Status | Cause | Fix |
|---|---|---|
| `Length` | A buffer or an array has the wrong length. The error names it (`a`, `b`, `work` or `out`). | Give the length that the error shows. |
| `Singular` | The determinant of `A` is 0. | Call `Rank` or `Rref` to see the form of the answers. |
| `Overflow` | A value does not fit in 128 bits. | Use smaller numbers. |

**Example:**

```ada
   function Show_Solve return String is
      A      : constant Int64_Array := [2, 1, 1, 3];
      B      : constant Int64_Array := [3, 5];
      Work   : Int128_Array (0 .. 5);
      Output : Int128_Array (0 .. 1);
      Result : Int128_Result;
   begin
      Solve.Solve (A, 2, B, Work, Output, Result);
      return
        "solve=" & Img (Output (0)) & "," & Img (Output (1))
        & " over " & Img (Result.Value);
   end Show_Solve;
```

It prints `solve=4,7 over 5`. So `x = 4/5` and `y = 7/5`.

**Method:** Fraction-free Gauss-Jordan elimination of the matrix with the right side added.

### Adjugate

**In plain words:** It gives the adjugate of a square matrix. The inverse of the matrix is the adjugate divided by the determinant.

**Call:** `Ricemath_Linalg_Small.Solve.Adjugate (A, N, Work, Output, Result);`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `A` | `Int64_Array` | none | The matrix, row by row. | Exactly `N * N` items. |
| `N` | `Natural` | none | The number of rows and columns. | `N = 0` is allowed. |
| `Work` | `Int128_Array`, in out | none | A buffer for the steps. | At least `N * N` items. |
| `Output` | `Int128_Array`, in out | none | The adjugate, row by row. | At least `N * N` items. |
| `Result` | `Unit_Result`, out | none | The result record. It has no value. | |

**Result:** `Output` holds the adjugate in row order.

**Errors:**

| Status | Cause | Fix |
|---|---|---|
| `Length` | `A`, `Work` or `Output` is too short, or `A` has not `N * N` items. | Give buffers of the right size. |
| `Overflow` | A value does not fit in 128 bits. | Use smaller numbers. |

**Example:**

```ada
   function Show_Adjugate return String is
      A      : constant Int64_Array := [3, 8, 4, 6];
      Work   : Int128_Array (0 .. 3);
      Output : Int128_Array (0 .. 3);
      Result : Unit_Result;
   begin
      Solve.Adjugate (A, 2, Work, Output, Result);
      return
        "adjugate=" & Img (Output (0)) & "," & Img (Output (1)) & ","
        & Img (Output (2)) & "," & Img (Output (3));
   end Show_Adjugate;
```

It prints `adjugate=6,-8,-4,3`.

**Method:** Each item is a signed determinant of a smaller matrix (a cofactor), written in transposed order.

### Rank

**In plain words:** It counts the independent rows of a matrix. You need it to see if the rows depend on each other.

**Call:** `Ricemath_Linalg_Small.Echelon.Rank (A, Rows, Columns, Work, Result);`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `A` | `Int64_Array` | none | The matrix, row by row. | Exactly `Rows * Columns` items. |
| `Rows` | `Natural` | none | The number of rows. | 0 is allowed. |
| `Columns` | `Natural` | none | The number of columns. | 0 is allowed. |
| `Work` | `Int128_Array`, in out | none | A buffer for the steps. | At least `Rows * Columns` items. |
| `Result` | `Count_Result`, out | none | The result record. | |

**Result:** `Result.Value`, the rank, as a `Natural`.

**Errors:**

| Status | Cause | Fix |
|---|---|---|
| `Length` | `A` or `Work` has the wrong length. | Give buffers of the right size. |
| `Overflow` | The shape or a value does not fit. | Use a smaller matrix or smaller numbers. |

**Example:**

```ada
   function Show_Rank return String is
      A      : constant Int64_Array := [1, 2, 2, 4];
      Work   : Int128_Array (0 .. 3);
      Result : Count_Result;
   begin
      Echelon.Rank (A, 2, 2, Work, Result);
      return "rank=" & Nat (Result.Value);
   end Show_Rank;
```

It prints `rank=1`. The second row is two times the first row.

**Method:** Fraction-free elimination.

### Rref

**In plain words:** It reduces a matrix to its reduced row echelon form. The items are exact fractions.

**Call:** `Ricemath_Linalg_Small.Echelon.Rref (A, Rows, Columns, Output, Result);`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `A` | `Int64_Array` | none | The matrix, row by row. | Exactly `Rows * Columns` items. |
| `Rows` | `Natural` | none | The number of rows. | 0 is allowed. |
| `Columns` | `Natural` | none | The number of columns. | 0 is allowed. |
| `Output` | `Ratio_Array`, in out | none | The reduced matrix, row by row. | At least `Rows * Columns` items. |
| `Result` | `Count_Result`, out | none | The result record. | |

**Result:** `Output` holds the fractions. Each `Ratio` has a `Numerator` and a `Denominator` above 0, with no common factor. `Result.Value` is the rank.

**Errors:**

| Status | Cause | Fix |
|---|---|---|
| `Length` | `A` or `Output` has the wrong length. | Give buffers of the right size. |
| `Overflow` | The shape or a value does not fit. | Use a smaller matrix or smaller numbers. |

**Example:**

```ada
   function Show_Rref return String is
      A      : constant Int64_Array := [1, 2, 3, 2, 4, 7];
      Output : Ratio_Array (0 .. 5);
      Result : Count_Result;
   begin
      Echelon.Rref (A, 2, 3, Output, Result);
      return
        "rref rank=" & Nat (Result.Value) & " first row="
        & Img (Output (0).Numerator) & "/" & Img (Output (0).Denominator)
        & " " & Img (Output (1).Numerator) & "/"
        & Img (Output (1).Denominator) & " "
        & Img (Output (2).Numerator) & "/" & Img (Output (2).Denominator);
   end Show_Rref;
```

It prints `rref rank=2 first row=1/1 2/1 0/1`. The first row of the result is `1 2 0`.

**Method:** Gauss-Jordan elimination over exact fractions.

### Characteristic_Polynomial

**In plain words:** It gives the coefficients of the characteristic polynomial `det(x I - A)` of a square matrix. The roots of this polynomial are the eigenvalues.

**Call:** `Ricemath_Linalg_Small.Polynomial.Characteristic_Polynomial (A, N, Work, Output, Result);`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `A` | `Int64_Array` | none | The matrix, row by row. | Exactly `N * N` items. |
| `N` | `Natural` | none | The number of rows and columns. | `N = 0` is allowed. |
| `Work` | `Int128_Array`, in out | none | A buffer for the steps. | At least `2 * N * N` items. |
| `Output` | `Int128_Array`, in out | none | The coefficients, highest power first. | At least `N + 1` items. |
| `Result` | `Unit_Result`, out | none | The result record. It has no value. | |

**Result:** `Output (0 .. N)` holds the coefficients, highest power first. The first one is 1.

**Errors:**

| Status | Cause | Fix |
|---|---|---|
| `Length` | `A`, `Work` or `Output` has the wrong length. | Give buffers of the right size. |
| `Overflow` | A value does not fit in 128 bits. | Use smaller numbers. |

**Example:**

```ada
   function Show_Polynomial return String is
      A      : constant Int64_Array := [2, 1, 1, 2];
      Work   : Int128_Array (0 .. 7);
      Output : Int128_Array (0 .. 2);
      Result : Unit_Result;
   begin
      Polynomial.Characteristic_Polynomial (A, 2, Work, Output, Result);
      return
        "polynomial=" & Img (Output (0)) & "," & Img (Output (1)) & ","
        & Img (Output (2));
   end Show_Polynomial;
```

It prints `polynomial=1,-4,3`. This is `x^2 - 4x + 3`.

**Method:** The method of Faddeev and LeVerrier. Every division is exact.

## Inverse, null space and exact least squares

The child package `Ricemath_Linalg_Small.Spaces` has 18 procedures that port the Rust modules `inverse` and `spaces`. Matrices are `Int64_Array` in row order. A fraction result is a `Ratio_Array` that you give. You also give all work memory: there is no heap use. Matrices have no physical unit. The tests read `tests/fixtures/spaces.tsv` in place.

| Rust | Ada procedure | Result record |
|---|---|---|
| `inverse` | `Inverse (A, N, Work, Output, Result)` | `Unit_Result` |
| `inverse_with_determinant` | `Inverse_With_Determinant` | `Int128_Result` (the determinant) |
| `matrix_power` | `Matrix_Power` | `Unit_Result` |
| `trace` | `Trace` | `Int128_Result` |
| `transpose`, `multiply`, `identity` | `Transpose`, `Multiply`, `Identity` | `Unit_Result` |
| `is_symmetric`, `is_positive_definite_exact` | `Is_Symmetric`, `Is_Positive_Definite_Exact` | `Boolean_Result` |
| `nullspace`, `nullspace_integer` | `Nullspace`, `Nullspace_Integer` | `Count_Result` (the nullity) |
| `column_space`, `row_space` | `Column_Space`, `Row_Space` | `Count_Result` (the rank) |
| `rank_nullity` | `Rank_Nullity` | `Rank_Nullity_Result` (`Rank`, `Nullity`) |
| `solve_general` | `Solve_General` | `General_Solution_Result` (`Consistent`, `Nullity`) |
| `least_squares_exact` | `Least_Squares_Exact` | `Unit_Result` |
| `residual_exact` | `Residual_Exact` | `Ratio_Result` (the squared norm) |
| `projection_matrix` | `Projection_Matrix` | `Unit_Result` |

The work sizes are those of the Rust functions: `Inverse` needs `2 * N * N` fractions, `Matrix_Power` needs `5 * N * N`. When `Consistent` is false, the system has no solution.

**Errors:** `Invalid_Input` for an empty matrix, `Length` for a wrong array length, `Singular` for the inverse of a singular matrix, `Rank_Deficient` when the columns of `A` depend on each other, and `Overflow` when a value does not fit in 128 bits.

**Example:** the inverse of `1 2 / 3 4`.

```ada
   Inverse ([1, 2, 3, 4], 2, Work, Output, Result);
```

It gives the entries `-2/1`, `1/1`, `3/2` and `-1/2`. The test `Spaces_Tests` checks the line `-2,1,3/2,-1/2`.

## Errors

No function raises an exception. A call sets `Result.Ok` to false and puts an `Error` in `Result.Failure`. `Failure.Kind` is one of these:

| Kind | Meaning | Text from `Error_Text` |
|---|---|---|
| `Invalid_Input` | An argument breaks a rule. | `name: reason` |
| `Length` | An array has the wrong length. | `name: length found, expected expected` |
| `Overflow` | A value does not fit in 128 bits. | `function: the value does not fit` |
| `Singular` | The matrix is singular. `Solve` and `Spaces` give it. | `a: the matrix is singular` |
| `Writer_Failed` | A writer reported an error. | `the writer reported an error` |
| `Rank_Deficient` | The columns of the matrix depend on each other. Only `Spaces` gives it. | `a: the matrix does not have full column rank` |

The texts are the same as the `Display` texts of the Rust crate. A function that returns an error leaves its output buffer as it was where that costs nothing.

## Number types

- `Int64` is a whole number from -2^63 to 2^63 - 1. All matrix input uses it.
- `Int128` is a whole number from -2^127 to 2^127 - 1. All results use it.
- `Ratio` has an `Int128` `Numerator` and an `Int128` `Denominator`. The default is 0/1.
- There is no big integer type. A number that needs more than 128 bits gives `Overflow`.

## Accuracy

The results are exact. There is no rounding and no tolerance. The tests replay the fixture file `tests/fixtures/values.tsv`. The same rows are used by the Rust, Go and C tests, and the results are equal.

## Release notes

Version 0.1.0. The first Ada release has the 6 functions of the Rust crate.

## Help

Ask on the project page: https://ricemath.com/linalg-small. Send the matrix, the call and the error text.

## Technical notes

- The gate runs `gnatprove` at level 2 (silver) on the SPARK units.
- The gate builds with warnings as errors, checks the format with `gnatformat`, and runs `gnatcheck`.
- Float helpers are in the generic packages `Float_Ops` and `Real_Types`.
- The tests are AUnit tests. `ada/tests/docs_tests.adb` checks that this page has a section for each public procedure, that the example code and its output are equal to `ada/examples/linalg_example.adb`, and that `ada/alire.toml` has all fields.
- To check the example: `gprbuild -P ada/tests/ricemath_linalg_small_tests.gpr` and run `tests_main` from the repository root.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
