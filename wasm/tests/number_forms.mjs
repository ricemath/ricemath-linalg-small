// Given a form in docs/number-forms.tsv, when the coverage test runs, then this language has it or its page says why not.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import * as api from '../js/linalg.js';

const list = await readFile(new URL('../../docs/number-forms.tsv', import.meta.url), 'utf8');
const page = await readFile(new URL('../js/README.md', import.meta.url), 'utf8');
await api.init(await readFile(new URL('../js/linalg_small.wasm', import.meta.url)));

const camel = (/** @type {string} */ s) => s.replace(/_(\w)/g, (_, c) => c.toUpperCase());
const [head, ...rows] = list.trim().split('\n').map((l) => l.split('\t'));
const col = (/** @type {string} */ n) => head.indexOf(n);
/** @type {Record<string, any>} */
const exports = api;

test('each form of the list exists, or the page says why not', () => {
  assert.ok(rows.length > 0);
  const missing = [];
  for (const row of rows) {
    const name = camel(row[col('function')]);
    for (const [form, suffix] of [['f32', 'F32'], ['ratio', 'Ratio']]) {
      if (row[col(form)] === '-') continue;
      if (typeof exports[name + suffix] !== 'function') missing.push(name + suffix);
    }
  }
  assert.deepEqual(missing, []);
  assert.match(page, /## Number types/);
});

test('a function with no form has no exported form name and the page names the reason', () => {
  for (const row of rows) {
    const name = camel(row[col('function')]);
    if (row[col('f32')] === '-') assert.equal(exports[name + 'F32'], undefined);
    if (row[col('ratio')] === '-') assert.equal(exports[name + 'Ratio'], undefined);
  }
  assert.match(page, /no floating-point parameter/);
});

test('plain results are unchanged', () => {
  assert.equal(api.determinant([3, 8, 4, 6], 2), -14n);
  assert.throws(() => api.determinant([2n ** 63n, 0, 0, 1], 2));
});
