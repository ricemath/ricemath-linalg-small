// Add-in tool: functions-json [--check], check-manifest, build <out>. Node standard library only.
// Option `--root <dir>` sets the repository root (the folder that holds `excel/`); tests use it.
import { spawnSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";

const WASM_NAME = "ricemath_linalg_small_wasm.wasm";
const WASM_BUILT = "target/wasm32-unknown-unknown/release/" + WASM_NAME;
// Files below the output folder that the build writes. Manifest URLs must name one of them.
const BUILD_URL_FILES = ["functions.html", "functions.json", WASM_NAME, "excel/src/register.js"];
const GUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function fail(message) {
  process.stderr.write(`addin: ${message}\n`);
  process.exit(1);
}

function splitParams(text) {
  return text
    .split(",")
    .map((p) => p.trim())
    .filter((p) => p !== "")
    .map((p) => {
      const at = p.indexOf(":");
      return { name: p.slice(0, at).trim(), type: p.slice(at + 1).trim() };
    });
}

function metaType(tsType) {
  const parts = tsType
    .replace(/[()[\]]/g, " ")
    .split(/[|\s]+/)
    .filter((p) => p !== "");
  const unique = [...new Set(parts)];
  return unique.length === 1 && (unique[0] === "number" || unique[0] === "string")
    ? unique[0]
    : "any";
}

function dimensionality(tsType) {
  return tsType.includes("[][]") ? "matrix" : "scalar";
}

function parseBlock(comment, name, signature, returnType) {
  const lines = comment.split("\n").map((l) => l.replace(/^\s*\* ?/, "").trimEnd());
  const start = lines.findIndex((l) => l.startsWith("@customfunction"));
  if (start < 0) return undefined;
  const id = lines[start].slice("@customfunction".length).trim();
  if (id === "") fail(`function ${name}: @customfunction has no id`);
  const description = [];
  const params = new Map();
  let current;
  for (const line of lines.slice(start + 1)) {
    if (line.startsWith("@param ")) {
      const rest = line.slice(7).trim();
      const space = rest.indexOf(" ");
      const pname = space < 0 ? rest : rest.slice(0, space);
      current = { name: pname, text: space < 0 ? "" : rest.slice(space + 1).trim() };
      params.set(pname, current);
    } else if (line.startsWith("@")) {
      current = undefined;
    } else if (line.trim() !== "") {
      if (current) current.text += ` ${line.trim()}`;
      else description.push(line.trim());
    }
  }
  if (description.length === 0) fail(`function ${id}: description is missing`);
  const parameters = splitParams(signature).map((p) => {
    const found = params.get(p.name);
    if (found === undefined || found.text === "") {
      fail(`function ${id}: @param ${p.name} has no text`);
    }
    return {
      name: p.name,
      description: found.text,
      type: metaType(p.type),
      dimensionality: dimensionality(p.type),
    };
  });
  return {
    id,
    name: id,
    description: description.join(" "),
    parameters,
    result: { type: metaType(returnType), dimensionality: dimensionality(returnType) },
  };
}

export function buildFunctionsJson(root) {
  const dir = join(root, "excel/src");
  const functions = [];
  for (const file of readdirSync(dir)
    .filter((f) => f.endsWith(".ts"))
    .sort()) {
    const text = readFileSync(join(dir, file), "utf8");
    const re = /\/\*\*([\s\S]*?)\*\/\s*export function (\w+)\(([^)]*)\)\s*:\s*([^{]+?)\s*\{/g;
    for (const m of text.matchAll(re)) {
      const entry = parseBlock(m[1], m[2], m[3], m[4]);
      if (entry) functions.push(entry);
    }
  }
  return `${JSON.stringify({ functions }, null, 2)}\n`;
}

function functionsJson(root, check) {
  const expected = buildFunctionsJson(root);
  const target = join(root, "excel/generated/functions.json");
  if (!check) {
    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, expected);
    return;
  }
  const actual = existsSync(target) ? readFileSync(target, "utf8") : "";
  if (actual === expected) return;
  const a = expected.split("\n");
  const b = actual.split("\n");
  let i = 0;
  while (i < a.length && a[i] === b[i]) i++;
  let fn = "(none)";
  for (let j = Math.min(i, a.length - 1); j >= 0; j--) {
    const m = /^\s*"id": "([^"]+)"/.exec(a[j]);
    if (m) {
      fn = m[1];
      break;
    }
  }
  fail(
    `functions.json is stale at line ${i + 1}, function ${fn}: expected ${JSON.stringify(a[i])}, found ${JSON.stringify(b[i])}`,
  );
}

