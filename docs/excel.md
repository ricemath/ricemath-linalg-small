# Excel add-in

**Languages:** [Rust](pages/functions.md) | [C](c-api.md) | [JavaScript and TypeScript](../wasm/js/README.md) | [Go](go.md) | Excel

The add-in gives six Excel functions for small integer matrices. All results are exact.
The namespace is `LINALGSMALL`. The functions use the double-precision numbers of Excel.
A whole number that is larger than 2^53 comes back as digit text.

## Install

Nothing is published. The XLL chain follows in a later row.
To try the add-in, follow the owner steps in "Build and sideload".

## Quick start

Type this formula in a cell:

```text
=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)
```

The cell shows `1`. A bad argument shows an Excel error, such as `#NUM!`.

## Functions

| Excel name                | Rust function                                          |
| ------------------------- | ------------------------------------------------------ |
| `LINALGSMALL.ADJUGATE`    | `adjugate`                                             |
| `LINALGSMALL.DETERMINANT` | `determinant`                                          |
| `LINALGSMALL.ECHELON`     | `rref`                                                 |
| `LINALGSMALL.POLYNOMIAL`  | `characteristic_polynomial`                            |
| `LINALGSMALL.RANK`        | `rank`                                                 |
| `LINALGSMALL.SOLVE`       | `solve`                                                |

Each matrix argument is a range of whole numbers that fit in 64 bits.
Each size argument is a whole number from 0 to 4294967295.

### `ADJUGATE`

**In plain words:** The adjugate matrix of a square matrix.
**Call:** `=LINALGSMALL.ADJUGATE(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** A matrix of n rows and n columns.
**Errors:** `#NUM!` when `n` is not a valid size. `#VALUE!` when `a` has the wrong number of entries.
**Example:** `=LINALGSMALL.ADJUGATE({2,1;5,3}, 2)` gives `3 -1 | -5 2`.
**Method:** Exact integer arithmetic (Rust function `adjugate`).

### `DETERMINANT`

**In plain words:** The determinant of a square matrix.
**Call:** `=LINALGSMALL.DETERMINANT(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** One whole number.
**Errors:** `#NUM!` when `n` is not a valid size. `#VALUE!` when `a` has the wrong number of entries.
**Example:** `=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)` gives `1`.
**Method:** Exact integer arithmetic (Rust function `determinant`).

### `ECHELON`

