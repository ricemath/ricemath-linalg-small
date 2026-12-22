import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import { test } from 'node:test';
import * as api from '../js/linalg.js';

const bytes = await readFile(new URL('../js/linalg_small.wasm', import.meta.url));
const { instance } = await WebAssembly.instantiate(bytes, {});
await api.init(instance);
const retained = () => instance.exports.raw_retained();
const camel = name => name.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
const list = value => value === '' ? [] : value.split(',').map(BigInt);

test('every public Rust function has a JavaScript function and a type', async () => {
  const types = await readFile(new URL('../js/index.d.ts', import.meta.url), 'utf8');
  for (const file of (await readdir(new URL('../../src/', import.meta.url))).filter(name => name.endsWith('.rs'))) {
    const source = await readFile(new URL(`../../src/${file}`, import.meta.url), 'utf8');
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
    assert.equal(retained(), 0, `buffers after ${fn}`);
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
    assert.equal(retained(), 0);
  }
  assert.equal(api.determinant(new BigInt64Array([9223372036854775807n]), 1), 9223372036854775807n);
  assert.equal(api.rank(new Int32Array([1, 2]), 1, 2), 1);
  assert.throws(() => api.determinant([Number.MAX_SAFE_INTEGER + 1], 1), api.LinalgError);
  assert.throws(() => api.determinant([1n << 63n], 1), api.LinalgError);
  assert.throws(() => api.determinant([], -1), api.LinalgError);
});


test('all documented function examples and empty shapes', () => {
  assert.deepEqual(api.solve([2], 1, [1]), { numerators: [1n], denominator: 2n });
  assert.deepEqual(api.adjugate([3,8,4,6], 2), [6n,-8n,-4n,3n]);
  assert.deepEqual(api.characteristicPolynomial([3,8,4,6], 2), [1n,-9n,-14n]);
  assert.equal(api.rank([0,2,4,0,3,6], 2, 3), 1);
  assert.deepEqual(api.rref([2], 1, 1), { rank: 1, entries: [{ numerator: 1n, denominator: 1n }] });
  assert.equal(api.determinant([], 0), 1n);
  assert.deepEqual(api.solve([], 0, []), { numerators: [], denominator: 1n });
  assert.deepEqual(api.adjugate([], 0), []);
  assert.deepEqual(api.characteristicPolynomial([], 0), [1n]);
  for (const [rows, columns] of [[0, 0], [0, 3], [3, 0]]) {
    assert.equal(api.rank([], rows, columns), 0);
    assert.deepEqual(api.rref([], rows, columns), { rank: 0, entries: [] });
  }
});

test('full width integers, overflow and rejected arguments release memory', () => {
  const minimum = -(1n << 63n);
  assert.equal(api.determinant([minimum, 0n, 0n, minimum], 2), minimum * minimum);
  assert.equal(api.determinant([0n, minimum, minimum, 0n], 2), -minimum * minimum);
  const overflow = [minimum, 0n, 0n, 0n, minimum, 0n, 0n, 0n, minimum];
  const rejected = [
    [() => api.determinant(overflow, 3), 'Overflow', 'a'],
    [() => api.solve([1], 1, []), 'Length', 'b'],
    [() => api.adjugate([], 1), 'Length', 'a'],
    [() => api.characteristicPolynomial([], 1), 'Length', 'a'],
    [() => api.rank([], 1, 2), 'Length', 'a'],
    [() => api.rref([], 1, 2), 'Length', 'a'],
    [() => api.determinant([1, NaN], 1), 'InvalidInput', 'a'],
    [() => api.determinant([1, 0.5], 1), 'InvalidInput', 'a'],
    [() => api.determinant([1, Infinity], 1), 'InvalidInput', 'a'],
    [() => api.determinant([1, '2'], 1), 'InvalidInput', 'a'],
    [() => api.determinant(new DataView(new ArrayBuffer(8)), 1), 'InvalidInput', 'a'],
    [() => api.determinant(null, 1), 'InvalidInput', 'a'],
    [() => api.rank([], 1, 1.5), 'InvalidInput', 'columns'],
    [() => api.rank([], 2 ** 32, 0), 'InvalidInput', 'rows'],
  ];
  for (const [call, kind, argument] of rejected) {
    assert.throws(call, error => error instanceof api.LinalgError
      && error.kind === kind && error.argument === argument && error.reason.length > 0);
    assert.equal(retained(), 0);
  }
});

test('package version, files and licence texts match the repository', async () => {
  const manifest = JSON.parse(await readFile(new URL('../js/package.json', import.meta.url), 'utf8'));
  const cargo = await readFile(new URL('../../Cargo.toml', import.meta.url), 'utf8');
  assert.equal(manifest.version, cargo.match(/^version = "([^"]+)"/m)[1]);
  assert.equal(manifest.name, '@ricemath/linalg-small');
  assert.equal(manifest.license, 'MIT OR Apache-2.0');
  assert.equal(manifest.private, true);
  for (const file of manifest.files) await readFile(new URL(`../js/${file}`, import.meta.url));
  for (const license of ['LICENSE-MIT', 'LICENSE-APACHE']) {
    assert.deepEqual(await readFile(new URL(`../js/${license}`, import.meta.url)),
      await readFile(new URL(`../../${license}`, import.meta.url)));
  }
});

test('initialization accepts bytes and compiled modules', async () => {
  await api.init(bytes);
  assert.equal(api.determinant([2], 1), 2n);
  await api.init(await WebAssembly.compile(bytes));
  assert.equal(api.determinant([2], 1), 2n);
  await api.init(instance);
});
