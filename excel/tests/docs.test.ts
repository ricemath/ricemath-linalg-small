import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { describe, it } from "node:test";

const REPO = new URL("../../", import.meta.url).pathname;
const DOC = readFileSync(`${REPO}docs/excel.md`, "utf8");
const MARKER = "<!-- expected output of excel/examples/example.ts -->";

/** The body of the first fenced block with this language after `from`. */
function block(language: string, from: number): string {
  const open = DOC.indexOf("```" + language + "\n", from);
  assert.ok(open >= 0, `no ${language} block`);
  const start = open + language.length + 4;
  const end = DOC.indexOf("\n```", start);
  assert.ok(end >= 0, `${language} block is not closed`);
  return DOC.slice(start, end);
}

void describe("docs/excel.md", () => {
  void it("keeps the example output equal to the text block", () => {
    const path = process.env.RICEMATH_LINALG_SMALL_WASM;
    assert.ok(path, "RICEMATH_LINALG_SMALL_WASM must be set");
    const run = spawnSync(
      process.execPath,
      ["--experimental-strip-types", `${REPO}excel/examples/example.ts`, path],
      { encoding: "utf8" },
    );
    assert.equal(run.status, 0, run.stderr);
    const marker = DOC.indexOf(MARKER);
    assert.ok(marker >= 0, "the marker line is missing");
    const expected = block("text", marker).split("\n");
    const actual = run.stdout.replace(/\n$/, "").split("\n");
    assert.equal(actual.length, expected.length, "number of output lines");
    for (const [i, line] of actual.entries()) {
      assert.equal(expected[i], line, `output line ${String(i + 1)}`);
    }
  });

  void it("keeps the ts block equal to the source", () => {
    const source = readFileSync(`${REPO}excel/examples/example.ts`, "utf8").replace(/\n$/, "");
    assert.equal(block("ts", DOC.indexOf(MARKER)), source);
  });

  void it("names every id of functions.json", () => {
    const json = JSON.parse(readFileSync(`${REPO}excel/generated/functions.json`, "utf8")) as {
      functions: { id: string }[];
    };
    assert.ok(json.functions.length > 0);
    for (const { id } of json.functions) {
      assert.ok(DOC.includes(`LINALGSMALL.${id}`), id);
      assert.ok(DOC.includes(`### \`${id}\``), `section of ${id}`);
    }
  });

  void it("has its sections, marks the steps to do by hand and has no TODO", () => {
    const headings = ["Functions", "Errors", "Build and sideload", "Lint and tests", "Example"];
    for (const heading of headings) {
      assert.match(DOC, new RegExp(`^#+ ${heading}`, "mu"), heading);
    }
    assert.match(DOC, /Do these steps by hand/u);
    assert.ok(!DOC.includes("TODO"));
  });
});
