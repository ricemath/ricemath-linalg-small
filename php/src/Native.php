<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** Load the C library once and build the C values of one call. */
final class Native
{
    private static ?\FFI $ffi = null;

    private function __construct()
    {
    }

    /** Return the file name of the C library on this operating system. */
    public static function libraryName(): string
    {
        return match (PHP_OS_FAMILY) {
            'Darwin' => 'libricemath_linalg_small_capi.dylib',
            'Windows' => 'ricemath_linalg_small_capi.dll',
            default => 'libricemath_linalg_small_capi.so',
        };
    }

    /**
     * Return the places that the loader tries, in order.
     *
     * @return list<string>
     */
    public static function candidates(): array
    {
        $found = [];
        $named = getenv('RICEMATH_LINALG_SMALL_LIB');
        if (is_string($named) && $named !== '') {
            $found[] = $named;
        }
        $found[] = dirname(__DIR__) . DIRECTORY_SEPARATOR . 'lib' . DIRECTORY_SEPARATOR . self::libraryName();
        $found[] = self::libraryName();
        return $found;
    }

    /** Return the FFI object of the C library. The first call loads it. */
    public static function ffi(): \FFI
    {
        if (self::$ffi !== null) {
            return self::$ffi;
        }
        $declarations = file_get_contents(__DIR__ . '/declarations.h');
        if ($declarations === false) {
            throw new LinalgException(ErrorKind::Load, 'declarations.h', 'the file cannot be read');
        }
        $failures = [];
        foreach (self::candidates() as $candidate) {
            $isPath = str_contains($candidate, DIRECTORY_SEPARATOR) || str_contains($candidate, '/');
            if ($isPath && !is_file($candidate)) {
                $failures[] = $candidate . ' (no such file)';
                continue;
            }
            try {
                self::$ffi = \FFI::cdef($declarations, $candidate);
                return self::$ffi;
            } catch (\FFI\Exception $error) {
                $failures[] = $candidate . ' (' . $error->getMessage() . ')';
            }
        }
        throw new LinalgException(
            ErrorKind::Load,
            'RICEMATH_LINALG_SMALL_LIB',
            'the C library did not load; tried: ' . implode('; ', $failures)
                . '. Set RICEMATH_LINALG_SMALL_LIB to the full path of ' . self::libraryName()
                . ' and set ffi.enable to 1 or preload',
        );
    }

    /**
     * Make a C array of signed 64-bit integers (at least one element).
     *
     * @param array<int, mixed> $values
     */
    public static function int64Array(array $values, string $name): \FFI\CData
    {
        $array = self::ffi()->new('int64_t[' . max(1, count($values)) . ']');
        $i = 0;
        foreach ($values as $value) {
            if (!is_int($value)) {
                throw new LinalgException(ErrorKind::Input, $name, 'each entry must be an integer');
            }
            $array[$i++] = $value;
        }
        return $array;
    }

    /** Make the C value of a matrix. */
    public static function matrix(\FFI\CData $data, int $length, int $rows, int $columns): Holder
    {
        $matrix = self::ffi()->new('rm_linalgsmall_matrix');
        $matrix->data = self::ffi()->cast('void *', \FFI::addr($data));
        $matrix->len = $length;
        $matrix->rows = $rows;
        $matrix->columns = $columns;
        return new Holder($matrix, $data);
    }

    /** Make a C value that holds a pointer and a length: input, buffer, integers or rationals. */
    public static function pair(string $type, \FFI\CData $data, int $length): Holder
    {
        $pair = self::ffi()->new($type);
        $pair->data = self::ffi()->cast('void *', \FFI::addr($data));
        $pair->len = $length;
        return new Holder($pair, $data);
    }

    /** Make an error from the C error detail. */
    public static function error(\FFI\CData $detail): LinalgException
    {
        $kind = match ($detail->kind) {
            1 => ErrorKind::Input,
            2 => ErrorKind::Length,
            3 => ErrorKind::Overflow,
            4 => ErrorKind::NullPointer,
            default => ErrorKind::Internal,
        };
        return new LinalgException(
            $kind,
            self::text($detail->argument, 32),
            self::text($detail->reason, 96),
        );
    }

    private static function text(\FFI\CData $bytes, int $size): string
    {
        $text = \FFI::string($bytes, $size);
        $end = strpos($text, "\0");
        return $end === false ? $text : substr($text, 0, $end);
    }

    /** Read one 128-bit integer of a C array or struct. */
    public static function integer(\FFI\CData $value): Integer128
    {
        return new Integer128($value->low, $value->high);
    }
}
