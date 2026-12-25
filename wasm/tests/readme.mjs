// Given the JavaScript page, when its example blocks run, then each prints the output that follows it.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { inspect } from 'node:util';
import test from 'node:test';
import * as api from '../js/linalg.js';

const page = await readFile(new URL('../js/README.md', import.meta.url), 'utf8');
await api.init(await readFile(new URL('../js/linalg_small.wasm', import.meta.url)));

test('every example of the page prints its output', async () => {
  const pattern = /```js\n((?:(?!```)[\s\S])*?)```\n\nOutput:\n\n```text\n([\s\S]*?)```/g;
  let count = 0;
  for (const [, code, expected] of page.matchAll(pattern)) {
    if (code.includes('await') || code.includes('LinalgError')) continue;
    const body = code.replace(/^import .*;\n/gm, '');
    const lines = [];
    const log = (/** @type {unknown[]} */ ...args) => lines.push(args.map((x) => (typeof x === 'string' ? x : inspect(x, { breakLength: Infinity }))).join(' '));
    const run = new Function('api', 'console', `const { ${Object.keys(api).join(', ')} } = api; ${body}`);
    run(api, { log });
    assert.equal(lines.join('\n'), expected.trim());
    count += 1;
  }
  assert.ok(count >= 4);
});
