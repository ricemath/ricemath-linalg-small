package main;

use strict;
use warnings;
use Carp qw(croak);
use File::Spec;
use FindBin ();
use Test2::V0;

use Math::RiceMath::LinalgSmall qw(
    inverse inverse_with_determinant matrix_power trace transpose multiply identity is_symmetric
    is_positive_definite_exact nullspace nullspace_integer column_space row_space rank_nullity
    solve_general least_squares_exact residual_exact projection_matrix
);

# Given tests/fixtures/spaces.tsv (read in place), when Perl calls C, then the exact results agree.
# Each of the 18 functions also gets one invalid input.
my $path = File::Spec->catfile( $FindBin::Bin, ( File::Spec->updir ) x 2,
    'tests', 'fixtures', 'spaces.tsv' );

sub value_of {
    my ($integer) = @_;
    return Math::BigInt->new( $integer->{high} )
        ->blsft(64)
        ->badd( Math::BigInt->new( $integer->{low} ) );
}

sub text_of {
    my ($fraction) = @_;
    my ( $n, $d ) = ( value_of( $fraction->{numerator} ), value_of( $fraction->{denominator} ) );
    return $d->is_one ? "$n" : "$n/$d";
}

sub texts {
    my ($fractions) = @_;
    return join q{,}, map { text_of($_) } @{$fractions};
}

sub numbers {
    my ($text) = @_;
    return [ length $text ? split /,/xms, $text : () ];
}

sub whole {
    my ($integers) = @_;
    return [ map { { numerator => $_, denominator => { low => 1, high => 0 } } } @{$integers} ];
}

require Math::BigInt;
open my $fh, '<', $path or croak "$path: $!";
my @lines = <$fh>;
close $fh or croak "$path: $!";
chomp @lines;
splice @lines, 0, 2;

my %CHECK = (
    inverse => sub {
        my ( $f, $error, $value ) = @_;
        return if length $error;
        return is( texts( inverse( numbers( $f->[1] ), $f->[0] ) ), $value, 'inverse' );
    },
    rank_nullity => sub {
        my ( $f, undef, $value ) = @_;
        my $r = rank_nullity( numbers( $f->[2] ), $f->[0], $f->[1] );
        return is( "$r->{rank},$r->{nullity}", $value, 'rank_nullity' );
    },
    nullspace_integer => sub {
        my ( $f, undef, $value ) = @_;
        my $r = nullspace_integer( numbers( $f->[2] ), $f->[0], $f->[1] );
        my @vectors
            = map { whole( [ @{ $r->{out} }[ $_ * $f->[1] .. ( $_ + 1 ) * $f->[1] - 1 ] ] ) }
            0 .. $r->{nullity} - 1;
        return is( join( q{|}, map { texts($_) } @vectors ), $value, 'nullspace_integer' );
    },
    least_squares => sub {
        my ( $f, $error, $value ) = @_;
        my ( $a, $b ) = ( numbers( $f->[2] ), numbers( $f->[3] ) );
        if ( length $error ) {
            my $done = eval { least_squares_exact( $a, $f->[0], $f->[1], $b ); 1 };
            return ok( !$done, 'least_squares error' );
        }
        my @want = split /[|]/xms, $value;
        my $x    = least_squares_exact( $a, $f->[0], $f->[1], $b );
        is( texts($x), $want[0], 'least_squares x' );
        my $r = residual_exact( $a, $f->[0], $f->[1], $b, $x );
        is( texts( $r->{residual} ), $want[1], 'residual' );
        return is( text_of( $r->{squared_norm} ), $want[2], 'squared norm' );
    },
    positive_definite => sub {
        my ( $f, undef, $value ) = @_;
        return is(
            is_positive_definite_exact( numbers( $f->[1] ), $f->[0] ),
            $value eq 'true' ? 1 : 0,
            'positive_definite'
        );
    },
);

my $rows = 0;
for my $line (@lines) {
    my ( $name, $args, $error, $value ) = split /\t/xms, $line, -1;
    my $check = $CHECK{$name} or croak "unknown fixture $name";
    $check->( [ split /;/xms, $args, -1 ], $error, $value );
    $rows++;
}
ok( $rows > 100, 'spaces rows replayed' );

my @six      = ( 1, 2, 3, 4, 5, 6 );
my @singular = ( 1, 2, 2, 4 );
my %invalid  = (
    inverse                    => sub { inverse( \@six, 2 ) },
    inverse_with_determinant   => sub { inverse_with_determinant( \@singular, 2 ) },
    matrix_power               => sub { matrix_power( \@six, 2, 2 ) },
    trace                      => sub { trace( \@six, 2 ) },
    transpose                  => sub { transpose( \@six, 2, 2 ) },
    multiply                   => sub { multiply( \@six, 2, 3, [1], 1 ) },
    identity                   => sub { identity(-1) },
    is_symmetric               => sub { is_symmetric( \@six, 2 ) },
    is_positive_definite_exact => sub { is_positive_definite_exact( \@six, 2 ) },
    nullspace                  => sub { nullspace( \@six, 2, 2 ) },
    nullspace_integer          => sub { nullspace_integer( \@six, 2, 2 ) },
    column_space               => sub { column_space( \@six, 2, 2 ) },
    row_space                  => sub { row_space( \@six, 2, 2 ) },
    rank_nullity               => sub { rank_nullity( \@six, 2, 2 ) },
    solve_general              => sub { solve_general( \@six, 2, 3, [1] ) },
    least_squares_exact        => sub { least_squares_exact( \@singular, 2, 2, [ 1, 1 ] ) },
    residual_exact             => sub { residual_exact( \@six, 2, 3, [ 1, 2 ], [] ) },
    projection_matrix          => sub { projection_matrix( \@singular, 2, 2 ) },
);
is( scalar keys %invalid, 18, 'one invalid input for each of 18 functions' );
for my $name ( sort keys %invalid ) {
    my $done  = eval { $invalid{$name}->(); 1 };
    my $error = $done ? undef : $@;
    ok( defined $error && ref $error, "$name rejects invalid input" );
}
is( trace( [ 1, 2, 3, 4 ], 2 ), { low => 5, high => 0 }, 'trace example' );
is( identity(2)->[0],           { low => 1, high => 0 }, 'identity example' );

done_testing;

1;
