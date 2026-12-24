package main;

use strict;
use warnings;
use Math::RiceMath::LinalgSmall qw(determinant rank solve characteristic_polynomial);

# Small values only: high is 0 or -1, so a negative value is minus the two-complement of low.
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}

print 'determinant: ', value( determinant( [ 3, 8, 4, 6 ], 2 ) ), "\n";
print 'rank: ',        rank( [ 1, 2, 2, 4 ], 2, 2 ),              "\n";

my $solution = solve( [ 3, 8, 4, 6 ], 2, [ -14, 3 ] );
print 'solve: ', join( ' ', map { value($_) } @{ $solution->{out} } ), ' / ',
    value( $solution->{denominator} ), "\n";

my $poly = characteristic_polynomial( [ 2, 1, 1, 3 ], 2 );
print 'polynomial: ', join( ' ', map { value($_) } @{$poly} ), "\n";

my $caught = eval { determinant( [ 1, 2, 3 ], 2 ); 1 } ? undef : $@;
if ( ref $caught && $caught->isa('Math::RiceMath::LinalgSmall::Error') ) {
    print 'error: ', $caught->kind_name, "\n";
}

1;