**In plain words:** The reduced row echelon form of a matrix.
**Call:** `=LINALGSMALL.ECHELON(a, rows, columns)`
**Inputs:** `a`: matrix of rows by columns. `rows`, `columns`: the size.
**Result:** A matrix of rows by columns. A fraction that is not whole is text, such as `7/6`.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.ECHELON({1,2,3;2,4,6}, 2, 3)` gives `1 2 3 | 0 0 0`.
**Method:** Exact rational arithmetic (Rust function `rref`).

### `POLYNOMIAL`

**In plain words:** The coefficients of the characteristic polynomial, highest power first.
**Call:** `=LINALGSMALL.POLYNOMIAL(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** A column of n + 1 coefficients.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.POLYNOMIAL({2,1;5,3}, 2)` gives `1 | -5 | 1`.
**Method:** Exact integer arithmetic (Rust function `characteristic_polynomial`).

### `RANK`

**In plain words:** The rank of a matrix.
**Call:** `=LINALGSMALL.RANK(a, rows, columns)`
**Inputs:** `a`: matrix of rows by columns. `rows`, `columns`: the size.
**Result:** One whole number.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.RANK({1,2,3;2,4,6}, 2, 3)` gives `1`.
**Method:** Exact rational arithmetic (Rust function `rank`).

### `SOLVE`

**In plain words:** The exact solution of A x = b.
**Call:** `=LINALGSMALL.SOLVE(a, n, b)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: size. `b`: right side, n entries.
**Result:** A column of n numerators, then one positive denominator.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries or a matrix with no single solution.
**Example:** `=LINALGSMALL.SOLVE({2,1;5,3}, 2, {1;2})` gives `1 | -1 | 1`.
**Method:** Exact rational arithmetic (Rust function `solve`).

## Errors

| Excel error | Cause                                                       |
| ----------- | ----------------------------------------------------------- |
| `#NUM!`     | An argument is not valid. The hover message names it.       |
| `#VALUE!`   | The data is wrong, for example a wrong number of entries.   |
| `#N/A`      | Reserved for a missing result.                              |

## Number types

Excel gives numbers as doubles. The add-in accepts whole numbers only.
A result above 2^53 is digit text, so that no digit is lost.

## Accuracy

The results are exact. No rounding happens in the library.

## Release notes

Version 0.1.0: first version. Nothing is published.

## Help

See [the JavaScript guide](../wasm/js/README.md) for the wasm wrapper under the add-in.

## Technical notes

How it works: one shared runtime page loads the wasm module and associates each function.
The build writes `functions.json` from the JSDoc of `excel/src/functions.ts`.
The Rust functions run inside the wasm module.

### Build and sideload (owner steps, not run by the gate)

1. Run `node excel/tools/addin.mjs build target/excel/dist`.
2. Serve `target/excel/dist` over HTTPS on `localhost:3000`. The URLs in the manifest are placeholders.
3. In Excel, use Insert > Add-ins > Upload My Add-in and choose the manifest.
4. The online `office-addin-manifest validate` is an owner check.

### Lint and tests

The gate runs these Excel steps: `functions.json` check, `tsc --strict`, eslint, prettier,
the manifest check, the tests under Node and the add-in build.
Install the host tools once:
`npm install --prefix ~/.local/share/ricemath-js-tools typescript eslint typescript-eslint prettier @types/node`.
A lint exception has this form only: `// eslint-disable-next-line <rule> -- <reason>`.

### Example

The table is the output of `excel/examples/example.ts`. The test `excel/tests/docs.test.ts` keeps it equal.

<!-- expected output of excel/examples/example.ts -->

```text
=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)         1
=LINALGSMALL.RANK({1,2,3;2,4,6}, 2, 3)         1
=LINALGSMALL.ADJUGATE({2,1;5,3}, 2)            3 -1 | -5 2
=LINALGSMALL.POLYNOMIAL({2,1;5,3}, 2)          1 | -5 | 1
=LINALGSMALL.SOLVE({2,1;5,3}, 2, {1;2})        1 | -1 | 1
=LINALGSMALL.ECHELON({1,2,3;2,4,6}, 2, 3)      1 2 3 | 0 0 0
=LINALGSMALL.DETERMINANT({2,1;5,3}, 3)         #VALUE! a: length 4, expected 9
=LINALGSMALL.DETERMINANT({2,1;5,3}, -1)        #NUM! n
```

```ts
import { readFileSync } from "node:fs";
import { setEngine, setErrorFactory } from "../src/engine.ts";
import type { Engine } from "../src/engine.ts";
import { adjugate, determinant, echelon, polynomial, rank, solve } from "../src/functions.ts";

interface Wrapper extends Engine {
  init(source: BufferSource): Promise<void>;
}

type Cell = number | string;

/** Show a cell the way Excel does: 12 significant digits for a number. */
function show(cell: Cell): string {
  return typeof cell === "number" ? String(Number(cell.toPrecision(12))) : cell;
}

function format(formula: string, text: string): string {
  return `${formula.padEnd(46)} ${text}`;
}

function attempt(formula: string, fn: () => Cell | Cell[][]): string {
  try {
    const result = fn();
    const text = Array.isArray(result)
      ? result.map((r) => r.map(show).join(" ")).join(" | ")
      : show(result);
    return format(formula, text);
  } catch (error) {
    return format(formula, error instanceof Error ? error.message : String(error));
  }
}

const path = process.argv[2];
if (path === undefined) {
  throw new Error("usage: example.ts <path of the wasm file>");
}
const loaded: unknown = await import("../../wasm/js/linalg.js");
const wrapper = loaded as Wrapper;
await wrapper.init(readFileSync(path));
setEngine(wrapper);
setErrorFactory((code: string, message: string): Error => new Error(`${code} ${message}`));

const m = [
  [2, 1],
  [5, 3],
];
const wide = [
  [1, 2, 3],
  [2, 4, 6],
];
const lines = [
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)", () => determinant(m, 2)),
  attempt("=LINALGSMALL.RANK({1,2,3;2,4,6}, 2, 3)", () => rank(wide, 2, 3)),
  attempt("=LINALGSMALL.ADJUGATE({2,1;5,3}, 2)", () => adjugate(m, 2)),
  attempt("=LINALGSMALL.POLYNOMIAL({2,1;5,3}, 2)", () => polynomial(m, 2)),
  attempt("=LINALGSMALL.SOLVE({2,1;5,3}, 2, {1;2})", () => solve(m, 2, [[1], [2]])),
  attempt("=LINALGSMALL.ECHELON({1,2,3;2,4,6}, 2, 3)", () => echelon(wide, 2, 3)),
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, 3)", () => determinant(m, 3)),
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, -1)", () => determinant(m, -1)),
];
console.log(lines.join("\n"));
```

https://justanyone.com

<!-- user-page -->
