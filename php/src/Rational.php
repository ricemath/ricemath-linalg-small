<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** A reduced fraction with a positive denominator. Zero is 0/1. */
final readonly class Rational
{
    public function __construct(public Integer128 $numerator, public Integer128 $denominator)
    {
    }

    /** Return the fraction as text: "3/2", or "3" when the denominator is 1. */
    public function toString(): string
    {
        $denominator = $this->denominator->toString();
        return $denominator === '1' ? $this->numerator->toString() : $this->numerator->toString() . '/' . $denominator;
    }

    public function __toString(): string
    {
        return $this->toString();
    }
}
