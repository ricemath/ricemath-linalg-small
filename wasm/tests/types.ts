import * as implementation from '../js/linalg.js';
import * as declared from '../js/index.js';

// Check that the implementation satisfies every public declaration.
const api: typeof declared = implementation;
const exact: bigint = api.determinant([1n], 1);
const typed: number = api.rank(new Int32Array([1]), 1, 1);
const solution: { numerators: bigint[]; denominator: bigint } = api.solve([2], 1, [1]);
const adjugate: bigint[] = api.adjugate(new BigInt64Array([1n]), 1);
const polynomial: bigint[] = api.characteristicPolynomial([1], 1);
const echelon: { rank: number; entries: declared.Ratio[] } = api.rref([1], 1, 1);
void [exact, typed, solution, adjugate, polynomial, echelon];
