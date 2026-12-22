/** Safe integer numbers or exact signed 64-bit bigint entries, in row-major order. */
export type IntegerArray = readonly (number | bigint)[] | Int8Array | Uint8Array | Uint8ClampedArray | Int16Array | Uint16Array | Int32Array | Uint32Array | Float32Array | Float64Array | BigInt64Array | BigUint64Array;
/** A reduced fraction with a positive denominator. */
export interface Ratio { numerator: bigint; denominator: bigint; }
/** An input or arithmetic error. */
export class LinalgError extends Error {
  constructor(kind: string, argument: string, reason: string);
  kind: string;
  argument: string;
  reason: string;
}
/** Load the packaged wasm bytes or a compiled module before calling a function. */
export function init(source: BufferSource | WebAssembly.Module | WebAssembly.Instance): Promise<void>;
/** Exact determinant. Throws LinalgError on invalid input or overflow. */
export function determinant(a: IntegerArray, n: number): bigint;
/** Exact solution. Throws LinalgError on invalid input, overflow or singularity. */
export function solve(a: IntegerArray, n: number, b: IntegerArray): { numerators: bigint[]; denominator: bigint };
/** Row-major adjugate. Throws LinalgError on invalid input or overflow. */
export function adjugate(a: IntegerArray, n: number): bigint[];
/** Coefficients of det(x I - A), highest power first. Throws LinalgError on invalid input or overflow. */
export function characteristicPolynomial(a: IntegerArray, n: number): bigint[];
/** Rank over the rationals. Throws LinalgError on invalid input or overflow. */
export function rank(a: IntegerArray, rows: number, columns: number): number;
/** Row-major reduced fractions. Throws LinalgError on invalid input or overflow. */
export function rref(a: IntegerArray, rows: number, columns: number): { rank: number; entries: Ratio[] };
