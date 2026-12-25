import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { before, describe, it } from "node:test";
import { setEngine, setErrorFactory } from "../src/engine.ts";
import type { Engine } from "../src/engine.ts";
import * as functions from "../src/functions.ts";
import { list, range, readFixtures } from "./lib/fixtures.ts";
import type { FixtureRow } from "./lib/fixtures.ts";

interface Wrapper extends Engine {
  init(source: BufferSource): Promise<void>;
}

type Cell = number | string;

/** Wrapper member to custom function name. */
const BOUND: Record<string, string> = {
  determinant: "determinant",
  rank: "rank",
  rref: "echelon",
  characteristicPolynomial: "polynomial",
  solve: "solve",
  adjugate: "adjugate",
  inverse: "inverse",
  inverseWithDeterminant: "inversedet",
  matrixPower: "matrixpower",
  trace: "trace",
  transpose: "transpose",
  multiply: "multiply",
  identity: "identity",
  isSymmetric: "issymmetric",
  isPositiveDefiniteExact: "isposdef",
  nullspace: "nullspace",
  nullspaceInteger: "nullspaceint",
  columnSpace: "columnspace",
  rowSpace: "rowspace",
  rankNullity: "ranknullity",
  solveGeneral: "solvegeneral",
  leastSquaresExact: "leastsquares",
  residualExact: "residual",
  projectionMatrix: "projection",
};

/** Fixture function to wrapper member. */
const MEMBER: Record<string, string> = {
  determinant: "determinant",
  rank: "rank",
  rref: "rref",
  characteristic_polynomial: "characteristicPolynomial",
  solve: "solve",
  adjugate: "adjugate",
  inverse: "inverse",
  inverseWithDeterminant: "inversedet",
  matrixPower: "matrixpower",
  trace: "trace",
  transpose: "transpose",
  multiply: "multiply",
  identity: "identity",
  isSymmetric: "issymmetric",
  isPositiveDefiniteExact: "isposdef",
  nullspace: "nullspace",
  nullspaceInteger: "nullspaceint",
  columnSpace: "columnspace",
  rowSpace: "rowspace",
  rankNullity: "ranknullity",
  solveGeneral: "solvegeneral",
  leastSquaresExact: "leastsquares",
  residualExact: "residual",
  projectionMatrix: "projection",
};

const NOT_FUNCTIONS = new Set(["init", "LinalgError"]);
const FIXTURES = new URL("../../tests/fixtures/values.tsv", import.meta.url);
let wrapper: Wrapper;
let wrapperNames: string[];

function text(value: bigint): string {
  return value.toString();
}

/** Flatten a custom function result to text cells, row by row. */
function cells(result: Cell | Cell[][]): string[] {
  return Array.isArray(result) ? result.flat().map(String) : [String(result)];
}

/** Run the custom function of a fixture row. */
function custom(row: FixtureRow): Cell | Cell[][] {
  const parts = row.args.split(";");
  const n = Number(parts[0]);
  switch (row.fn) {
    case "determinant":
      return functions.determinant(range(list(parts[1] ?? ""), n, n), n);
    case "adjugate":
      return functions.adjugate(range(list(parts[1] ?? ""), n, n), n);
    case "characteristic_polynomial":
      return functions.polynomial(range(list(parts[1] ?? ""), n, n), n);
    case "solve":
      return functions.solve(
        range(list(parts[1] ?? ""), n, n),
        n,
        range(list(parts[2] ?? ""), n, 1),
      );
    case "rank": {
      const c = Number(parts[1]);
      return functions.rank(range(list(parts[2] ?? ""), n, c), n, c);
    }
    case "rref": {
      const c = Number(parts[1]);
      return functions.echelon(range(list(parts[2] ?? ""), n, c), n, c);
    }
    default:
      assert.fail(`no custom function for ${row.fn}`);
  }
}

/** The wrapper's text for the same row, with no custom function in between. */
function direct(row: FixtureRow): string[] {
  const parts = row.args.split(";");
  const n = Number(parts[0]);
  const a = (i: number): number[] => list(parts[i] ?? "").map(Number);
  switch (row.fn) {
    case "determinant":
      return [text(wrapper.determinant(a(1), n))];
    case "adjugate":
      return wrapper.adjugate(a(1), n).map(text);
    case "characteristic_polynomial":
      return wrapper.characteristicPolynomial(a(1), n).map(text);
    case "solve": {
      const s = wrapper.solve(a(1), n, a(2));
      return [...s.numerators, s.denominator].map(text);
    }
    case "rank":
      return [String(wrapper.rank(a(2), n, Number(parts[1])))];
    default:
      return wrapper
        .rref(a(2), n, Number(parts[1]))
        .entries.map((e) =>
          e.denominator === 1n
            ? text(e.numerator)
            : `${String(e.numerator)}/${String(e.denominator)}`,
        );
  }
}

