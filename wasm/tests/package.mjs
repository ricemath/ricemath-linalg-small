import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import * as api from '../js/linalg.js';

const bytes = await readFile(new URL('../js/linalg_small.wasm', import.meta.url));
await api.init(bytes);
const camel = name => name.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
const list = value => value === '' ? [] : value.split(',').map(BigInt);

test('every public Rust function has a JavaScript function and a type', async () => {
  const types = await readFile(new URL('../js/index.d.ts', import.meta.url), 'utf8');
  for (const module of ['determinant', 'solve', 'echelon', 'polynomial']) {
    const source = await readFile(new URL(`../../src/${module}.rs`, import.meta.url), 'utf8');
    for (const match of source.matchAll(/^pub fn (\w+)\(/gm)) {
      const name = camel(match[1]);
      assert.equal(typeof api[name], 'function', name);
      assert.ok(types.includes(`function ${name}(`), name);
    }
  }
});

test('Node replays all generated fixtures', async () => {
  const fixtures = await readFile(new URL('../../tests/fixtures/values.tsv', import.meta.url), 'utf8');
  let count = 0;
  for (const line of fixtures.split('\n')) {
    if (!line || line.startsWith('#') || line.startsWith('function\t')) continue;
    const [fn, args, error, value] = line.split('\t');
    const parts = args.split(';');
    const rectangular = fn === 'rank' || fn === 'rref';
    const rows = Number(parts[0]);
    const columns = rectangular ? Number(parts[1]) : rows;
    const a = list(parts[rectangular ? 2 : 1]);
    const call = () => fn === 'solve' ? api.solve(a, rows, list(parts[2]))
      : rectangular ? api[fn](a, rows, columns) : api[camel(fn)](a, rows);
    if (error) {
      assert.throws(call, e => e instanceof api.LinalgError && e.kind.toLowerCase() === error, line);
    } else {
      const result = call();
      if (fn === 'determinant') assert.equal(result, BigInt(value), line);
      else if (fn === 'rank') assert.equal(result, Number(value), line);
      else if (fn === 'solve') {
        const expected = list(value);
        const denominator = expected.pop();
        assert.deepEqual(result, { numerators: expected, denominator }, line);
      }
      else if (fn === 'rref') {
        const entries = value === '' ? [] : value.split(',').map(x => {
          const [numerator, denominator = '1'] = x.split('/');
          return { numerator: BigInt(numerator), denominator: BigInt(denominator) };
        });
        assert.deepEqual(result, { rank: api.rank(a, rows, columns), entries }, line);
      } else assert.deepEqual(result, list(value), line);
    }
    count++;
  }
  assert.ok(count > 0);
  console.log(`Replayed ${count} fixtures`);
});

test('errors name their argument and reason; buffers are released', () => {
  for (let i = 0; i < 100; i++) {
    assert.throws(() => api.determinant([], 1), e => e instanceof api.LinalgError
      && e.kind === 'Length' && e.argument === 'a' && e.reason.includes('expected 1'));
    assert.throws(() => api.solve([0], 1, [1]), e => e instanceof api.LinalgError
      && e.kind === 'Singular' && e.argument === 'a' && e.reason.includes('singular'));
    assert.equal(api.determinant([3, 8, 4, 6], 2), -14n);
  }
  assert.equal(api.determinant(new BigInt64Array([9223372036854775807n]), 1), 9223372036854775807n);
  assert.equal(api.rank(new Int32Array([1, 2]), 1, 2), 1);
  assert.throws(() => api.determinant([Number.MAX_SAFE_INTEGER + 1], 1), api.LinalgError);
  assert.throws(() => api.determinant([1n << 63n], 1), api.LinalgError);
  assert.throws(() => api.determinant([], -1), api.LinalgError);
});
