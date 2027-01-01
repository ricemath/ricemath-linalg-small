# ricemath-linalg-small for Kotlin

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

A thin Kotlin layer over the Java package of this library. Find determinants, solve
systems, and reduce matrices with exact fractions. Results do not round. An exact
result or inner value outside signed 128-bit range gives an error.
The Kotlin code does no calculation. It calls the Java classes, and they call the C library.

Use a desktop or server JVM, Java 22 or later. This package does not run on Android.
It has named and default arguments, and results with field names.

## Install

Gradle: `implementation("com.ricemath:ricemath-linalg-small:0.1.0")`

If the registry does not have this version, build it from the source. Install a JDK 22 or later, Kotlin and Rust first.
Run these commands from the top folder of the download. They need no network.

```sh
cargo build --offline --locked --release -p ricemath-linalg-small-capi
mkdir -p target/kotlin/java target/kotlin/classes
javac --release 22 -d target/kotlin/java java/src/main/java/com/ricemath/linalgsmall/*.java
kotlinc -jvm-target 22 -cp target/kotlin/java -d target/kotlin/classes \
  kotlin/src/main/kotlin/com/ricemath/linalgsmall/kotlin/*.kt
```

Add `target/kotlin/classes`, `target/kotlin/java` and `kotlin-stdlib.jar` to your class path.
`kotlin-stdlib.jar` is in the `lib` folder of your Kotlin installation.
Use a native library built for your operating system and architecture.
On Linux its name is `libricemath_linalg_small_capi.so`.
Name the file with the system property `ricemath.linalg-small.lib`
or the environment variable `RICEMATH_LINALG_SMALL_LIB`.

## Example

Save this complete example as `Example.kt`:

```kotlin
import com.ricemath.linalgsmall.kotlin.Linalg
import com.ricemath.linalgsmall.kotlin.LinalgException

fun main() {
    val det = Linalg.determinant(longArrayOf(3, 8, 4, 6), n = 2)
    println(det.value())
    try {
        Linalg.solve(longArrayOf(0), n = 1, b = longArrayOf(1))
    } catch (error: LinalgException) {
        println("${error.kind()} ${error.argument()} ${error.reason()}")
    }
}
```

Compile and run on Linux from the same folder:

```sh
kotlinc -jvm-target 22 -cp target/kotlin/classes:target/kotlin/java -d target/kotlin/example Example.kt
java --enable-native-access=ALL-UNNAMED \
  -Dricemath.linalg-small.lib="$PWD/target/release/libricemath_linalg_small_capi.so" \
  -cp target/kotlin/example:target/kotlin/classes:target/kotlin/java:kotlin-stdlib.jar ExampleKt
```

Output:

```text
-14
INPUT a the matrix is singular
```

On Windows, use `;` as the class path separator and the Windows library name.
Use `--enable-native-access=ALL-UNNAMED` for each program that calls the library.

## Inputs and results

All values have no physical units. Pass matrix entries as a flat `LongArray` in row
order. Each entry is a signed 64-bit integer. Dimensions are nonnegative `Int`
values. The array length must equal the product of the dimensions.
This library has no standard deviation, no note, no float form, and no uncertain form.
It has no `bulk` call and no `batch` call.

`Integer128` has the unsigned `low` word and the signed `high` word of the C integer.
Call `value()` to get its exact `BigInteger` value.
`Rational` has `numerator()` and positive `denominator()`, both `Integer128` values.
Fractions are reduced. Zero is 0/1. Lists in results do not change.
The other results have field names: `Solution` (`numerators()`, `denominator()`),
`RowReduction` (`values()`, `rank()`), `Counted` (`values()`, `count()`),
`InverseWithDeterminant` (`inverse()`, `determinant()`), `RankNullity` (`rank()`, `nullity()`),
`GeneralSolution` (`particular()`, `basis()`) and `Residual` (`residual()`, `squaredNorm()`).

## Functions

Import `com.ricemath.linalgsmall.kotlin.Linalg`. All functions below belong to this object.
The C names have the prefix `rm_linalgsmall_` or `rm_python_`.
All header functions have Kotlin functions. The file `kotlin/not-in-this-package.tsv` has no entry.
The header has no float forms, double forms, or callbacks.
`matrixPower` has the default `power = 2`.
`solveGeneral` gives `null` when the system has no solution.

