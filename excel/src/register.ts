import { setEngine, setErrorFactory, type Engine, type ExcelErrorCode } from "./engine.ts";
import {
  adjugate,
  columnspace,
  determinant,
  echelon,
  identity,
  inverse,
  inversedet,
  isposdef,
  issymmetric,
  leastsquares,
  matrixpower,
  multiply,
  nullspace,
  nullspaceint,
  polynomial,
  projection,
  rank,
  ranknullity,
  residual,
  rowspace,
  solve,
  solvegeneral,
  trace,
  transpose,
} from "./functions.ts";

// Ambient declarations for the parts of Office.js that this page uses.
declare const Office: { onReady(callback: () => void): Promise<unknown> };
declare const CustomFunctions: {
  associate(id: string, fn: (...args: never[]) => unknown): void;
  Error: new (code: string, message?: string) => Error;
  ErrorCode: { invalidNumber: string; notAvailable: string; invalidValue: string };
};

/** The one map of custom function ids. Each id is in `functions.json`. */
export const FUNCTION_MAP: Record<string, (...args: never[]) => unknown> = {
  ADJUGATE: adjugate,
  DETERMINANT: determinant,
  ECHELON: echelon,
  POLYNOMIAL: polynomial,
  RANK: rank,
  SOLVE: solve,
  INVERSE: inverse,
  INVERSEDET: inversedet,
  MATRIXPOWER: matrixpower,
  TRACE: trace,
  TRANSPOSE: transpose,
  MULTIPLY: multiply,
  IDENTITY: identity,
  ISSYMMETRIC: issymmetric,
  ISPOSDEF: isposdef,
  NULLSPACE: nullspace,
  NULLSPACEINT: nullspaceint,
  COLUMNSPACE: columnspace,
  ROWSPACE: rowspace,
  RANKNULLITY: ranknullity,
  SOLVEGENERAL: solvegeneral,
  LEASTSQUARES: leastsquares,
  RESIDUAL: residual,
  PROJECTION: projection,
};

// The module sits next to the page (the build writes it there).
const WASM_URL = "../../ricemath_linalg_small_wasm.wasm";
const WRAPPER_URL = "../../wasm/js/linalg.js";

interface Wrapper extends Engine {
  init(source: ArrayBuffer): Promise<unknown>;
}

async function load(): Promise<void> {
  const response = await fetch(new URL(WASM_URL, import.meta.url));
  const bytes = await response.arrayBuffer();
  const loaded: unknown = await import(WRAPPER_URL);
  const wrapper = loaded as Wrapper;
  await wrapper.init(bytes);
  setEngine(wrapper);
  const codes: Record<ExcelErrorCode, string> = {
    "#NUM!": CustomFunctions.ErrorCode.invalidNumber,
    "#N/A": CustomFunctions.ErrorCode.notAvailable,
    "#VALUE!": CustomFunctions.ErrorCode.invalidValue,
  };
  setErrorFactory((code, message) => new CustomFunctions.Error(codes[code], message));
}

void Office.onReady(() => {
  void load().then(() => {
    for (const [id, fn] of Object.entries(FUNCTION_MAP)) {
      CustomFunctions.associate(id, fn);
    }
  });
});
