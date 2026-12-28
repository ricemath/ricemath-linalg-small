<?php

declare(strict_types=1);

// Shared set-up of the plain test programs: all PHP messages are failures.
error_reporting(E_ALL);
set_error_handler(static function (int $level, string $message, string $file, int $line): never {
    throw new ErrorException($message, 0, $level, $file, $line);
});
require dirname(__DIR__) . '/src/autoload.php';

const ROOT = __DIR__ . '/../..';

/** Fail the program with exit code 1 when the condition is false. */
function check(bool $condition, string $message): void
{
    if (!$condition) {
        fwrite(STDERR, "FAIL: $message\n");
        exit(1);
    }
}

/** Return the C function names of the header, in order. */
function header_names(string $path): array
{
    $text = file_get_contents($path);
    check($text !== false, "cannot read $path");
    preg_match_all('/^int32_t (rm_\w+)\(/m', $text, $found);
    return $found[1];
}

/** Turn a C name such as rm_python_matrix_power into the method name matrixPower. */
function method_name(string $c_name): string
{
    $short = preg_replace('/^rm_(linalgsmall|python)_/', '', $c_name);
    return lcfirst(str_replace(' ', '', ucwords(str_replace('_', ' ', $short))));
}

/** Split a comma list of numbers. */
function numbers(string $text): array
{
    return $text === '' ? [] : array_map('intval', explode(',', $text));
}
