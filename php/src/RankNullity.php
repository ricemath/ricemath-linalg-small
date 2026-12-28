<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** The rank and the nullity of a matrix. */
final readonly class RankNullity
{
    public function __construct(public int $rank, public int $nullity)
    {
    }
}
