<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** A signed 128-bit C integer: high * 2^64 plus the low word read as unsigned. */
final readonly class Integer128
{
    /** Keep the two words. PHP has signed 64-bit integers: $low holds the bits of the unsigned word. */
    public function __construct(public int $low, public int $high)
    {
    }

    /** Make the value of a PHP integer. */
    public static function fromInt(int $value): self
    {
        return new self($value, $value < 0 ? -1 : 0);
    }

    /** Return the exact value as a decimal string. */
    public function toString(): string
    {
        $limbs = [
            $this->low & 0xFFFFFFFF,
            ($this->low >> 32) & 0xFFFFFFFF,
            $this->high & 0xFFFFFFFF,
            ($this->high >> 32) & 0xFFFFFFFF,
        ];
        $negative = $this->high < 0;
        if ($negative) {
            $carry = 1;
            foreach ($limbs as $i => $limb) {
                $sum = (~$limb & 0xFFFFFFFF) + $carry;
                $limbs[$i] = $sum & 0xFFFFFFFF;
                $carry = $sum >> 32;
            }
        }
        $digits = '';
        while ($limbs !== [0, 0, 0, 0]) {
            $rest = 0;
            for ($i = 3; $i >= 0; --$i) {
                $part = ($rest << 32) | $limbs[$i];
                $limbs[$i] = intdiv($part, 1000000000);
                $rest = $part % 1000000000;
            }
            $digits = ($limbs === [0, 0, 0, 0] ? (string) $rest : str_pad((string) $rest, 9, '0', STR_PAD_LEFT)) . $digits;
        }
        if ($digits === '') {
            return '0';
        }
        return ($negative ? '-' : '') . $digits;
    }

    public function __toString(): string
    {
        return $this->toString();
    }
}
