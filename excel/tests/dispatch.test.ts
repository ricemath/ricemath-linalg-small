import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { before, describe, it } from "node:test";
import { engine, setEngine, setErrorFactory } from "../src/engine.ts";
import type { Engine } from "../src/engine.ts";
import { determinant, rank } from "../src/functions.ts";

interface Wrapper extends Engine {
  init(source: BufferSource): Promise<void>;
}

const A = [
  [2, 1],
  [7, 5],
];
const FLAT = [2, 1, 7, 5];
let wrapper: Wrapper;

void describe("no engine", () => {
  void it("engine() throws before setEngine", () => {
    assert.throws(() => engine(), /setEngine/);
  });
});

void describe("dispatch", () => {
  before(async (): Promise<void> => {
    const path = process.env.RICEMATH_LINALG_SMALL_WASM;
    assert.ok(path, "RICEMATH_LINALG_SMALL_WASM must be set");
    const loaded: unknown = await import("../../wasm/js/linalg.js");
    wrapper = loaded as Wrapper;
    await wrapper.init(readFileSync(path));
    setEngine(wrapper);
    setErrorFactory((code: string, message: string): Error => new Error(`${code} ${message}`));
  });

  void it("determinant equals the wrapper", () => {
    assert.equal(determinant(A, 2), Number(wrapper.determinant(FLAT, 2)));
    assert.equal(determinant(A, 2), 3);
  });

  void it("rank equals the wrapper", () => {
    const singular = [
      [1, 2],
      [2, 4],
    ];
    assert.equal(rank(A, 2, 2), wrapper.rank(FLAT, 2, 2));
    assert.equal(rank(singular, 2, 2), 1);
  });

  void it("an invalid input throws #NUM! naming the input", () => {
    assert.throws(() => determinant([[1e20]], 1), /#NUM! a/);
    assert.throws(() => determinant(A, 3), /#VALUE! a/);
    assert.throws(() => determinant(A, 1.5), /#NUM! n/);
    assert.throws(() => rank([[Number.NaN]], 1, 1), /#NUM! a/);
  });

  void it("a result above 2^53 is digit text", () => {
    const big = 2 ** 52;
    const m = [
      [big, 0],
      [0, big],
    ];
    assert.equal(typeof determinant(m, 2), "string");
  });
});
