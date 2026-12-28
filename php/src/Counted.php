<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** Exact fractions of a space function and its main count (the rank, the nullity or a flag). */
final readonly class Counted
{
    /** @param list<Rational> $values */
    public function __construct(public array $values, public int $count)
    {
    }
}
