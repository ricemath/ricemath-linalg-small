// Given public computations, each must have one fixed-input benchmark with live output.
import assert from "node:assert/strict";
import { readFileSync, readdirSync, existsSync } from "node:fs";

const source = readFileSync("blood/bench/bench.blood", "utf8");
const names = readdirSync("blood/linalg_small")
  .filter((name) => name.endsWith(".blood"))
  .flatMap((name) => [...readFileSync(`blood/linalg_small/${name}`, "utf8")
    .matchAll(/^pub fn (\w+)\(/gm)].map((match) => match[1]));
const benches = [...source.matchAll(/^pub fn bench_(\w+)\(mut b: std.perf.Bencher\) -> u64 \{/gm)]
  .map((match) => match[1]);
assert.deepEqual(benches.toSorted(), names.toSorted());
assert.ok(benches.length <= 40);
assert.equal(new Set(benches).size, benches.length);
assert.equal((source.match(/while b.step\(\)/g) ?? []).length, benches.length);
assert.equal((source.match(/checksum = checksum.wrapping_add/g) ?? []).length, benches.length);
const cases = readFileSync("examples/blood_table/cases.rs", "utf8");
for (const row of source.matchAll(/^\/\/ Input: (.*)$/gm)) {
  assert.ok(cases.includes(`"${row[1]}",`), row[1]);
}
const manifest = readFileSync("blood/bench/package.blood", "utf8").replace(/\s/g, "");
assert.equal(manifest, 'Package{name:"bench"deps:[Dep{name:"ricemath_linalg_small"}]caps:[]}');
assert.ok(readFileSync("blood/workspace.blood", "utf8").includes('"bench"'));
const gate = readFileSync("tools/gate.d/66-blood.sh", "utf8");
assert.match(gate, /nice -n 10 blood check bench/);
assert.doesNotMatch(gate, /blood (bench|profile)|--compare|--save/);
assert.ok(existsSync("blood/PERFORMANCE.md"));
assert.ok(!readFileSync("blood/PERFORMANCE.md", "utf8").includes("<!-- user-page -->"));
console.log(`Blood benchmark coverage: ${benches.length} public computations, fixed inputs and live results; gate has no timing`);
