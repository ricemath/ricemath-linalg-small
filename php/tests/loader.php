<?php

declare(strict_types=1);

// Loader order: RICEMATH_LINALG_SMALL_LIB, then php/lib/, then the system search.
require __DIR__ . '/bootstrap.php';

use RiceMath\LinalgSmall\ErrorKind;
use RiceMath\LinalgSmall\LinalgException;
use RiceMath\LinalgSmall\Native;

$built = getenv('RICEMATH_LINALG_SMALL_LIB');
check(is_string($built) && is_file($built), 'set RICEMATH_LINALG_SMALL_LIB to the built library');
$name = Native::libraryName();
$candidates = Native::candidates();
check($candidates[0] === $built, 'the variable comes first');
check($candidates[1] === dirname(__DIR__) . '/lib/' . $name, 'php/lib/ comes second');
check($candidates[2] === $name, 'the system search comes last');

/** Run a child program with the given library variable (null: not set); return its output. */
function child(?string $library, string $code): string
{
    $env = ['PATH' => (string) getenv('PATH')];
    if ($library !== null) {
        $env['RICEMATH_LINALG_SMALL_LIB'] = $library;
    }
    $php = escapeshellarg(PHP_BINARY);
    $script = 'error_reporting(E_ALL); require ' . var_export(dirname(__DIR__) . '/src/autoload.php', true) . '; ' . $code;
    $process = proc_open("$php -d ffi.enable=1 -r " . escapeshellarg($script), [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, null, $env);
    check(is_resource($process), 'cannot start php');
    $out = stream_get_contents($pipes[1]) . stream_get_contents($pipes[2]);
    proc_close($process);
    return $out;
}

$use = 'echo RiceMath\LinalgSmall\LinalgSmall::determinant([3,8,4,6],2);';
check(child($built, $use) === '-14', 'the variable loads the library');

$try = 'try { ' . $use . ' } catch (RiceMath\LinalgSmall\LinalgException $e) { echo $e->kind->value, "|", $e->getMessage(); }';
$out = child('/nonexistent/' . $name, $try);
check(str_starts_with($out, 'LOAD|'), "a missing library gives the kind LOAD: $out");
check(str_contains($out, '/nonexistent/' . $name) && str_contains($out, 'lib/' . $name), 'the message names the places tried');

$lib = dirname(__DIR__) . '/lib/' . $name;
check(!file_exists($lib), 'php/lib/ must hold no library before this test');
check(copy($built, $lib), 'cannot copy the library to php/lib/');
try {
    check(child(null, $use) === '-14', 'php/lib/ loads when the variable is not set');
    check(child('/nonexistent/' . $name, $use) === '-14', 'php/lib/ loads when the variable names no file');
} finally {
    unlink($lib);
}
echo "loader ok\n";
