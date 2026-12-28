<?php

declare(strict_types=1);

// Replay the fixtures of the Java tests (tests/fixtures). The Java tolerance is exact equality.
require __DIR__ . '/bootstrap.php';

use RiceMath\LinalgSmall\ErrorKind;
use RiceMath\LinalgSmall\LinalgException;
use RiceMath\LinalgSmall\LinalgSmall as L;
use RiceMath\LinalgSmall\Rational;

function join_all(array $items): string
{
    return implode(',', array_map(static fn ($v): string => (string) $v, $items));
}

function rows_of(string $file): array
{
    $lines = file(ROOT . '/tests/fixtures/' . $file, FILE_IGNORE_NEW_LINES);
    check($lines !== false && count($lines) > 2, "no data in $file");
    return array_map(static fn (string $line): array => explode("\t", $line), array_slice($lines, 2));
}

$count = 0;
foreach (rows_of('values.tsv') as $fields) {
    [$name, $text, $error, $want] = $fields;
    $args = explode(';', $text);
    $rows = (int) $args[0];
    $rectangular = $name === 'rank' || $name === 'rref';
    $columns = $rectangular ? (int) $args[1] : $rows;
    $a = numbers($args[$rectangular ? 2 : 1]);
    try {
        $actual = match ($name) {
            'determinant' => (string) L::determinant($a, $rows),
            'solve' => (static function () use ($a, $rows, $args): string {
                $s = L::solve($a, $rows, numbers($args[2]));
                return join_all([...$s->numerators, $s->denominator]);
            })(),
            'adjugate' => join_all(L::adjugate($a, $rows)),
            'rank' => (string) L::rank($a, $rows, $columns),
            'rref' => (static function () use ($a, $rows, $columns, $text): string {
                $r = L::rref($a, $rows, $columns);
                check($r->rank === L::rank($a, $rows, $columns), "rank of rref: $text");
                return join_all($r->values);
            })(),
            'characteristic_polynomial' => join_all(L::characteristicPolynomial($a, $rows)),
            default => throw new RuntimeException("unknown fixture $name"),
        };
        check($error === '', "expected an error: $name $text");
        check($actual === $want, "$name $text: got $actual, want $want");
    } catch (LinalgException $e) {
        check($error !== '', "unexpected error: $name $text: " . $e->getMessage());
        $overflow = $error === 'overflow';
        check($e->kind === ($overflow ? ErrorKind::Overflow : ErrorKind::Input), "kind: $name $text");
        check($e->argument === ($overflow ? $name : 'a'), "argument: $name $text");
        check($e->reason === ($overflow ? 'the value does not fit' : 'the matrix is singular'), "reason: $name $text");
    }
    ++$count;
}
check($count > 0, 'no row of values.tsv');
echo "replay values.tsv: $count rows agree exactly\n";

$spaces = 0;
foreach (rows_of('spaces.tsv') as $fields) {
    [$name, $text, $error, $want] = $fields;
    $args = explode(';', $text);
    switch ($name) {
        case 'inverse':
            if ($error !== '') {
                continue 2;
            }
            check(join_all(L::inverse(numbers($args[1]), (int) $args[0])) === $want, "$name $text");
            break;
        case 'rank_nullity':
            $r = L::rankNullity(numbers($args[2]), (int) $args[0], (int) $args[1]);
            check("{$r->rank},{$r->nullity}" === $want, "$name $text");
            break;
        case 'nullspace_integer':
            $columns = (int) $args[1];
            $r = L::nullspaceInteger(numbers($args[2]), (int) $args[0], $columns);
            $vectors = [];
            for ($v = 0; $v < $r->count; ++$v) {
                $vectors[] = join_all(array_slice($r->values, $v * $columns, $columns));
            }
            check(implode('|', $vectors) === $want, "$name $text");
            break;
        case 'least_squares':
            [$rows, $columns, $a, $b] = [(int) $args[0], (int) $args[1], numbers($args[2]), numbers($args[3])];
            if ($error !== '') {
                try {
                    L::leastSquaresExact($a, $rows, $columns, $b);
                    check(false, "accepted: $text");
                } catch (LinalgException) {
                    break;
                }
            }
            $x = L::leastSquaresExact($a, $rows, $columns, $b);
            $parts = explode('|', $want);
            check(join_all($x) === $parts[0], "$name $text");
            $res = L::residualExact($a, $rows, $columns, $b, $x);
            check(join_all($res->residual) === $parts[1], "residual $text");
            check((string) $res->squaredNorm === $parts[2], "norm $text");
            break;
        case 'positive_definite':
            check(L::isPositiveDefiniteExact(numbers($args[1]), (int) $args[0]) === ($want === 'true'), "$name $text");
            break;
        default:
            throw new RuntimeException("unknown fixture $name");
    }
    ++$spaces;
}
check($spaces > 100, 'too few rows of spaces.tsv');
echo "replay spaces.tsv: $spaces rows agree exactly\n";
echo "no float or double replay: the C header has no float or double forms; all values are exact\n";
$none = 'inverseWithDeterminant, matrixPower, trace, transpose, multiply, identity, isSymmetric, '
    . 'columnSpace, rowSpace, nullspace, solveGeneral, projectionMatrix';
echo "no replay data in tests/fixtures (not a failure; errors.php calls them): $none\n";
