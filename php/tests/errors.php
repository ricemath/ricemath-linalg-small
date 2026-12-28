<?php

declare(strict_types=1);

// Errors keep the fields of the C error detail; edge cases; the process continues after an error.
require __DIR__ . '/bootstrap.php';

use RiceMath\LinalgSmall\ErrorKind;
use RiceMath\LinalgSmall\LinalgException;
use RiceMath\LinalgSmall\LinalgSmall as L;

function rejected(callable $call, ErrorKind $kind, string $argument, string $reason): void
{
    try {
        $call();
    } catch (LinalgException $e) {
        check($e->kind === $kind && $e->argument === $argument && $e->reason === $reason, $e->getMessage());
        check(str_contains($e->getMessage(), $kind->value) && str_contains($e->getMessage(), $reason), 'message');
        return;
    }
    check(false, "accepted: $argument $reason");
}

rejected(static fn () => L::determinant([], 1), ErrorKind::Length, 'a', 'wrong length');
rejected(static fn () => L::solve([0], 1, [1]), ErrorKind::Input, 'a', 'the matrix is singular');
rejected(static fn () => L::solve([1], 1, []), ErrorKind::Length, 'b', 'wrong length');
rejected(static fn () => L::determinant([], -1), ErrorKind::Input, 'rows', 'must be nonnegative');
rejected(static fn () => L::rank([], 0, -1), ErrorKind::Input, 'columns', 'must be nonnegative');
rejected(static fn () => L::determinant(['x'], 1), ErrorKind::Input, 'a', 'each entry must be an integer');
check((string) L::determinant([2], 1) === '2', 'the process continues after errors');

$six = [1, 2, 3, 4, 5, 6];
$bad = [
    'inverse' => static fn () => L::inverse($six, 2),
    'inverseWithDeterminant' => static fn () => L::inverseWithDeterminant([1, 2, 2, 4], 2),
    'matrixPower' => static fn () => L::matrixPower($six, 2, 2),
    'trace' => static fn () => L::trace($six, 2),
    'transpose' => static fn () => L::transpose($six, 2, 2),
    'multiply' => static fn () => L::multiply($six, 2, 3, [1], 1),
    'identity' => static fn () => L::identity(-1),
    'isSymmetric' => static fn () => L::isSymmetric($six, 2),
    'isPositiveDefiniteExact' => static fn () => L::isPositiveDefiniteExact($six, 2),
    'nullspace' => static fn () => L::nullspace($six, 2, 2),
    'nullspaceInteger' => static fn () => L::nullspaceInteger($six, 2, 2),
    'columnSpace' => static fn () => L::columnSpace($six, 2, 2),
    'rowSpace' => static fn () => L::rowSpace($six, 2, 2),
    'rankNullity' => static fn () => L::rankNullity($six, 2, 2),
    'solveGeneral' => static fn () => L::solveGeneral($six, 2, 3, [1]),
    'leastSquaresExact' => static fn () => L::leastSquaresExact([1, 2, 2, 4], 2, 2, [1, 1]),
    'residualExact' => static fn () => L::residualExact($six, 2, 3, [1, 2], []),
    'projectionMatrix' => static fn () => L::projectionMatrix([1, 2, 2, 4], 2, 2),
    'adjugate' => static fn () => L::adjugate($six, 2),
    'rref' => static fn () => L::rref($six, 2, 2),
    'characteristicPolynomial' => static fn () => L::characteristicPolynomial($six, 2),
];
foreach ($bad as $name => $call) {
    try {
        $call();
        check(false, "$name accepted bad input");
    } catch (LinalgException) {
        // Expected.
    }
}

foreach ([PHP_INT_MIN, PHP_INT_MAX] as $value) {
    check((string) L::determinant([$value], 1) === (string) $value, 'i64 boundary');
}
check((string) L::determinant([], 0) === '1', 'empty determinant');
check(L::solve([], 0, [])->numerators === [], 'empty solve');
check(L::adjugate([], 0) === [], 'empty adjugate');
check(implode(',', L::characteristicPolynomial([], 0)) === '1', 'empty polynomial');
foreach ([[0, 0], [0, 3], [3, 0]] as [$r, $c]) {
    check(L::rank([], $r, $c) === 0, 'empty rank');
    $reduced = L::rref([], $r, $c);
    check($reduced->rank === 0 && $reduced->values === [], 'empty rref');
}
// Documented examples.
check((string) L::inverse([2, 1, 5, 3], 2)[0] === '3', 'inverse example');
check((string) L::trace([1, 2, 3, 4], 2) === '5', 'trace example');
check(implode(',', L::transpose([1, 2, 3, 4, 5, 6], 2, 3)) === '1,4,2,5,3,6', 'transpose example');
check(implode(',', L::multiply([1, 2], 1, 2, [3, 4], 1)) === '11', 'multiply example');
check(implode(',', L::identity(2)) === '1,0,0,1', 'identity example');
check(L::isSymmetric([1, 2, 2, 1], 2), 'isSymmetric example');
check((string) L::matrixPower([1, 1, 0, 1], 2, 2)[1] === '2', 'matrixPower example');
check((string) L::inverseWithDeterminant([2], 1)->determinant === '2', 'inverseWithDeterminant example');
check(L::nullspace([1, 1], 1, 2)->count === 1, 'nullspace example');
check(L::columnSpace([1, 2, 2, 4], 2, 2)->count === 1, 'columnSpace example');
check(L::rowSpace([1, 2, 2, 4], 2, 2)->count === 1, 'rowSpace example');
check(L::solveGeneral([2], 1, 1, [3]) !== null, 'solveGeneral example');
check(implode(',', L::projectionMatrix([1, 0], 2, 1)) === '1,0,0,0', 'projectionMatrix example');
echo "errors ok\n";