| Kotlin function | C function | Inputs | Result |
|---|---|---|---|
| `determinant(a, n)` | `rm_linalgsmall_determinant` | Square `a`, dimension `n` | One number that tells how a matrix scales area or volume, and if it has an inverse. Returns `Integer128`. The empty determinant is 1. |
| `solve(a, n, b)` | `rm_linalgsmall_solve` | Square `a`, dimension `n`, right side `b` of length `n` | The answer of `A x = b` as a `Solution` record. `numerators()` has `n` integers. `denominator()` is their positive common denominator. Their common factor is 1. |
| `adjugate(a, n)` | `rm_linalgsmall_adjugate` | Square `a`, dimension `n`; singular matrices are valid | A matrix built from cofactors, with A times its adjugate equal to the determinant times the identity matrix. Returns `List<Integer128>` in row order. |
| `rank(a, rows, columns)` | `rm_linalgsmall_rank` | Rectangular `a` and its dimensions | How many rows of a matrix are independent of each other. Returns a `long`. An empty matrix has rank 0. |
| `rref(a, rows, columns)` | `rm_linalgsmall_rref` | Rectangular `a` and its dimensions | The staircase form with exact fractions as a `RowReduction` record. `values()` has reduced `Rational` entries in row order. `rank()` is the rank. An empty matrix gives an empty list and rank 0. |
| `characteristicPolynomial(a, n)` | `rm_linalgsmall_characteristic_polynomial` | Square `a`, dimension `n` | Coefficients of det(x I - A), highest power first, as `List<Integer128>` of length `n + 1`. The empty matrix gives [1]. |


Every function can report invalid input, a wrong length, or overflow.
`solve` also reports a singular matrix.

### `determinant(a, n)`

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `determinant(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** an `Integer128`. The empty determinant is 1.

**Errors:** `Length` when the array length is not `n * n`. `Overflow` when a value needs more than 128 bits. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.determinant(longArrayOf(3, 8, 4, 6), 2).value())
```

Output: `-14`.

### `characteristicPolynomial(a, n)`

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `characteristicPolynomial(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `List<Integer128>` of `n + 1` coefficients of det(x I - A), highest power first.

**Errors:** `Length` when the array length is not `n * n`. `Overflow` when a value needs more than 128 bits. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.characteristicPolynomial(longArrayOf(2), 1).get(1).value())
```

Output: `-2`.

### `solve(a, n, b)`

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `solve(a, n, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |
| `b` | `LongArray` | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** The numerators and one positive common denominator.

**Errors:** `Length` for a wrong size. `InvalidInput` for a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.solve(longArrayOf(2), 1, longArrayOf(3)).numerators().get(0).value())
```

Output: `3`.

### `adjugate(a, n)`

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `adjugate(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `List<Integer128>` of the adjugate in row order. A singular matrix is valid.

**Errors:** `Length` when the array length is not `n * n`. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.adjugate(longArrayOf(2), 1).get(0).value())
```

Output: `1`.

### `rank(a, rows, columns)`

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `rank(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The rank, as a number. An empty matrix has rank 0.

**Errors:** `Length` when the array length is not `rows * columns`. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.rank(longArrayOf(1, 2, 2, 4), 2, 2))
```

Output: `1`.

### `rref(a, rows, columns)`

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `rref(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The reduced row echelon form as a `GeneralSolution` in row order, and the rank.

**Errors:** `Length` when the array length is not `rows * columns`. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.rref(longArrayOf(1, 2), 1, 2).rank())
```

Output: `1`.

### `inverse(a, n)`

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `List<Rational>` of the inverse in row order.

**Errors:** `Length` when the matrix is not square or the length is wrong. `InvalidInput` for a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.inverse(longArrayOf(2, 1, 5, 3), 2).get(0).numerator().value())
```

Output: `3`.

### `inverseWithDeterminant(a, n)`

**In plain words:** The inverse and the determinant.

**Call:** `inverseWithDeterminant(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The inverse as a `GeneralSolution`, and the determinant as an `Integer128`.

**Errors:** As `inverse`. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.inverseWithDeterminant(longArrayOf(2, 0, 0, 2), 2).determinant().value())
```

Output: `4`.

### `matrixPower(a, n, power)`

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrixPower(a, n, power)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |
| `power` | integer | none | The power. | A whole number. A negative power uses the inverse. |

**Result:** a `List<Rational>` of the matrix to the power, in row order.

**Errors:** `Length` for a wrong size. `InvalidInput` for a negative power of a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.matrixPower(longArrayOf(1, 1, 0, 1), 2, 2).get(1).numerator().value())
```

Output: `2`.

### `trace(a, n)`

**In plain words:** The sum of the diagonal.

**Call:** `trace(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The sum of the diagonal, as an `Integer128`.

**Errors:** `Length` when the matrix is not square. `Overflow` when the sum is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.trace(longArrayOf(1, 2, 3, 4), 2).value())
```

Output: `5`.

### `transpose(a, rows, columns)`

**In plain words:** The transpose.

**Call:** `transpose(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** a `List<Integer128>` of the transpose, with `columns` rows, in row order.

**Errors:** `Length` when the array length is not `rows * columns`. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.transpose(longArrayOf(1, 2, 3, 4, 5, 6), 2, 3).get(1).value())
```

Output: `4`.

