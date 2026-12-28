<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** The residual b - A x and its squared length. */
final readonly class Residual
{
    /** @param list<Rational> $residual */
    public function __construct(public array $residual, public Rational $squaredNorm)
    {
    }
}
