<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** The exact answer of A x = b: numerators with one positive common denominator. */
final readonly class Solution
{
    /** @param list<Integer128> $numerators */
    public function __construct(public array $numerators, public Integer128 $denominator)
    {
    }
}
