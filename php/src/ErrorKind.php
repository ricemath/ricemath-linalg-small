<?php

declare(strict_types=1);

namespace RiceMath\LinalgSmall;

/** The kind of a rejected call. The first five kinds are the kinds of the C error detail. */
enum ErrorKind: string
{
    case Input = 'INPUT';
    case Length = 'LENGTH';
    case Overflow = 'OVERFLOW';
    case NullPointer = 'NULL_POINTER';
    case Internal = 'INTERNAL';
    /** The C library could not be loaded. */
    case Load = 'LOAD';
}
