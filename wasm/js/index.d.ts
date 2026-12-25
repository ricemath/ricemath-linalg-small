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
/** Exact inverse, row-major reduced fractions. Throws LinalgError on invalid input, overflow or singularity. */
export function inverse(a: IntegerArray, n: number): Ratio[];
/** Exact inverse and determinant. Throws LinalgError on invalid input, overflow or singularity. */
export function inverseWithDeterminant(a: IntegerArray, n: number): { inverse: Ratio[]; determinant: bigint };
/** Matrix power; a negative power uses the inverse. Throws LinalgError on invalid input, overflow or singularity. */
export function matrixPower(a: IntegerArray, n: number, power: number | bigint): Ratio[];
/** Trace. Throws LinalgError on invalid input or overflow. */
export function trace(a: IntegerArray, n: number): bigint;
/** Transpose, row-major. Throws LinalgError on invalid input. */
export function transpose(a: IntegerArray, rows: number, columns: number): bigint[];
/** Product of a rows by k matrix and a k by c matrix. Throws LinalgError on invalid input or overflow. */
export function multiply(a: IntegerArray, b: IntegerArray, rows: number, k: number): bigint[];
/** The n by n identity matrix. Throws LinalgError when n is 0. */
export function identity(n: number): bigint[];
/** Whether the matrix is symmetric. Throws LinalgError on invalid input. */
export function isSymmetric(a: IntegerArray, n: number): boolean;
/** Whether the matrix is symmetric positive definite, exactly. Throws LinalgError on invalid input or overflow. */
export function isPositiveDefiniteExact(a: IntegerArray, n: number): boolean;
/** Null space basis, one vector of fractions per free column. Throws LinalgError on invalid input or overflow. */
export function nullspace(a: IntegerArray, rows: number, columns: number): Ratio[][];
/** Null space basis with coprime integer entries. Throws LinalgError on invalid input or overflow. */
export function nullspaceInteger(a: IntegerArray, rows: number, columns: number): bigint[][];
/** Column space basis: the pivot columns. Throws LinalgError on invalid input or overflow. */
export function columnSpace(a: IntegerArray, rows: number, columns: number): bigint[][];
/** Row space basis: the non-zero rows of the reduced form. Throws LinalgError on invalid input or overflow. */
export function rowSpace(a: IntegerArray, rows: number, columns: number): Ratio[][];
/** Rank and nullity. Throws LinalgError on invalid input or overflow. */
export function rankNullity(a: IntegerArray, rows: number, columns: number): { rank: number; nullity: number };
/** General solution of A x = b, or null when inconsistent. Throws LinalgError on invalid input or overflow. */
export function solveGeneral(a: IntegerArray, rows: number, columns: number, b: IntegerArray): { particular: Ratio[]; nullspaceBasis: Ratio[][]; nullity: number } | null;
/** Exact least squares. Throws LinalgError (kind RankDeficient) without full column rank. */
export function leastSquaresExact(a: IntegerArray, rows: number, columns: number, b: IntegerArray): Ratio[];
/** Exact residual and squared norm. Throws LinalgError on invalid input or overflow. */
export function residualExact(a: IntegerArray, rows: number, columns: number, b: IntegerArray, x: { numerator: number | bigint; denominator: number | bigint }[]): { residual: Ratio[]; squaredNorm: Ratio };
/** Projection matrix onto the column space. Throws LinalgError (kind RankDeficient) without full column rank. */
export function projectionMatrix(a: IntegerArray, rows: number, columns: number): Ratio[];
