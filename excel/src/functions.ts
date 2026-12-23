import { call, engine, excelError } from './engine.ts';

const MAX_DIMENSION = 0xffffffff;

function dimension(value: number, name: string): number {
  if (!Number.isInteger(value) || value < 0 || value > MAX_DIMENSION) {
    throw excelError('#NUM!', name);
  }
  return value;
}

function flatten(range: readonly (readonly number[])[], name: string): number[] {
  const out: number[] = [];
  for (const row of range) {
    for (const value of row) {
      if (!Number.isFinite(value)) {
        throw excelError('#NUM!', name);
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
  const entries = flatten(a, 'a');
  const size = dimension(n, 'n');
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
  const entries = flatten(a, 'a');
  const r = dimension(rows, 'rows');
  const c = dimension(columns, 'columns');
  return call(() => engine().rank(entries, r, c));
}
