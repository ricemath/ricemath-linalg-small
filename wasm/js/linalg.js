/** Exact integer linear algebra. See README.md for examples and error rules. */

/** An input or arithmetic error, with the Rust error kind and argument. */
export class LinalgError extends Error {
  /** @param {string} kind @param {string} argument @param {string} reason */
  constructor(kind, argument, reason) {
    super(`${argument}: ${reason}`);
    this.name = 'LinalgError';
    this.kind = kind;
    this.argument = argument;
    this.reason = reason;
  }
}

/** @typedef {import('./index.js').IntegerArray} IntegerArray */
/** @typedef {{raw_reset():void, raw_push(value:bigint,right:number):number,
 * raw_run(op:number,rows:number,columns:number):number, raw_len(message:number):number,
 * raw_word(index:number,high:number):bigint, raw_message(index:number):number}} Boundary */
/** @type {Boundary | undefined} */
let boundary;

/** Load wasm bytes or a compiled module. Call once before using the functions.
 * @param {BufferSource | WebAssembly.Module | WebAssembly.Instance} source @returns {Promise<void>} */
export async function init(source) {
  const instance = source instanceof WebAssembly.Instance ? source
    : source instanceof WebAssembly.Module ? await WebAssembly.instantiate(source, {})
    : (await WebAssembly.instantiate(source, {})).instance;
  const exports = instance.exports;
  for (const name of ['raw_reset', 'raw_push', 'raw_run', 'raw_len', 'raw_word', 'raw_message']) {
    if (typeof exports[name] !== 'function') throw new LinalgError('InvalidInput', 'source', `missing wasm export ${name}`);
  }
  boundary = /** @type {Boundary} */ (/** @type {unknown} */ (exports));
}

/** @param {number} value @param {string} name */
function dimension(value, name) {
  if (!Number.isInteger(value) || value < 0 || value > 0xffffffff) {
    throw new LinalgError('InvalidInput', name, 'must be an unsigned 32-bit integer');
  }
  return value;
}

/** @param {number | bigint} value @param {string} name */
function integer(value, name) {
  if (typeof value !== 'bigint' && (typeof value !== 'number' || !Number.isSafeInteger(value))) {
    throw new LinalgError('InvalidInput', name, 'entries must be bigint or safe integer numbers');
  }
  const exact = BigInt(value);
  if (exact < -(1n << 63n) || exact >= (1n << 63n)) {
    throw new LinalgError('InvalidInput', name, 'entry must fit in a signed 64-bit integer');
  }
  return exact;
}

/** @param {Boundary} wasm @param {IntegerArray} values @param {number} right @param {string} name */
function input(wasm, values, right, name) {
  if (!Array.isArray(values) && !(ArrayBuffer.isView(values) && !(values instanceof DataView))) {
    throw new LinalgError('InvalidInput', name, 'must be an array or typed array');
  }
  for (const value of values) {
    if (wasm.raw_push(integer(value, name), right)) throw new LinalgError('InvalidInput', name, 'size exceeds wasm memory');
  }
}

/** @param {number} op @param {IntegerArray} a @param {number} rows @param {number} columns @param {IntegerArray} [b] */
function compute(op, a, rows, columns, b = []) {
  const wasm = boundary;
  if (!wasm) throw new LinalgError('InvalidInput', 'init', 'load the wasm module first');
  wasm.raw_reset();
  try {
    dimension(rows, 'rows');
    dimension(columns, 'columns');
    input(wasm, a, 0, 'a');
    input(wasm, b, 1, 'b');
    const code = wasm.raw_run(op, rows, columns);
    if (code) {
      let message = '';
      for (let i = 0; i < wasm.raw_len(1); i++) message += String.fromCharCode(wasm.raw_message(i));
      const split = message.indexOf(':');
      const argument = code === 3 || split < 0 ? 'a' : message.slice(0, split);
      const reason = code === 3 || split < 0 ? message : message.slice(split + 1).trim();
      throw new LinalgError(['', 'InvalidInput', 'Length', 'Overflow', 'Singular', 'Write', 'RankDeficient'][code] ?? 'InvalidInput', argument, reason);
    }
    return Array.from({ length: wasm.raw_len(0) }, (_, i) =>
      BigInt.asUintN(64, wasm.raw_word(i, 0)) | (wasm.raw_word(i, 1) << 64n));
  } finally {
    wasm.raw_reset();
  }
}

