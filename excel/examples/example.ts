import { readFileSync } from "node:fs";
import { setEngine, setErrorFactory } from "../src/engine.ts";
import type { Engine } from "../src/engine.ts";
import {
  adjugate,
  determinant,
  echelon,
  inverse,
  leastsquares,
  nullspaceint,
  polynomial,
  rank,
  solve,
  solvegeneral,
} from "../src/functions.ts";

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
  attempt("=LINALGSMALL.INVERSE({1,2;3,4}, 2)", () =>
    inverse(
      [
        [1, 2],
        [3, 4],
      ],
      2,
    ),
  ),
  attempt("=LINALGSMALL.NULLSPACEINT({1,2,3;2,4,6}, 2, 3)", () => nullspaceint(wide, 2, 3)),
  attempt("=LINALGSMALL.SOLVEGENERAL({1,2,3;2,4,6}, 2, 3, {6;12})", () =>
    solvegeneral(wide, 2, 3, [[6], [12]]),
  ),
  attempt("=LINALGSMALL.LEASTSQUARES({1,0;1,1;1,2}, 3, 2, {1;2;4})", () =>
    leastsquares(
      [
        [1, 0],
        [1, 1],
        [1, 2],
      ],
      3,
      2,
      [[1], [2], [4]],
    ),
  ),
  attempt("=LINALGSMALL.INVERSE({1,2;2,4}, 2)", () =>
    inverse(
      [
        [1, 2],
        [2, 4],
      ],
      2,
    ),
  ),
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, 3)", () => determinant(m, 3)),
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, -1)", () => determinant(m, -1)),
];
console.log(lines.join("\n"));
