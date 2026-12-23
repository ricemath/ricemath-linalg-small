package main;

use strict;
use warnings;
use FindBin ();
use lib "$FindBin::Bin/lib";
use Test2::V0;

use Math::RiceMath::LinalgSmall qw(
    determinant rank rref characteristic_polynomial solve adjugate
);
use Replay qw(read_results call_row);

my $path = $ENV{RICEMATH_LINALG_SMALL_RESULTS};
die "RICEMATH_LINALG_SMALL_RESULTS is not set: it names the fixture results file of the Rust core\n"
    if !defined $path || !length $path;

my %CODE = (
    determinant               => \&determinant,
    rank                      => \&rank,
    rref                      => \&rref,
    characteristic_polynomial => \&characteristic_polynomial,
    solve                     => \&solve,
    adjugate                  => \&adjugate,
);

my ( $rows, $end ) = read_results($path);
ok( defined $end, 'the file has an END line' );
is( scalar @{$rows}, $end, 'the R count equals END' );

my ( %seen, @differences );
for my $row ( @{$rows} ) {
    my ($function) = split /:/xms, $row->{id};
    $seen{$function}++;
    my ( $status, $detail, $results ) = call_row( $CODE{$function}, $function, $row->{args} );
    my $got      = "$status|$detail|$results";
    my $expected = join q{|}, $row->{status}, $row->{detail}, $row->{results};
    push @differences, "$row->{id}: expected $expected, got $got" if $got ne $expected;
}

for my $function ( sort keys %CODE ) {
    ok( $seen{$function}, "function $function has a line" );
}

note( scalar( @{$rows} ) . ' lines replayed' );
note( 'differences: ' . scalar @differences );
note($_) for @differences[ 0 .. ( @differences > 10 ? 9 : $#differences ) ];
is( \@differences, [], 'every R line has the same status, bits and detail field' );

done_testing;

1;
