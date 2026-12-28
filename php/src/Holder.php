<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** A C struct and the C memory that it points to. Keep the holder alive for the whole call. */
final readonly class Holder
{
    public function __construct(public \FFI\CData $struct, public \FFI\CData $backing)
    {
    }
}
