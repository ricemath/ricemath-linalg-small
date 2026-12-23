/** The part of the wasm wrapper (`wasm/js/linalg.js`) that the custom functions use. */
export interface Engine {
  determinant(a: readonly number[], n: number): bigint;
  rank(a: readonly number[], rows: number, columns: number): number;
  rref(
    a: readonly number[],
    rows: number,
    columns: number,
  ): { rank: number; entries: { numerator: bigint; denominator: bigint }[] };
  characteristicPolynomial(a: readonly number[], n: number): bigint[];
  solve(
    a: readonly number[],
    n: number,
    b: readonly number[],
  ): { numerators: bigint[]; denominator: bigint };
  adjugate(a: readonly number[], n: number): bigint[];
}

/** An Excel error code. */
export type ExcelErrorCode = "#NUM!" | "#N/A" | "#VALUE!";

/** The error shape of the wrapper. */
interface LinalgLike extends Error {
  kind: string;
  argument: string;
}

let current: Engine | undefined;
let makeError: (code: ExcelErrorCode, message: string) => Error = (code, message) =>
  new Error(`${code} ${message}`);

/** Set the engine. Call once after the wasm module is loaded. */
export function setEngine(engine: Engine): void {
  current = engine;
}

/** Return the engine, or throw when none is set. */
export function engine(): Engine {
  if (current === undefined) {
    throw new Error("engine is not set: call setEngine first");
  }
  return current;
}

/** Set the factory of Excel errors (part 3 passes `CustomFunctions.Error`). */
export function setErrorFactory(factory: (code: ExcelErrorCode, message: string) => Error): void {
  makeError = factory;
}

/** Build an Excel error with the installed factory. */
export function excelError(code: ExcelErrorCode, message: string): Error {
  return makeError(code, message);
}

function isLinalgError(error: unknown): error is LinalgLike {
  return error instanceof Error && error.name === "LinalgError";
}

/** Run `fn`. Map a wrapper error to an Excel error; pass other exceptions. */
export function call<T>(fn: () => T): T {
  try {
    return fn();
  } catch (error) {
    if (isLinalgError(error)) {
      if (error.kind === "InvalidInput") {
        throw makeError("#NUM!", error.argument);
      }
      throw makeError("#VALUE!", error.message);
    }
    throw error;
  }
}
