# @ricemath/linalg-small

Languages: [Rust](../../docs/pages/functions.md) | [C](../../docs/c-api.md) | [JavaScript and TypeScript](README.md) | [Python](../../python/README.md) | [R](../../r/README.md) | [Java](../../java/README.md) | [C# and .NET](../../csharp/README.md) | [COBOL](../../cobol/README.md)

Exact linear algebra for small integer matrices, for browsers and Node.
The Rust code computes with signed 128-bit integers. It reports overflow.
It does not round results. This package has no runtime dependency.
Nothing is published yet.

## Build and install

From the repository root, run `tools/gate.sh`.
The gate builds the wasm file and checks the package.
It needs the installed Rust target `wasm32-unknown-unknown`, Node and `tsc`.
To install the local package, run `npm install ./wasm/js` from this repository.
The package includes the ES module, TypeScript types, wasm file and both licences.

## Node example

```js
import { readFile } from 'node:fs/promises';
import { init, determinant } from '@ricemath/linalg-small';

const path = import.meta.resolve('@ricemath/linalg-small/linalg_small.wasm');
await init(await readFile(new URL(path)));
console.log(determinant([3, 8, 4, 6], 2));
// -14n
```

In a browser, serve the package files and import `init` and `determinant`
from `linalg.js`. Load the bytes with
`await init(await (await fetch('./linalg_small.wasm')).arrayBuffer())`.
A compiled `WebAssembly.Module` or a `WebAssembly.Instance` also works with `init`.
Call `init` before any calculation. Calculations are synchronous.
Calling `init` again replaces the module for later calls.

## Input and output

Store matrices in row order in a flat array or typed array.
Entries must be safe integer numbers or signed 64-bit `bigint` values.
Use `bigint` above the exact range of JavaScript numbers.
Dimensions are unsigned 32-bit integer numbers.
Outputs that can exceed the exact number range are `bigint`.
No wasm pointer or work buffer is part of the JavaScript API.
Each call frees its temporary buffers on success and on error.
The wasm memory can keep pages for reuse. It cannot shrink.

## Functions

All examples below run after `init`.

| Function | Rule and example | Result |
|---|---|---|
| `determinant(a, n)` | Exact determinant; `determinant([3,8,4,6], 2)` | `-14n` |
| `solve(a, n, b)` | Solve A x = b; `solve([2], 1, [1])` | `{ numerators: [1n], denominator: 2n }` |
| `adjugate(a, n)` | Row-major adjugate; `adjugate([3,8,4,6], 2)` | `[6n,-8n,-4n,3n]` |
| `characteristicPolynomial(a, n)` | Coefficients of det(x I - A), highest first; `characteristicPolynomial([3,8,4,6], 2)` | `[1n,-9n,-14n]` |
| `rank(a, rows, columns)` | Rank over the rationals; `rank([0,2,4,0,3,6], 2, 3)` | `1` |
| `rref(a, rows, columns)` | Reduced row echelon form; `rref([2], 1, 1)` | `{ rank: 1, entries: [{ numerator: 1n, denominator: 1n }] }` |

`solve` returns one positive denominator. It and all numerators have no common factor.
`rref` returns reduced fractions with positive denominators, in row order.
The empty square matrix has determinant 1 and polynomial `[1n]`.
Its adjugate and solution numerators are empty. Its solution denominator is 1.
A matrix with a zero dimension has rank 0 and no echelon entries.

## Errors

Each function throws `LinalgError` for an invalid argument or arithmetic overflow.
`solve` also throws it for a singular matrix.
The fields are `kind`, `argument` and `reason`. The message joins argument and reason.
Kinds include `InvalidInput`, `Length`, `Overflow` and `Singular`.
For overflow, the argument is `a` and the reason names the calculation.

```js
import { determinant, LinalgError } from '@ricemath/linalg-small';
try {
  determinant([], 1);
} catch (error) {
  if (error instanceof LinalgError) {
    console.log(error.kind, error.argument, error.reason);
    // Length a length 0, expected 1
  } else {
    throw error;
  }
}
```

## Licence

MIT OR Apache-2.0. See `LICENSE-MIT` and `LICENSE-APACHE`.
