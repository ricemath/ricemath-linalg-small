package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Spec;
use FindBin ();

use Math::RiceMath::LinalgSmall qw(
    determinant rank rref characteristic_polynomial solve adjugate
);

# The expected values are the exact results of the Rust core functions for these inputs
# (determinant, rank, rref, characteristic_polynomial, solve, adjugate), as 64-bit words.
sub int_bits {
    my ($x) = @_;
    return $x < 0 ? { low => ~0 - ( -$x - 1 ), high => -1 } : { low => $x, high => 0 };
}

sub ints {
    my @values = @_;
    return [ map { int_bits($_) } @values ];
}

sub fraction {
    my ( $numerator, $denominator ) = @_;
    return { numerator => int_bits($numerator), denominator => int_bits($denominator) };
}

sub error_of {
    my ($code) = @_;
    my $caught = eval { $code->(); 1 } ? undef : $@;
    return $caught;
}

# determinant
is( determinant( [ 2, 1, 1, 3 ], 2 ), int_bits( 5), 'determinant 2x2 (5)' );
is( determinant( [ 1, 2, 3, 4 ], 2 ), int_bits(-2), 'determinant 2x2 (-2)' );

# echelon
is( rank( [ 1, 2, 2, 4 ], 2, 2 ), 1, 'rank of a singular 2x2' );
is( rank( [ 1, 0, 0, 1, 1, 1 ], 3, 2 ), 2, 'rank of a 3x2 matrix' );
is( rref( [ 1, 2, 3, 4 ], 2, 2 ),
    {   rank => 2,
        out  => [ fraction( 1, 1 ), fraction( 0, 1 ), fraction( 0, 1 ), fraction( 1, 1 ) ]
    },
    'rref of an invertible 2x2'
);
is( rref( [ 1, 2, 2, 4 ], 2, 2 ),
    {   rank => 1,
        out  => [ fraction( 1, 1 ), fraction( 2, 1 ), fraction( 0, 1 ), fraction( 0, 1 ) ]
    },
    'rref of a singular 2x2'
);

# polynomial
is( characteristic_polynomial( [ 2, 1, 1, 3 ], 2 ),
    ints( 1, -5, 5 ),
    'characteristic polynomial (1)'
);
is( characteristic_polynomial( [ 1, 2, 3, 4 ], 2 ),
    ints( 1, -5, -2 ),
    'characteristic polynomial (2)'
);

# solve
is( solve( [ 2, 1, 1, 3 ], 2, [ 3, 5 ] ),
    { denominator => int_bits(5), out => ints( 4, 7 ) },
    'solve (1)'
);
is( solve( [ 2, 0, 0, 4 ], 2, [ 2, 2 ] ),
    { denominator => int_bits(2), out => ints( 2, 1 ) },
    'solve (2)'
);
is( adjugate( [ 2, 1, 1, 3 ], 2 ), ints( 3, -1, -1, 2 ), 'adjugate (1)' );
is( adjugate( [ 1, 2, 3, 4 ], 2 ), ints( 4, -2, -3, 1 ), 'adjugate (2)' );

# one error case for each module
my $length = error_of( sub { determinant( [ 1, 2, 3, 4 ], 2, 0 ) } );
isa_ok( $length, ['Math::RiceMath::LinalgSmall::Error::Length'], 'determinant: short scratch' );
is( [ $length->status, $length->kind, $length->kind_name, $length->field ],
    [ 2,               2,             'length',           'work' ],
    'determinant: fields of the C detail'
);

my $echelon = error_of( sub { rank( [ 1, 2, 3 ], 2, 2 ) } );
isa_ok( $echelon, ['Math::RiceMath::LinalgSmall::Error::Length'], 'rank: wrong entry count' );
is( [ $echelon->status, $echelon->field ], [ 2, 'a' ], 'rank: fields of the C detail' );

my $polynomial = error_of( sub { characteristic_polynomial( [ 1, 2, 3, 4 ], 2, undef, 1 ) } );
isa_ok( $polynomial, ['Math::RiceMath::LinalgSmall::Error::Length'], 'polynomial: short out' );
is( [ $polynomial->status, $polynomial->field ],
    [ 2,                   'out' ],
    'polynomial: fields of the C detail'
);

my $singular = error_of( sub { solve( [ 1, 2, 2, 4 ], 2, [ 1, 1 ] ) } );
isa_ok( $singular, ['Math::RiceMath::LinalgSmall::Error::InvalidInput'], 'solve: singular matrix' );
is( [ $singular->status, $singular->kind_name, $singular->field ],
    [ 1,                 'invalid_input',      'a' ],
    'solve: fields of the C detail'
);
like( "$singular", qr{invalid_input}xms, 'error stringifies to its message' );

# POD for each exported name
my $pm = File::Spec->catfile( $FindBin::Bin, File::Spec->updir, 'lib', 'Math', 'RiceMath',
    'LinalgSmall.pm' );
open my $fh, '<', $pm or croak "$pm: $!";
my $text = do { local $/ = undef; <$fh> };
close $fh or croak "$pm: $!";
for my $name (@Math::RiceMath::LinalgSmall::EXPORT_OK) {
    like( $text, qr{^=head2 \s+ $name \s*$}xms, "POD for $name" );
}
like( $text, qr{^=head1 \s+ ERRORS}xms, 'POD for ERRORS' );

done_testing;

1;
