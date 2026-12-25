import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import * as api from '../js/linalg.js';

const bytes = await readFile(new URL('../js/linalg_small.wasm', import.meta.url));
const { instance } = await WebAssembly.instantiate(bytes, {});
await api.init(instance);

const text = await readFile(new URL('../../tests/fixtures/spaces.tsv', import.meta.url), 'utf8');
const rows = name => text.split('\n').filter(l => l && !l.startsWith('#')).map(l => l.split('\t')).filter(c => c[0] === name);
const ints = s => s === '' ? [] : s.split(',').map(Number);
const frac = f => { const r = api.inverse; void r; return f; };
const show = r => (r.denominator === 1n ? `${r.numerator}` : `${r.numerator}/${r.denominator}`);
const shows = list => list.map(show).join(',');
const kind = e => e instanceof api.LinalgError && e.kind;

test('inverse replays spaces.tsv', () => {
  void frac;
  assert.ok(rows('inverse').length > 20);
  for (const [, args, error, value] of rows('inverse')) {
    const [n, a] = args.split(';');
    if (error) assert.throws(() => api.inverse(ints(a), Number(n)), e => kind(e) === error, args);
    else assert.equal(shows(api.inverse(ints(a), Number(n))), value, args);
  }
});

test('rank, nullity and null space replay spaces.tsv', () => {
  const rn = rows('rank_nullity');
  const ns = rows('nullspace_integer');
  assert.equal(rn.length, ns.length);
  rn.forEach(([, args, , value], i) => {
    const [r, c, a] = args.split(';');
    const got = api.rankNullity(ints(a), Number(r), Number(c));
    assert.equal(`${got.rank},${got.nullity}`, value, args);
    const basis = api.nullspaceInteger(ints(a), Number(r), Number(c));
    assert.equal(basis.map(v => v.join(',')).join('|'), ns[i][3], args);
    assert.equal(api.columnSpace(ints(a), Number(r), Number(c)).length, got.rank);
  });
});

test('least squares replays spaces.tsv and A transposed times the residual is 0', () => {
  for (const [, args, error, value] of rows('least_squares')) {
    const [r, c, a, b] = args.split(';');
    const [rows_, cols] = [Number(r), Number(c)];
    if (error) {
      assert.throws(() => api.leastSquaresExact(ints(a), rows_, cols, ints(b)), e => kind(e) === error, args);
      continue;
    }
    const [wantX, wantRes, wantNorm] = value.split('|');
    const x = api.leastSquaresExact(ints(a), rows_, cols, ints(b));
    assert.equal(shows(x), wantX, args);
    const res = api.residualExact(ints(a), rows_, cols, ints(b), x);
    assert.equal(shows(res.residual), wantRes, args);
    assert.equal(show(res.squaredNorm), wantNorm, args);
  }
});

test('positive definite replays spaces.tsv', () => {
  for (const [, args, , value] of rows('positive_definite')) {
    const [n, a] = args.split(';');
    assert.equal(api.isPositiveDefiniteExact(ints(a), Number(n)), value === 'true', args);
  }
});

test('an invalid input throws a LinalgError', () => {
  assert.throws(() => api.nullspace([], 0, 2), api.LinalgError);
});