function checkBalanced(xml) {
  const stack = [];
  const re = /<(\/?)([A-Za-z][\w:.-]*)[^>]*?(\/?)>/g;
  const stripped = xml.replace(/<!--[\s\S]*?-->/g, "").replace(/<\?[\s\S]*?\?>/g, "");
  for (const m of stripped.matchAll(re)) {
    if (m[3] === "/") continue;
    if (m[1] === "") stack.push(m[2]);
    else if (stack.pop() !== m[2]) fail(`manifest is not well formed near </${m[2]}>`);
  }
  if (stack.length > 0) fail(`manifest is not well formed: <${stack.pop()}> is not closed`);
}

function checkManifest(root) {
  const path = join(root, "excel/manifest.xml");
  if (!existsSync(path)) fail("excel/manifest.xml is missing");
  const xml = readFileSync(path, "utf8");
  checkBalanced(xml);
  const id = /<Id>([^<]*)<\/Id>/.exec(xml);
  if (!id || !GUID.test(id[1].trim())) fail("manifest Id is not a GUID");
  if (!/<bt:String id="Functions\.Namespace" DefaultValue="LINALGSMALL"\s*\/>/.test(xml)) {
    fail("manifest namespace is not LINALGSMALL");
  }
  const pkg = JSON.parse(readFileSync(join(root, "excel/package.json"), "utf8"));
  const version = /<Version>([^<]*)<\/Version>/.exec(xml);
  if (!version || version[1].trim() !== `${pkg.version}.0`) {
    fail(`manifest Version must be ${pkg.version}.0`);
  }
  const urls = [...xml.matchAll(/(?:DefaultValue|SourceLocation)="(https:\/\/[^"]+)"/g)].map(
    (m) => m[1],
  );
  for (const url of urls) {
    const file = url.replace(/^https:\/\/localhost:3000\//, "");
    if (file === url || !BUILD_URL_FILES.includes(file)) {
      fail(`manifest resource ${url} is not a file that the build writes`);
    }
  }
}

function run(command, args) {
  const r = spawnSync(command, args, { stdio: "inherit" });
  if (r.status !== 0) fail(`${command} failed`);
}

function build(root, out) {
  const dist = resolve(out);
  const tsc = ["-p", join(root, "excel/tsconfig.json"), "--noEmit", "false"];
  run("tsc", [...tsc, "--rootDir", join(root, "excel/src"), "--outDir", join(dist, "excel/src")]);
  mkdirSync(join(dist, "wasm/js"), { recursive: true });
  cpSync(join(root, "wasm/js/linalg.js"), join(dist, "wasm/js/linalg.js"));
  const wasm = join(root, WASM_BUILT);
  if (existsSync(wasm)) cpSync(wasm, join(dist, WASM_NAME));
  else process.stdout.write(`SKIPPED: ${WASM_NAME} is not built; it is not copied\n`);
  cpSync(join(root, "excel/src/functions.html"), join(dist, "functions.html"));
  cpSync(join(root, "excel/generated/functions.json"), join(dist, "functions.json"));
  cpSync(join(root, "excel/manifest.xml"), join(dist, "manifest.xml"));
  const needed = ["functions.html", "functions.json", "manifest.xml", "excel/src/register.js"];
  if (existsSync(wasm)) needed.push(WASM_NAME);
  for (const file of needed) {
    if (!existsSync(join(dist, file))) fail(`build did not write ${file}`);
  }
}

function main(argv) {
  const args = [...argv];
  let root = resolve(import.meta.dirname, "../..");
  const at = args.indexOf("--root");
  if (at >= 0) {
    root = resolve(args[at + 1] ?? ".");
    args.splice(at, 2);
  }
  const [command, ...rest] = args;
  if (command === "functions-json") functionsJson(root, rest.includes("--check"));
  else if (command === "check-manifest") checkManifest(root);
  else if (command === "build" && rest[0]) build(root, rest[0]);
  else fail("usage: addin.mjs functions-json [--check] | check-manifest | build <out>");
}

main(process.argv.slice(2));
