<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** The inverse of a matrix and its determinant. */
final readonly class InverseWithDeterminant
{
    /** @param list<Rational> $inverse */
    public function __construct(public array $inverse, public Integer128 $determinant)
    {
    }
}
