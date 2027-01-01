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
| `solve(a, n, b)` | `rm_linalgsmall_solve` | Square `a`, dimension `n`, right side `b` of length `n` | The answer of `A x = b` as a `Solution` record. `numerators()` has `n` integers. `denominator()` is their positive common denominator. T <<cut 26 chars by kit>>
| `adjugate(a, n)` | `rm_linalgsmall_adjugate` | Square `a`, dimension `n`; singular matrices are valid | A matrix built from cofactors, with A times its adjugate equal to the determinant times the identity matrix. Returns `List<Integer128> <<cut 17 chars by kit>>
| `rank(a, rows, columns)` | `rm_linalgsmall_rank` | Rectangular `a` and its dimensions | How many rows of a matrix are independent of each other. Returns a `long`. An empty matrix has rank 0. |
| `rref(a, rows, columns)` | `rm_linalgsmall_rref` | Rectangular `a` and its dimensions | The staircase form with exact fractions as a `RowReduction` record. `values()` has reduced `Rational` entries in row order. `rank()` is the rank. An e <<cut 45 chars by kit>>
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
| `a` | `LongArray` | 
KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 16138 bytes)

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
