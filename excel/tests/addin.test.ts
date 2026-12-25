import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { cpSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, it } from "node:test";

const REPO = join(import.meta.dirname, "../..");
const TOOL = join(REPO, "excel/tools/addin.mjs");

function run(root: string, ...args: string[]): { status: number | null; text: string } {
  const r = spawnSync("node", [TOOL, "--root", root, ...args], { encoding: "utf8" });
  return { status: r.status, text: r.stdout + r.stderr };
}

function copyExcel(): string {
  const root = mkdtempSync(join(tmpdir(), "addin-"));
  mkdirSync(join(root, "excel"), { recursive: true });
  for (const item of ["src", "generated", "package.json", "manifest.xml"]) {
    cpSync(join(REPO, "excel", item), join(root, "excel", item), { recursive: true });
  }
  return root;
}

void describe("functions.json", () => {
  void it("matches the JSDoc and holds 24 functions", () => {
    assert.equal(run(REPO, "functions-json", "--check").status, 0);
    const json = JSON.parse(readFileSync(join(REPO, "excel/generated/functions.json"), "utf8")) as {
      functions: unknown[];
    };
    assert.equal(json.functions.length, 24);
  });

  void it("fails and names the function when a @param text changes", () => {
    const root = copyExcel();
    const file = join(root, "excel/src/functions.ts");
    const text = readFileSync(file, "utf8");
    const changed = text.replace(
      "@param rows Number of rows, a whole number from 0 to 4294967295.\n * @param columns Number of columns, a whole number from 0 to 4294967295.\n * @returns Rank",
      "@param rows Count of rows.\n * @param columns Number of columns, a whole number from 0 to 4294967295.\n * @returns Rank",
    );
    assert.notEqual(changed, text);
    writeFileSync(file, changed);
    const r = run(root, "functions-json", "--check");
    assert.notEqual(r.status, 0);
    assert.match(r.text, /RANK/);
  });

  void it("fails when a @param has no text", () => {
    const root = copyExcel();
    const file = join(root, "excel/src/functions.ts");
    writeFileSync(
      file,
      readFileSync(file, "utf8").replace(
        "@param n Number of rows and columns, a whole number from 0 to 4294967295.\n * @returns Determinant",
        "@param n\n * @returns Determinant",
      ),
    );
    const r = run(root, "functions-json", "--check");
    assert.notEqual(r.status, 0);
    assert.match(r.text, /DETERMINANT/);
  });
});

void describe("manifest", () => {
  void it("passes check-manifest", () => {
    assert.equal(run(REPO, "check-manifest").status, 0);
  });

  void it("fails with a wrong namespace", () => {
    const root = copyExcel();
    const file = join(root, "excel/manifest.xml");
    writeFileSync(
      file,
      readFileSync(file, "utf8").replace(
        'DefaultValue="LINALGSMALL" />\n        </bt',
        'DefaultValue="OTHER" />\n        </bt',
      ),
    );
    const r = run(root, "check-manifest");
    assert.notEqual(r.status, 0);
    assert.match(r.text, /namespace/);
  });

  void it("fails with a resource that the build does not write", () => {
    const root = copyExcel();
    const file = join(root, "excel/manifest.xml");
    writeFileSync(
      file,
      readFileSync(file, "utf8").replace(
        "localhost:3000/functions.json",
        "localhost:3000/missing.json",
      ),
    );
    const r = run(root, "check-manifest");
    assert.notEqual(r.status, 0);
    assert.match(r.text, /missing\.json/);
  });
});

void describe("register map", () => {
  void it("holds every id of functions.json and no other", () => {
    const json = JSON.parse(readFileSync(join(REPO, "excel/generated/functions.json"), "utf8")) as {
      functions: { id: string }[];
    };
    const ids = json.functions.map((f) => f.id).sort();
    const source = readFileSync(join(REPO, "excel/src/register.ts"), "utf8");
    const body = /FUNCTION_MAP[^\n]*= \{([^}]*)\}/.exec(source)?.[1] ?? "";
    const keys = [...body.matchAll(/^\s*([A-Z_]+):/gm)].map((m) => m[1]).sort();
    assert.ok(keys.length > 0);
    assert.deepEqual(keys, ids);
  });
});