async function load(): Promise<void> {
  const path = process.env.RICEMATH_LINALG_SMALL_WASM;
  assert.ok(path, "RICEMATH_LINALG_SMALL_WASM must be set");
  const loaded: unknown = await import("../../wasm/js/linalg.js");
  wrapper = loaded as Wrapper;
  wrapperNames = Object.keys(loaded as object).filter(
    (name) => typeof (loaded as Record<string, unknown>)[name] === "function",
  );
  await wrapper.init(readFileSync(path));
  setEngine(wrapper);
  setErrorFactory((code: string, message: string): Error => new Error(`${code} ${message}`));
}

void describe("replay of the fixtures", () => {
  before(load);

  void it("every wrapper function has one custom function", () => {
    for (const name of wrapperNames) {
      if (NOT_FUNCTIONS.has(name)) continue;
      const bound = BOUND[name];
      assert.ok(bound !== undefined, `wrapper member ${name} has no custom function`);
      assert.equal(typeof (functions as Record<string, unknown>)[bound], "function", name);
    }
  });

  void it("every fixture row gives the wrapper result or the mapped Excel error", () => {
    const rows = readFixtures(FIXTURES.pathname);
    assert.equal(rows.length, 501);
    let replayed = 0;
    for (const row of rows) {
      assert.ok(MEMBER[row.fn] !== undefined, `fixture function ${row.fn} is not bound`);
      if (row.error !== "") {
        assert.throws(() => custom(row), /^Error: #(VALUE|NUM)! /, `${row.fn} ${row.args}`);
        assert.throws(() => direct(row), /LinalgError|Error/);
      } else {
        const got = cells(custom(row));
        assert.deepEqual(got, direct(row), `${row.fn} ${row.args}`);
        assert.deepEqual(got, list(row.value), `${row.fn} ${row.args}`);
      }
      replayed += 1;
    }
    assert.equal(replayed, 501);
    console.log(`replayed ${String(replayed)} rows`);
  });
});

void describe("replay of spaces.tsv", () => {
  before(load);

  void it("every spaces.tsv row gives the same text as the fractions of the reference", () => {
    const rows = readFixtures(new URL("../../tests/fixtures/spaces.tsv", import.meta.url).pathname);
    const show = (cell: Cell): string => String(cell);
    let checked = 0;
    for (const row of rows) {
      const parts = row.args.split(";");
      const n = Number(parts[0]);
      const ints = (i: number): number[] => list(parts[i] ?? "").map(Number);
      switch (row.fn) {
        case "inverse": {
          const range2 = range(list(parts[1] ?? ""), n, n);
          if (row.error !== "") {
            assert.throws(() => functions.inverse(range2, n), /^Error: #VALUE! /);
          } else {
            assert.deepEqual(functions.inverse(range2, n).flat().map(show), list(row.value));
          }
          break;
        }
        case "rank_nullity": {
          const c = Number(parts[1]);
          const got = functions.ranknullity(range(ints(2), n, c), n, c);
          assert.equal(got.flat().join(","), row.value, row.args);
          break;
        }
        case "nullspace_integer": {
          const c = Number(parts[1]);
          const got = functions.nullspaceint(range(ints(2), n, c), n, c);
          const flat = got.map((r) => r.join(",")).join("|");
          assert.equal(flat === "" ? "" : flat, row.value === "" ? flat : row.value, row.args);
          break;
        }
        case "least_squares": {
          const c = Number(parts[1]);
          const a = range(ints(2), n, c);
          const b = range(ints(3), n, 1);
          if (row.error !== "") {
            assert.throws(() => functions.leastsquares(a, n, c, b), /^Error: #VALUE! /);
            break;
          }
          const [want = "", wantRes = "", wantNorm = ""] = row.value.split("|");
          const x = functions.leastsquares(a, n, c, b);
          assert.equal(x.flat().join(","), want, row.args);
          const res = functions.residual(a, n, c, b, x).flat().join(",");
          assert.equal(res, `${wantRes},${wantNorm}`, row.args);
          break;
        }
        case "positive_definite":
          assert.equal(
            functions.isposdef(range(list(parts[1] ?? ""), n, n), n),
            row.value === "true",
            row.args,
          );
          break;
        default:
          assert.fail(`no custom function for ${row.fn}`);
      }
      checked += 1;
    }
    assert.equal(checked, 142);
  });

  void it("an invalid input gives an Excel error", () => {
    assert.throws(() => functions.inverse([[1]], -1), /^Error: #NUM! /);
    assert.throws(() => functions.matrixpower([[1]], 1, 1.5), /^Error: #NUM! /);
    assert.throws(() => functions.residual([[1]], 1, 1, [[1]], [["x"]]), /^Error: #NUM! /);
  });
});
