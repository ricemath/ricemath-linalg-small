import { call, engine, excelError } from "./engine.ts";
import type { Fraction } from "./engine.ts";

const MAX_DIMENSION = 0xffffffff;

function dimension(value: number, name: string): number {
  if (!Number.isInteger(value) || value < 0 || value > MAX_DIMENSION) {
    throw excelError("#NUM!", name);
  }
  return value;
}

function flatten(range: readonly (readonly number[])[], name: string): number[] {
  const out: number[] = [];
  for (const row of range) {
    for (const value of row) {
      if (!Number.isFinite(value)) {
        throw excelError("#NUM!", name);
      }
      out.push(value);
    }
  }
  return out;
}

function exact(value: bigint): number | string {
  return value >= -(2n ** 53n) && value <= 2n ** 53n ? Number(value) : value.toString();
}

/**
 * @customfunction DETERMINANT
 * Exact determinant of a square integer matrix.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 0 to 4294967295.
 * @returns Determinant, a number (digit text above 2^53).
 */
export function determinant(a: number[][], n: number): number | string {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => exact(engine().determinant(entries, size)));
}

/**
 * @customfunction RANK
 * Rank of an integer matrix over the rationals.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 0 to 4294967295.
 * @param columns Number of columns, a whole number from 0 to 4294967295.
 * @returns Rank, a whole number.
 */
export function rank(a: number[][], rows: number, columns: number): number {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => engine().rank(entries, r, c));
}

function column(values: readonly bigint[]): (number | string)[][] {
  return values.map((value) => [exact(value)]);
}

/**
 * @customfunction ECHELON
 * Reduced row echelon form of an integer matrix over the rationals.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 0 to 4294967295.
 * @param columns Number of columns, a whole number from 0 to 4294967295.
 * @returns Matrix of rows by columns; a fraction that is not whole is text like 7/6.
 */
export function echelon(a: number[][], rows: number, columns: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => {
    const { entries: cells } = engine().rref(entries, r, c);
    const out: (number | string)[][] = [];
    for (let i = 0; i < r; i++) {
      out.push(
        cells.slice(i * c, (i + 1) * c).map((cell) => {
          const top = exact(cell.numerator);
          return cell.denominator === 1n
            ? top
            : `${String(cell.numerator)}/${String(cell.denominator)}`;
        }),
      );
    }
    return out;
  });
}

/**
 * @customfunction POLYNOMIAL
 * Coefficients of the characteristic polynomial det(x I - A), highest power first.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 0 to 4294967295.
 * @returns Column of n + 1 coefficients (digit text above 2^53).
 */
export function polynomial(a: number[][], n: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => column(engine().characteristicPolynomial(entries, size)));
}

/**
 * @customfunction SOLVE
 * Exact solution of A x = b: reduced numerators, then one positive denominator.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 0 to 4294967295.
 * @param b Right side, whole numbers that fit in 64 bits, as a range of n entries.
 * @returns Column of n numerators and then the denominator (digit text above 2^53).
 */
export function solve(a: number[][], n: number, b: number[][]): (number | string)[][] {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  const right = flatten(b, "b");
  return call(() => {
    const result = engine().solve(entries, size, right);
    return column([...result.numerators, result.denominator]);
  });
}

/**
 * @customfunction ADJUGATE
 * Adjugate of a square integer matrix.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 0 to 4294967295.
 * @returns Matrix of n rows and n columns (digit text above 2^53).
 */
export function adjugate(a: number[][], n: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => {
    const flat = engine().adjugate(entries, size);
    const out: (number | string)[][] = [];
    for (let i = 0; i < size; i++) {
      out.push(flat.slice(i * size, (i + 1) * size).map(exact));
    }
    return out;
  });
}

/** A fraction as a cell: a number when whole, else text like 3/2. */
function fraction(value: Fraction): number | string {
  return value.denominator === 1n
    ? exact(value.numerator)
    : `${String(value.numerator)}/${String(value.denominator)}`;
}

function grid<T>(
  values: readonly T[],
  columns: number,
  cell: (v: T) => number | string,
): (number | string)[][] {
  const out: (number | string)[][] = [];
  for (let i = 0; i < values.length; i += columns) {
    out.push(values.slice(i, i + columns).map(cell));
  }
  return out;
}

/** Vectors as rows. No vector gives one row of zeros. */
function vectorRows<T>(
  vectors: readonly (readonly T[])[],
  columns: number,
  cell: (v: T) => number | string,
): (number | string)[][] {
  return vectors.length === 0
    ? [new Array<number>(columns).fill(0)]
    : vectors.map((v) => v.map(cell));
}

