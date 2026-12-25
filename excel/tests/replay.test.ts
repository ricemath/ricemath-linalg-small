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
};

/** Fixture function to wrapper member. */
const MEMBER: Record<string, string> = {
  determinant: "determinant",
  rank: "rank",
  rref: "rref",
  characteristic_polynomial: "characteristicPolynomial",
  solve: "solve",
  adjugate: "adjugate",
};

// The wrapper functions from "inverse" to "projectionMatrix" are new; a later Excel task binds them.
const NOT_FUNCTIONS = new Set([
  "init",
  "LinalgError",
  "inverse",
  "inverseWithDeterminant",
  "matrixPower",
  "trace",
  "transpose",
  "multiply",
  "identity",
  "isSymmetric",
  "isPositiveDefiniteExact",
  "nullspace",
  "nullspaceInteger",
  "columnSpace",
  "rowSpace",
  "rankNullity",
  "solveGeneral",
  "leastSquaresExact",
  "residualExact",
  "projectionMatrix",
]);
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

void describe("replay of the fixtures", () => {
  before(async (): Promise<void> => {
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
  });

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
