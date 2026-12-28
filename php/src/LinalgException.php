<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** A rejected call, with the kind, the argument and the reason of the C error detail. */
final class LinalgException extends \RuntimeException
{
    public function __construct(
        public readonly ErrorKind $kind,
        public readonly string $argument,
        public readonly string $reason,
    ) {
        parent::__construct($kind->value . ' ' . $argument . ': ' . $reason);
    }
}