### `multiply(a, rows, k, b, columns)`

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply(a, rows, k, b, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `k` | integer | none | Columns of `a` and rows of `b`. | At least 0. |
| `b` | `LongArray` | none | The right matrix in row order. | Length `k * columns`. Each entry fits in 64 bits. |
| `columns` | integer | none | Number of columns of `b`. | At least 0. |

**Result:** a `List<Integer128>` of the product, `rows` by `columns`, in row order. Here `a` has `k` columns.

**Errors:** `Length` when a size is wrong. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.multiply(longArrayOf(1, 2), 1, 2, longArrayOf(3, 4), 1).get(0).value())
```

Output: `11`.

### `identity(n)`

**In plain words:** The identity matrix.

**Call:** `identity(n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | integer | none | Size of the identity matrix. | At least 0. |

**Result:** a `List<Integer128>` of the identity matrix in row order.

**Errors:** `InvalidInput` when `n` is negative. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.identity(2).get(0).value())
```

Output: `1`.

### `isSymmetric(a, n)`

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `isSymmetric(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** A `boolean`: true when the matrix equals its transpose.

**Errors:** `Length` when the matrix is not square. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.isSymmetric(longArrayOf(1, 2, 2, 1), 2))
```

Output: `true`.

### `isPositiveDefiniteExact(a, n)`

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `isPositiveDefiniteExact(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** A `boolean`: true when the matrix is symmetric and positive definite.

**Errors:** `Length` when the matrix is not square. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.isPositiveDefiniteExact(longArrayOf(2, 0, 0, 2), 2))
```

Output: `true`.

### `nullspace(a, rows, columns)`

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** A basis of the null space as a `GeneralSolution`, one vector of `columns` entries after another, and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.nullspace(longArrayOf(1, 1), 1, 2).count())
```

Output: `1`.

### `nullspaceInteger(a, rows, columns)`

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspaceInteger(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** A null space basis of whole numbers with no common factor in a vector, and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.nullspaceInteger(longArrayOf(1, 1), 1, 2).values().get(0).numerator().value())
```

Output: `-1`.

### `columnSpace(a, rows, columns)`

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `columnSpace(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The pivot columns as whole numbers, and the rank.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.columnSpace(longArrayOf(1, 2, 2, 4), 2, 2).count())
```

Output: `1`.

### `rowSpace(a, rows, columns)`

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `rowSpace(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The nonzero rows of the reduced row echelon form as a `GeneralSolution`, and the rank.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.rowSpace(longArrayOf(1, 2, 2, 4), 2, 2).count())
```

Output: `1`.

### `rankNullity(a, rows, columns)`

**In plain words:** The rank and the nullity.

**Call:** `rankNullity(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The rank and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.rankNullity(longArrayOf(1, 2, 2, 4), 2, 2).nullity())
```

Output: `1`.

### `solveGeneral(a, rows, columns, b)`

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solveGeneral(a, rows, columns, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | `LongArray` | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** One particular solution and a null space basis as a `GeneralSolution`. There is no result (`null`) when the system has no solution.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.solveGeneral(longArrayOf(2), 1, 1, longArrayOf(3))!!.particular().get(0).numerator().value())
```

Output: `3`.

### `leastSquaresExact(a, rows, columns, b)`

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `leastSquaresExact(a, rows, columns, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | `LongArray` | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** a `List<Rational>` of the exact least-squares solution, one for each column.

**Errors:** `InvalidInput` when the matrix has no full column rank. `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.leastSquaresExact(longArrayOf(1, 1), 2, 1, longArrayOf(1, 3)).get(0).numerator().value())
```

Output: `2`.

### `residualExact(a, rows, columns, b, x)`

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residualExact(a, rows, columns, b, x)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | `LongArray` | none | The right side. | Length `rows`. Each entry fits in 64 bits. |
| `x` | `LongArray` | none | One fraction for each column. | Length `columns`. |

**Result:** The residual `b - A x` as a `GeneralSolution`, and its squared length as one fraction.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
var two = new Linalg.Rational(new Linalg.Integer128(2, 0), new Linalg.Integer128(1, 0));
println(Linalg.residualExact(longArrayOf(1), 1, 1, longArrayOf(3), List.of(two)).squaredNorm().numerator().value())
```

Output: `1`.

### `projectionMatrix(a, rows, columns)`

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projectionMatrix(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `LongArray` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** a `List<Rational>` of the projection onto the column space, `rows` by `rows`, in row order.

**Errors:** `InvalidInput` when the matrix has no full column rank. `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```kotlin
println(Linalg.projectionMatrix(longArrayOf(1, 0), 2, 1).get(0).numerator().value())
```

Output: `1`.

## Errors

Catch `LinalgException`. It is the unchecked Java exception. Its `kind()` is `INPUT`,
`LENGTH`, `OVERFLOW`, `NULL_POINTER` or `INTERNAL`. Its `argument()` names the input
at fault, and its `reason()` says why. The message has all three fields.
The example above prints one error:

```text
INPUT a the matrix is singular
```

To fix an error, change the input that `argument()` names. Check its length and its size.

## Release notes

The first Kotlin version has all functions of the C header, with result field names,
named and default arguments, and the structured errors of the Java package.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
