<?php

declare(strict_types=1);

// Run the examples of php/README.md and compare their output with the page.
require __DIR__ . '/bootstrap.php';

$page = file_get_contents(dirname(__DIR__) . '/README.md');
check($page !== false, 'cannot read the page');
check(!str_contains($page, '<!-- package: in preparation -->'), 'the page still says: in preparation');
check(str_contains($page, '<!-- user-page -->') && str_contains($page, '**Languages:**'), 'page frame');
check(str_contains($page, "\n## Errors") && str_contains($page, "\n## Release notes"), 'page sections');
preg_match_all('/```php\n(<\?php.*?)```/s', $page, $examples);
preg_match_all('/```text\n(.*?)```/s', $page, $outputs);
check(count($examples[1]) >= 2 && count($outputs[1]) >= 2, 'the page needs a complete example and an error example');

$directory = ROOT . '/target/php/page';
is_dir($directory . '/vendor') || mkdir($directory . '/vendor', 0777, true);
file_put_contents($directory . '/vendor/autoload.php', "<?php require " . var_export(realpath(dirname(__DIR__) . '/src/autoload.php'), true) . ";\n");
foreach ([0 => 'example', 1 => 'error'] as $index => $name) {
    $file = "$directory/$name.php";
    file_put_contents($file, $examples[1][$index]);
    $php = escapeshellarg(PHP_BINARY);
    $output = shell_exec("$php -d ffi.enable=1 -d error_reporting=-1 " . escapeshellarg($file) . ' 2>&1');
    check($output === $outputs[1][$index], "page output of $name: got " . var_export($output, true));
}
echo "page ok: the examples ran and their output agrees\n";
