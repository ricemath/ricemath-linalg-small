<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** All solutions of A x = b: one particular solution and a null space basis. */
final readonly class GeneralSolution
{
    /**
     * @param list<Rational> $particular one fraction for each column
     * @param list<Rational> $basis one row for each basis vector
     */
    public function __construct(public array $particular, public array $basis)
    {
    }
}