/** Exact determinant of a row-major n by n matrix. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} n @returns {bigint} */
export function determinant(a, n) { return compute(0, a, n, n)[0]; }

/** Solve A x = b, with reduced numerators and one positive denominator.
 * Throws LinalgError on invalid input, overflow or a singular matrix.
 * @param {IntegerArray} a @param {number} n @param {IntegerArray} b */
export function solve(a, n, b) {
  const [denominator, ...numerators] = compute(1, a, n, n, b);
  return { numerators, denominator };
}

/** Row-major adjugate. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} n @returns {bigint[]} */
export function adjugate(a, n) { return compute(2, a, n, n); }

/** Coefficients of det(x I - A), highest power first. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} n @returns {bigint[]} */
export function characteristicPolynomial(a, n) { return compute(3, a, n, n); }

/** Rank over the rationals. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns @returns {number} */
export function rank(a, rows, columns) { return Number(compute(4, a, rows, columns)[0]); }

/** Reduced row echelon form, with row-major reduced fractions. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns */
export function rref(a, rows, columns) {
  const [pivots, ...values] = compute(5, a, rows, columns);
  const entries = [];
  for (let i = 0; i < values.length; i += 2) entries.push({ numerator: values[i], denominator: values[i + 1] });
  return { rank: Number(pivots), entries };
}

/** @param {bigint[]} values @returns {{numerator: bigint, denominator: bigint}[]} */
function fractions(values) {
  const entries = [];
  for (let i = 0; i + 1 < values.length; i += 2) entries.push({ numerator: values[i], denominator: values[i + 1] });
  return entries;
}

/** Split a flat list of fractions into vectors of `size` entries. @param {bigint[]} values @param {number} size */
function vectors(values, size) {
  const entries = fractions(values);
  return Array.from({ length: size === 0 ? 0 : entries.length / size }, (_, i) => entries.slice(i * size, (i + 1) * size));
}

/** @param {bigint[]} values @param {number} size */
function chunks(values, size) {
  return Array.from({ length: size === 0 ? 0 : values.length / size }, (_, i) => values.slice(i * size, (i + 1) * size));
}

/** Exact inverse of a row-major n by n matrix, as reduced fractions. Throws LinalgError on invalid input,
 * overflow or a singular matrix.
 * @param {IntegerArray} a @param {number} n */
export function inverse(a, n) { return fractions(compute(6, a, n, n)); }

/** Exact inverse and determinant. Throws LinalgError on invalid input, overflow or a singular matrix.
 * @param {IntegerArray} a @param {number} n */
export function inverseWithDeterminant(a, n) {
  const [determinant, ...rest] = compute(7, a, n, n);
  return { inverse: fractions(rest), determinant };
}

/** The matrix to an integer power; a negative power uses the inverse. Throws LinalgError on invalid input,
 * overflow or a singular matrix with a negative power.
 * @param {IntegerArray} a @param {number} n @param {number | bigint} power */
export function matrixPower(a, n, power) { return fractions(compute(8, a, n, n, [power])); }

/** Trace of a row-major n by n matrix. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} n @returns {bigint} */
export function trace(a, n) { return compute(9, a, n, n)[0]; }

/** Transpose of a row-major matrix. Throws LinalgError on invalid input.
 * @param {IntegerArray} a @param {number} rows @param {number} columns @returns {bigint[]} */
export function transpose(a, rows, columns) { return compute(10, a, rows, columns); }

