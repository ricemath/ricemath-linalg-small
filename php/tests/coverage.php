<?php

declare(strict_types=1);

// Usage: php coverage.php [header [tsv [page]]]. Each C function needs a call or a reason.
require __DIR__ . '/bootstrap.php';

$header = $argv[1] ?? ROOT . '/capi/include/ricemath_linalg_small.h';
$tsv = $argv[2] ?? dirname(__DIR__) . '/not-in-this-package.tsv';
$page = file_get_contents($argv[3] ?? dirname(__DIR__) . '/README.md');
$source = file_get_contents(dirname(__DIR__) . '/src/LinalgSmall.php');
check($page !== false && $source !== false, 'cannot read the page or the wrapper');

$reasons = [];
foreach (file($tsv, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: [] as $line) {
    if ($line[0] !== '#' && str_contains($line, "\t")) {
        [$name, $reason] = explode("\t", $line, 2);
        $reasons[$name] = $reason;
    }
}

$names = header_names($header);
check($names !== [], 'no function found in the header');
$missing = [];
foreach ($names as $name) {
    $method = method_name($name);
    $call = str_starts_with($name, 'rm_python_')
        ? "'" . substr($name, strlen('rm_python_')) . "'"
        : $name . '(';
    $wrapped = method_exists(RiceMath\LinalgSmall\LinalgSmall::class, $method) && str_contains($source, $call);
    if (!$wrapped && !isset($reasons[$name])) {
        $missing[] = $name;
    }
    if ($wrapped && !str_contains($page, "`$method(")) {
        $missing[] = "$name (no line on the page)";
    }
}
if ($missing !== []) {
    fwrite(STDERR, 'FAIL: no PHP call, no reason or no page line for: ' . implode(', ', $missing) . "\n");
    exit(1);
}
echo 'coverage ok: ', count($names), " header functions are wrapped or have a reason\n";
