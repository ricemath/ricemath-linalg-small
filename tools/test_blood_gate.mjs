// Given a PATH without Blood, the gate must stop before a build or replay.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";

const step = readFileSync("tools/gate.d/66-blood.sh", "utf8");
for (const have of [
  'have() { command -v "$1" >/dev/null 2>&1; }',
  'have() { command -v "$1" >/dev/null 2>&1 || { echo "MISSING TOOL: $1"; exit 1; }; }',
]) {
  const run = spawnSync("/bin/bash", ["-c", `${have}\nstep() { :; }\n${step}`], {
    env: { PATH: "/nonexistent" },
    encoding: "utf8",
    timeout: 1000,
  });
  assert.equal(run.status, 1);
  assert.match(run.stdout + run.stderr, /MISSING TOOL: blood/);
  assert.doesNotMatch(run.stdout + run.stderr, /skip|pass/i);
}
console.log("Blood missing compiler tests: ok");