/** Product of a rows by k matrix and a k by c matrix; c comes from the length of b. Throws LinalgError on
 * invalid input or overflow.
 * @param {IntegerArray} a @param {IntegerArray} b @param {number} rows @param {number} k @returns {bigint[]} */
export function multiply(a, b, rows, k) { return compute(11, a, rows, k, b); }

/** The n by n identity matrix. Throws LinalgError when n is 0.
 * @param {number} n @returns {bigint[]} */
export function identity(n) { return compute(12, [], n, n); }

/** Whether a row-major n by n matrix is symmetric. Throws LinalgError on invalid input.
 * @param {IntegerArray} a @param {number} n @returns {boolean} */
export function isSymmetric(a, n) { return compute(13, a, n, n)[0] === 1n; }

/** Whether a matrix is symmetric positive definite, exactly. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} n @returns {boolean} */
export function isPositiveDefiniteExact(a, n) { return compute(14, a, n, n)[0] === 1n; }

/** Basis of the null space, one vector of fractions per free column. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns */
export function nullspace(a, rows, columns) {
  const [, ...rest] = compute(15, a, rows, columns);
  return vectors(rest, columns);
}

/** Basis of the null space with coprime integer entries. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns @returns {bigint[][]} */
export function nullspaceInteger(a, rows, columns) {
  const [, ...rest] = compute(16, a, rows, columns);
  return chunks(rest, columns);
}

/** Basis of the column space: the pivot columns of the matrix. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns @returns {bigint[][]} */
export function columnSpace(a, rows, columns) {
  const [, ...rest] = compute(17, a, rows, columns);
  return chunks(rest, rows);
}

/** Basis of the row space: the non-zero rows of the reduced form. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns */
export function rowSpace(a, rows, columns) {
  const [, ...rest] = compute(18, a, rows, columns);
  return vectors(rest, columns);
}

/** Rank and nullity. Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns */
export function rankNullity(a, rows, columns) {
  const [r, n] = compute(19, a, rows, columns);
  return { rank: Number(r), nullity: Number(n) };
}

/** General solution of A x = b: a particular solution and a null space basis, or null when there is no solution.
 * Throws LinalgError on invalid input or overflow.
 * @param {IntegerArray} a @param {number} rows @param {number} columns @param {IntegerArray} b */
export function solveGeneral(a, rows, columns, b) {
  const [status, nullity, ...rest] = compute(20, a, rows, columns, b);
  if (status === 0n) return null;
  const entries = fractions(rest);
  return {
    particular: entries.slice(0, columns),
    nullspaceBasis: vectors(rest.slice(2 * columns), columns),
    nullity: Number(nullity),
  };
}

/** Exact least-squares solution of A x = b by the normal equations. Throws LinalgError (kind RankDeficient)
 * when the columns are dependent.
 * @param {IntegerArray} a @param {number} rows @param {number} columns @param {IntegerArray} b */
export function leastSquaresExact(a, rows, columns, b) { return fractions(compute(21, a, rows, columns, b)); }

/** Exact residual b - A x and its squared norm, for x given as fractions. Throws LinalgError on invalid input.
 * @param {IntegerArray} a @param {number} rows @param {number} columns @param {IntegerArray} b
 * @param {{numerator: number | bigint, denominator: number | bigint}[]} x */
export function residualExact(a, rows, columns, b, x) {
  const flat = [...b];
  for (const r of x) flat.push(r.numerator, r.denominator);
  const [num, den, ...rest] = compute(22, a, rows, columns, flat);
  return { residual: fractions(rest), squaredNorm: { numerator: num, denominator: den } };
}

/** Projection matrix A (A'A)^-1 A' (rows by rows), as fractions. Throws LinalgError (kind RankDeficient)
 * when the columns are dependent.
 * @param {IntegerArray} a @param {number} rows @param {number} columns */
export function projectionMatrix(a, rows, columns) { return fractions(compute(23, a, rows, columns)); }
