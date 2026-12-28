<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** The reduced row echelon form with exact fractions, and the rank. */
final readonly class RowReduction
{
    /** @param list<Rational> $values */
    public function __construct(public array $values, public int $rank)
    {
    }
}