/** Read a cell as a fraction: a whole number or text like 3/2. */
function parseFraction(value: unknown, name: string): Fraction {
  const [top = "", bottom = "1"] = String(value).split("/");
  if (!/^-?\d+$/u.test(top) || !/^\d+$/u.test(bottom) || BigInt(bottom) === 0n) {
    throw excelError("#NUM!", name);
  }
  return { numerator: BigInt(top), denominator: BigInt(bottom) };
}

/**
 * @customfunction INVERSE
 * Exact inverse of a square integer matrix.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 1 to 4294967295.
 * @returns Matrix of n rows and n columns; a fraction that is not whole is text like 3/2.
 */
export function inverse(a: number[][], n: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => grid(engine().inverse(entries, size), size, fraction));
}

/**
 * @customfunction INVERSEDET
 * Exact inverse of a square integer matrix and its determinant.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 1 to 4294967295.
 * @returns Matrix of n rows with the inverse, then one row with the determinant in its first cell.
 */
export function inversedet(a: number[][], n: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => {
    const got = engine().inverseWithDeterminant(entries, size);
    const last: (number | string)[] = new Array<number | string>(size).fill("");
    last[0] = exact(got.determinant);
    return [...grid(got.inverse, size, fraction), last];
  });
}

/**
 * @customfunction MATRIXPOWER
 * A square integer matrix to a whole power. A negative power uses the inverse.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 1 to 4294967295.
 * @param power The power, a whole number.
 * @returns Matrix of n rows and n columns; a fraction that is not whole is text like 3/2.
 */
export function matrixpower(a: number[][], n: number, power: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  if (!Number.isSafeInteger(power)) {
    throw excelError("#NUM!", "power");
  }
  return call(() => grid(engine().matrixPower(entries, size, power), size, fraction));
}

/**
 * @customfunction TRACE
 * Trace of a square integer matrix: the sum of the diagonal.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 0 to 4294967295.
 * @returns Trace, a number (digit text above 2^53).
 */
export function trace(a: number[][], n: number): number | string {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => exact(engine().trace(entries, size)));
}

/**
 * @customfunction TRANSPOSE
 * Transpose of an integer matrix.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 0 to 4294967295.
 * @param columns Number of columns, a whole number from 0 to 4294967295.
 * @returns Matrix of columns rows and rows columns.
 */
export function transpose(a: number[][], rows: number, columns: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => grid(engine().transpose(entries, r, c), r, exact));
}

/**
 * @customfunction MULTIPLY
 * Product of two integer matrices.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by k.
 * @param b Matrix entries, whole numbers that fit in 64 bits, as a range of k by columns.
 * @param rows Number of rows of a, a whole number from 0 to 4294967295.
 * @param k Number of columns of a and rows of b, a whole number from 0 to 4294967295.
 * @returns Matrix of rows rows (digit text above 2^53).
 */
export function multiply(
  a: number[][],
  b: number[][],
  rows: number,
  k: number,
): (number | string)[][] {
  const left = flatten(a, "a");
  const right = flatten(b, "b");
  const r = dimension(rows, "rows");
  const inner = dimension(k, "k");
  const columns = inner === 0 ? 0 : right.length / inner;
  if (!Number.isInteger(columns)) {
    throw excelError("#VALUE!", "b");
  }
  return call(() => grid(engine().multiply(left, right, r, inner), columns, exact));
}

/**
 * @customfunction IDENTITY
 * The identity matrix.
 * @param n Number of rows and columns, a whole number from 1 to 4294967295.
 * @returns Matrix of n rows and n columns.
 */
export function identity(n: number): (number | string)[][] {
  const size = dimension(n, "n");
  return call(() => grid(engine().identity(size), size, exact));
}

/**
 * @customfunction ISSYMMETRIC
 * Whether a square integer matrix equals its transpose.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 0 to 4294967295.
 * @returns TRUE or FALSE.
 */
export function issymmetric(a: number[][], n: number): boolean {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => engine().isSymmetric(entries, size));
}

/**
 * @customfunction ISPOSDEF
 * Whether a square integer matrix is symmetric and positive definite, exactly.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of n rows and n columns.
 * @param n Number of rows and columns, a whole number from 1 to 4294967295.
 * @returns TRUE or FALSE.
 */
export function isposdef(a: number[][], n: number): boolean {
  const entries = flatten(a, "a");
  const size = dimension(n, "n");
  return call(() => engine().isPositiveDefiniteExact(entries, size));
}

