import { createRequire } from "node:module";
import { join } from "node:path";

const tools =
  process.env.RICEMATH_JS_TOOLS ?? join(process.env.HOME ?? "", ".local/share/ricemath-js-tools");
const require = createRequire(join(tools, "package.json"));
const tseslint = require("typescript-eslint");
const ts = require("typescript");

// One program for sources and tests: the tests need the Node types from the tools prefix.
const here = import.meta.dirname;
const program = ts.createProgram(
  [
    join(here, "src/engine.ts"),
    join(here, "src/functions.ts"),
    join(here, "src/register.ts"),
    join(here, "tests/addin.test.ts"),
    join(here, "tests/dispatch.test.ts"),
    join(here, "tests/docs.test.ts"),
    join(here, "tests/replay.test.ts"),
    join(here, "tests/lib/fixtures.ts"),
  ],
  {
    strict: true,
    noEmit: true,
    skipLibCheck: true,
    allowImportingTsExtensions: true,
    noUncheckedIndexedAccess: true,
    verbatimModuleSyntax: true,
    target: ts.ScriptTarget.ES2022,
    module: ts.ModuleKind.NodeNext,
    moduleResolution: ts.ModuleResolutionKind.NodeNext,
    types: ["node"],
    typeRoots: [join(tools, "node_modules/@types")],
  },
);

export default tseslint.config(
  ...tseslint.configs.strictTypeChecked,
  ...tseslint.configs.stylisticTypeChecked,
  {
    files: ["**/src/**/*.ts", "**/tests/**/*.ts"],
    languageOptions: {
      parserOptions: { programs: [program] },
    },
    rules: {
      "no-warning-comments": "error",
      "@typescript-eslint/explicit-function-return-type": "error",
      "max-lines-per-function": ["error", 80],
      complexity: ["error", 20],
    },
  },
);
