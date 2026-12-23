import { call, engine, excelError } from "./engine.ts";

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