/**
 * @customfunction NULLSPACE
 * Basis of the null space of an integer matrix. Each basis vector is one row.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @returns One row for each basis vector; one row of zeros when the null space has only zero.
 */
export function nullspace(a: number[][], rows: number, columns: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => vectorRows(engine().nullspace(entries, r, c), c, fraction));
}

/**
 * @customfunction NULLSPACEINT
 * Basis of the null space of an integer matrix with whole numbers. Each basis vector is one row.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @returns One row for each basis vector; one row of zeros when the null space has only zero.
 */
export function nullspaceint(a: number[][], rows: number, columns: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => vectorRows(engine().nullspaceInteger(entries, r, c), c, exact));
}

/**
 * @customfunction COLUMNSPACE
 * Basis of the column space of an integer matrix: its pivot columns. Each basis vector is one row.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @returns One row for each basis vector; one row of zeros when the rank is 0.
 */
export function columnspace(a: number[][], rows: number, columns: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => vectorRows(engine().columnSpace(entries, r, c), r, exact));
}

/**
 * @customfunction ROWSPACE
 * Basis of the row space of an integer matrix: the non-zero rows of its echelon form.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @returns One row for each basis vector; one row of zeros when the rank is 0.
 */
export function rowspace(a: number[][], rows: number, columns: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => vectorRows(engine().rowSpace(entries, r, c), c, fraction));
}

/**
 * @customfunction RANKNULLITY
 * Rank and nullity of an integer matrix.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 0 to 4294967295.
 * @param columns Number of columns, a whole number from 0 to 4294967295.
 * @returns One row: the rank, then the nullity.
 */
export function ranknullity(a: number[][], rows: number, columns: number): number[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => {
    const got = engine().rankNullity(entries, r, c);
    return [[got.rank, got.nullity]];
  });
}

/**
 * @customfunction SOLVEGENERAL
 * General solution of A x = b: a particular solution and a null space basis.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @param b Right side, whole numbers that fit in 64 bits, as a range of rows entries.
 * @returns First row the particular solution, then one row for each null space vector. #N/A when there is no solution.
 */
export function solvegeneral(
  a: number[][],
  rows: number,
  columns: number,
  b: number[][],
): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  const right = flatten(b, "b");
  return call(() => {
    const got = engine().solveGeneral(entries, r, c, right);
    if (got === null) {
      throw excelError("#N/A", "no solution");
    }
    return [got.particular.map(fraction), ...got.nullspaceBasis.map((v) => v.map(fraction))];
  });
}

/**
 * @customfunction LEASTSQUARES
 * Exact least-squares solution of A x = b. A needs full column rank.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @param b Right side, whole numbers that fit in 64 bits, as a range of rows entries.
 * @returns Column of columns entries; a fraction that is not whole is text like 5/6.
 */
export function leastsquares(
  a: number[][],
  rows: number,
  columns: number,
  b: number[][],
): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  const right = flatten(b, "b");
  return call(() =>
    engine()
      .leastSquaresExact(entries, r, c, right)
      .map((v) => [fraction(v)]),
  );
}

/**
 * @customfunction RESIDUAL
 * Exact residual b - A x and its squared norm.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @param b Right side, whole numbers that fit in 64 bits, as a range of rows entries.
 * @param x The solution, as a range of columns entries; a fraction is text like 5/6.
 * @returns Column of rows residual entries, then the squared norm.
 */
export function residual(
  a: number[][],
  rows: number,
  columns: number,
  b: number[][],
  x: unknown[][],
): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  const right = flatten(b, "b");
  const point = x.flat().map((v) => parseFraction(v, "x"));
  return call(() => {
    const got = engine().residualExact(entries, r, c, right, point);
    return [...got.residual, got.squaredNorm].map((v) => [fraction(v)]);
  });
}

/**
 * @customfunction PROJECTION
 * Projection matrix onto the column space of A. A needs full column rank.
 * @param a Matrix entries, whole numbers that fit in 64 bits, as a range of rows by columns.
 * @param rows Number of rows, a whole number from 1 to 4294967295.
 * @param columns Number of columns, a whole number from 1 to 4294967295.
 * @returns Matrix of rows rows and rows columns; a fraction that is not whole is text like 1/2.
 */
export function projection(a: number[][], rows: number, columns: number): (number | string)[][] {
  const entries = flatten(a, "a");
  const r = dimension(rows, "rows");
  const c = dimension(columns, "columns");
  return call(() => grid(engine().projectionMatrix(entries, r, c), r, fraction));
}
