# ricemath-linalg-small for Java

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)
[JavaScript and TypeScript](../wasm/js/README.md) | [Python](../python/README.md) |
[R](../r/README.md) | [Java](../java/README.md) | [C# and .NET](../csharp/README.md)

Exact linear algebra for small integer matrices. Find determinants, solve systems,
and reduce matrices with exact fractions. Results do not round. An exact result
or inner value outside signed 128-bit range gives an error.

Use Java 22 or later. This package uses the final Foreign Function and Memory API.
It has no JNI code and no third-party dependency.

## Install

Maven: `mvn dependency:get -Dartifact=com.ricemath:ricemath-linalg-small:0.1.0`

Gradle: `implementation("com.ricemath:ricemath-linalg-small:0.1.0")`

If the registry does not have this version, build it from the source. Install a JDK 22 or later and Rust first.
Run these commands from the top folder of the download. They need no network.

```sh
cargo build --offline --locked --release -p ricemath-linalg-small-capi
mkdir -p target/java/classes
javac --release 22 -Xlint:all -Werror -d target/java/classes java/src/main/java/com/ricemath/linalgsmall/*.java
jar --create --file target/java/linalg-small.jar -C target/java/classes .
```

Add `target/java/linalg-small.jar` to your class path.
Use a native library built for your operating system and architecture.
On Linux its name is `libricemath_linalg_small_capi.so`.
On macOS it is `libricemath_linalg_small_capi.dylib`.
On Windows it is `ricemath_linalg_small_capi.dll`.

The loader tries these sources in order. It continues if a source cannot load.

1. The file named by the system property `ricemath.linalg-small.lib`.
2. The file named by the environment variable `RICEMATH_LINALG_SMALL_LIB`.
3. A resource at `/native/<library file name>` in the jar, if present.
   The loader copies it to a temporary folder and removes it at process exit.
4. The system library path, through `System.loadLibrary`.

The source jar built above needs a separate native library.
If all sources fail, `UnsatisfiedLinkError` names the property and expected file.
It retains each load failure as a suppressed cause.

## Example

Save this complete example as `Example.java`:

```java
import com.ricemath.linalgsmall.LinalgSmall;

public final class Example {
    private Example() {}

    public static void main(String[] args) {
        long[] a = {3, 8, 4, 6};
        System.out.println(LinalgSmall.determinant(a, 2).value());
    }
}
```

Compile and run on Linux from the same folder:

```sh
javac --release 22 -cp target/java/linalg-small.jar Example.java
java --enable-native-access=ALL-UNNAMED \
  -Dricemath.linalg-small.lib="$PWD/target/release/libricemath_linalg_small_capi.so" \
  -cp target/java/linalg-small.jar:. Example
```

Output:

```text
-14
```

On Windows, use `;` as the class path separator and the Windows library name.
Use `--enable-native-access=ALL-UNNAMED` for each program that calls the library.

## Inputs and results

All values have no physical units. Pass matrix entries as a flat `long[]` in row
order. Each entry is a signed 64-bit integer. Dimensions are nonnegative `int`
values. The array length must equal the product of the dimensions.

`Integer128` is a record with the unsigned `low` word and signed `high` word
of the C integer. Call `.value()` to get its exact `BigInteger` value.
`Rational` is a record with `numerator()` and positive `denominator()`, both
`Integer128` values. Fractions are reduced. Zero is 0/1.
Lists in returned results are immutable.

Each call copies its inputs to a confined arena. It closes that arena before it
returns. No native buffer survives a call. Calls with independent inputs can run
on more than one thread. Do not change an input array while a call copies it.

## Functions

Import `com.ricemath.linalgsmall.LinalgSmall`. All methods below are static.
The C names have the prefix `rm_linalgsmall_`.
All header functions have Java methods. The exception list is empty.
The 18 exact matrix functions call the C functions `rm_python_<name>`.
The header has no float forms, double forms, or callbacks.

| Java method | C function | Inputs | Result |
|---|---|---|---|
| `determinant(a, n)` | `rm_linalgsmall_determinant` | Square `a`, dimension `n` | One number that tells how a matrix scales area or volume, and if it has an inverse. Returns `Integer128`. The empty determinant is 1. |
| `solve(a, n, b)` | `rm_linalgsmall_solve` | Square `a`, dimension `n`, right side `b` of length `n` | The answer of `A x = b` as a `Solution` record. `numerators()` has `n` integers. `denominator()` is their positive common denominator. T <<cut 26 chars by kit>>
| `adjugate(a, n)` | `rm_linalgsmall_adjugate` | Square `a`, dimension `n`; singular matrices are valid | A matrix built from cofactors, with A times its adjugate equal to the determinant times the identity matrix. Returns `List<Integer128> <<cut 17 chars by kit>>
| `rank(a, rows, columns)` | `rm_linalgsmall_rank` | Rectangular `a` and its dimensions | How many rows of a matrix are independent of each other. Returns a `long`. An empty matrix has rank 0. |
| `rref(a, rows, columns)` | `rm_linalgsmall_rref` | Rectangular `a` and its dimensions | The staircase form with exact fractions as a `RowReduction` record. `values()` has reduced `Rational` entries in row order. `rank()` is the rank. An e <<cut 45 chars by kit>>
| `characteristicPolynomial(a, n)` | `rm_linalgsmall_characteristic_polynomial` | Square `a`, dimension `n` | Coefficients of det(x I - A), highest power first, as `List<Integer128>` of length `n + 1`. The empty matrix gives [1]. |

Every method can report invalid input, a wrong length, or overflow.
`solve` also reports a singular matrix.

### `determinant(a, n)`

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `determinant(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `long[]` or `int` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** an `Integer128`. The empty determinant is 1.

**Errors:** `Length` when the array length is not `n * n`. `Overflow` when a value needs more than 128 bits. Fix: give a matrix and sizes that fit the function.

**Example:**

```jshell
System.out.println(LinalgSmall.determinant(new long[]{3, 8, 4, 6}, 2).value());
```

Output: `-14`.

### `characteristicPolynomial(a, n)`

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `characteristicPolynomial(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `long[]` or `int` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `List<Integer128>` of `n + 1` coefficients of det(x I - A), highest power first.

**Errors:** `Length` when the array length is not `n * n`. `Overflow` when a value needs more than 128 bits. Fix: give a matrix and sizes that fit the function.

**Example:**

```jshell
System.out.println(LinalgSmall.characteristicPolynomial(new long[]{2}, 1).get(1).value());
```

Output: `-2`.

### `solve(a, n, b)`

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `solve(a, n, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `long[]` or `int` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |
| `b` | `long[]` or `int` | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** The numerators and one positive common denominator.

**Errors:** `Length` for a wrong size. `InvalidInput` for a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```jshell
System.out.println(LinalgSmall.solve(new long[]{2}, 1, new long[]{3}).numerators().get(0).value());
```

Output: `3`.

### `adjugate(a, n)`

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `adjugate(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `long[]` or `int` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `List<Integer128>` of the adjugate in row order. A singular matrix is valid.

**Errors:** `Length` when the array length is not `n * n`. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```jshell
System.out.println(LinalgSmall.adjugate(new long[]{2}, 1).get(0).value());
```

Output: `1`.

### `rank(a, rows, columns)`

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `rank(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `long[]` or `int` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The rank, as a number. An empty matrix has rank 0.

**Errors:** `Length` when the array length is not `rows * columns`. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```jshell
System.out.println(LinalgSmall.rank(new long[]{1, 2, 2, 4}, 2, 2));
```

Output: `1`.

### `rref(a, rows, columns)`

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `rref(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `long[]` or `int` | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The reduced row echelon form as a `List<Rational>` in row order, and the rank.

**Errors:** `Length` when the array length is not `rows * columns`. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```jshell
System.out.println(LinalgSmall.rref(new long[]{1, 2}, 1, 2).rank());
```

Output: `1`.

### `inverse(a, n)`

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `long[]` or `int` | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `List<Rational>` of the inverse in row order.

**Errors:** `Length` when the matrix is not square or the length is wrong. `InvalidInput` for a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```jshell
System.out.println(LinalgSmall.inverse(new long[]{2, 1, 5, 3}, 2).get(0).numerator().value());
```

Output: `3`.

### `inverseWithDeterminant(a, n)`

**In plain words:** The inverse and the determinant.

**Ca
KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 18067 bytes)

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
