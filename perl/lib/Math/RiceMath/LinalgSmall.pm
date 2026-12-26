package Math::RiceMath::LinalgSmall;

use strict;
use warnings;
use Exporter 'import';
use FFI::Platypus::Buffer ();
use Math::RiceMath::LinalgSmall::Error;
use Math::RiceMath::LinalgSmall::FFI;

our $VERSION = '0.1.0';

# One line for each public function: name, argument names, C argument kinds,
# name of the scalar result (- for none), and the rule of the default out count (- for none).
my %DEFAULT = (
    q{-}   => sub { return 0 },
    len    => sub { return $_[0] },
    n      => sub { return $_[1] },
    n_plus => sub { return $_[1] + 1 },
);
my @LINES = (
    'determinant a,n,work a,work,res_int - -',
    'rank a,rows,columns,work a,work,res_size - -',
    'rref a,rows,columns,out a,work,out_rat,res_size rank len',
    'characteristic_polynomial a,n,work,out a,work,out_int - n_plus',
    'solve a,n,b,work,out a,b,work,out_int,res_int denominator n',
    'adjugate a,n,work,out a,work,out_int - len',
);

sub _table_line {
    my ($line) = @_;
    my ( $name, $names, $kinds, $result, $rule ) = split /\s+/xms, $line;
    return [
        $name,                             "rm_linalgsmall_$name",
        [ split /,/xms, $names ],          [ split /,/xms, $kinds ],
        $result eq q{-} ? undef : $result, $DEFAULT{$rule}
    ];
}
my @TABLE = map { _table_line($_) } @LINES;

our @EXPORT_OK = map { $_->[0] } @TABLE;

my %STATUS_CLASS = (
    1 => [ 'InvalidInput', 'invalid_input' ],
    2 => [ 'Length',       'length' ],
    3 => [ 'Overflow',     'overflow' ],
    4 => [ 'NullPointer',  'null_pointer' ],
    5 => [ 'Internal',     'internal' ],
);

my $RECORD = 'record(Math::RiceMath::LinalgSmall::FFI::';
my %C_TYPE = (
    a        => "${RECORD}Matrix)",
    b        => "${RECORD}Input)",
    work     => "${RECORD}Buffer)",
    out_int  => "${RECORD}Integers)",
    out_rat  => "${RECORD}Rationals)",
    res_int  => "${RECORD}Integer)*",
    res_size => 'size_t*',
);
my $DETAIL_TYPE = "${RECORD}Detail)*";

my %CODE;

sub _record {
    my ( $name, %fields ) = @_;
    Math::RiceMath::LinalgSmall::FFI::ffi();
    return Math::RiceMath::LinalgSmall::FFI::record_class($name)->new(%fields);
}

# Keeps a copy of the bytes alive and returns its address.
sub _region {
    my ( $bytes, $keep ) = @_;
    push @{$keep}, $bytes;
    my ($pointer) = FFI::Platypus::Buffer::scalar_to_buffer( $keep->[-1] );
    return $pointer;
}

sub _plain_text {
    my ($text)  = @_;
    my ($plain) = split /\0/xms, $text // q{};
    return $plain // q{};
}

sub _throw {
    my ( $status, $detail )    = @_;
    my ( $class,  $kind_name ) = @{ $STATUS_CLASS{$status} // [ 'Internal', 'internal' ] };
    return "Math::RiceMath::LinalgSmall::Error::$class"->throw(
        status    => $status,
        kind      => $detail->kind,
        kind_name => $kind_name,
        field     => _plain_text( $detail->argument ),
        reason    => _plain_text( $detail->reason ),
        position  => undef,
    );
}

sub _integer {
    my ( $low, $high ) = @_;
    return { low => $low, high => $high };
}

sub _unpack_out {
    my ( $kind, $bytes ) = @_;
    if ( $kind eq 'out_int' ) {
        my @words = unpack '(Qq)*', $bytes;
        return [ map { _integer( $words[ 2 * $_ ], $words[ 2 * $_ + 1 ] ) } 0 .. @words / 2 - 1 ];
    }
    my @words = unpack '(QqQq)*', $bytes;
    return [
        map {
            {   numerator   => _integer( @words[ 4 * $_,     4 * $_ + 1 ] ),
                denominator => _integer( @words[ 4 * $_ + 2, 4 * $_ + 3 ] ),
            }
        } 0 .. @words / 4 - 1
    ];
}

sub _function {
    my ( $cname, $kinds ) = @_;
    return $CODE{$cname} //= do {
        my @types = ( ( map { $C_TYPE{$_} } @{$kinds} ), $DETAIL_TYPE );
        Math::RiceMath::LinalgSmall::FFI::ffi()->function( $cname => \@types => 'sint32' );
    };
}

sub _matrix_argument {
    my ( $v, $state ) = @_;
    my $entries = $v->{a} // [];
    my $pointer = _region( pack( 'q*', @{$entries} ), $state->{keep} );
    return _record(
        'Matrix',
        data    => $pointer,
        len     => scalar @{$entries},
        rows    => $v->{rows}    // $v->{n} // 0,
        columns => $v->{columns} // $v->{n} // 0,
    );
}

sub _work_argument {
    my ( $v, $state ) = @_;
    my $n       = $state->{n};
    my $size    = $v->{work} // ( 64 * ( $state->{len} + $n + 2 ) + 16 * $n * ( $n + 1 ) + 15 );
    my $pointer = _region( "\0" x $size, $state->{keep} );
    return _record( 'Buffer', data => $pointer, len => $size );
}

sub _out_argument {
    my ( $kind, $v, $state ) = @_;
    my $count   = $v->{out} // $state->{default}->( $state->{len}, $state->{n} );
    my $width   = $kind eq 'out_int' ? 16 : 32;
    my $pointer = _region( "\0" x ( $width * $count ), $state->{keep} );
    $state->{out_kind}  = $kind;
    $state->{out_index} = $#{ $state->{keep} };
    return _record(
        $kind eq 'out_int' ? 'Integers' : 'Rationals',
        data => $pointer,
        len  => $count
    );
}

# Builds the C argument of one kind.
sub _argument {
    my ( $kind, $v, $state ) = @_;
    return _matrix_argument( $v, $state ) if $kind eq 'a';
    return _work_argument( $v, $state )   if $kind eq 'work';
    if ( $kind eq 'b' ) {
        my $entries = $v->{b} // [];
        my $pointer = _region( pack( 'q*', @{$entries} ), $state->{keep} );
        return _record( 'Input', data => $pointer, len => scalar @{$entries} );
    }
    if ( $kind eq 'res_size' ) {
        $state->{size} = 0;
        return \$state->{size};
    }
    if ( $kind eq 'res_int' ) {
        $state->{integer} = _record('Integer');
        return $state->{integer};
    }
    return _out_argument( $kind, $v, $state );
}

sub _result {
    my ( $state, $name ) = @_;
    my $integer = $state->{integer};
    my $scalar  = $integer ? _integer( $integer->low, $integer->high ) : $state->{size};
    return $scalar if !$state->{out_kind};
    my $list = _unpack_out( $state->{out_kind}, $state->{keep}[ $state->{out_index} ] );
    return $list if !defined $name;
    return { out => $list, $name => $scalar };
}

sub _call {
    my ( $entry, @values ) = @_;
    my ( undef, $cname, $names, $kinds, $result_name, $default ) = @{$entry};
    my %v;
    @v{ @{$names} } = @values;
    my $state = {
        keep    => [],
        len     => scalar @{ $v{a} // [] },
        n       => $v{n}    // $v{rows} // 0,
        default => $default // sub {0},
    };
    my @args   = map { _argument( $_, \%v, $state ) } @{$kinds};
    my $detail = _record('Detail');
    my $status = _function( $cname, $kinds )->( @args, $detail );
    _throw( $status, $detail ) if $status != 0;
    return _result( $state, $result_name );
}

for my $entry (@TABLE) {
    my $code = sub { return _call( $entry, @_ ) };
    no strict 'refs';    ## no critic (TestingAndDebugging::ProhibitNoStrict) -- one table makes the subs
    *{ __PACKAGE__ . q{::} . $entry->[0] } = $code;
}

# The 18 exact matrix functions have one C shape (rm_python_*): matrix, second input, fractions,
# a number, out fractions, two counts, detail. _space calls them all.
my $MAX_OUT = 2**24;
my @SPACE   = qw(
    inverse inverse_with_determinant matrix_power trace transpose multiply identity is_symmetric
    is_positive_definite_exact nullspace nullspace_integer column_space row_space rank_nullity
    solve_general least_squares_exact residual_exact projection_matrix
);
push @EXPORT_OK, @SPACE;

sub _word_pair {
    my ($value) = @_;
    return ( $value->{low},                   $value->{high} ) if ref $value eq 'HASH';
    return ( unpack( 'Q', pack 'q', $value ), $value < 0 ? -1 : 0 );
}

sub _fraction_bytes {
    my ($fractions) = @_;
    return join q{},
        map { pack 'QqQq', _word_pair( $_->{numerator} ), _word_pair( $_->{denominator} ) }
        @{ $fractions // [] };
}

sub _space_function {
    my ($name) = @_;
    my $cname = "rm_python_$name";
    return $CODE{$cname} //= do {
        my @types = (
            "${RECORD}Matrix)",    "${RECORD}Input)", "${RECORD}Rationals)", 'sint64',
            "${RECORD}Rationals)", 'opaque',          $DETAIL_TYPE
        );
        Math::RiceMath::LinalgSmall::FFI::ffi()->function( $cname => \@types => 'sint32' );
    };
}

sub _space_capacity_check {
    my ($capacity) = @_;
    return if $capacity >= 0 && $capacity <= $MAX_OUT;
    return Math::RiceMath::LinalgSmall::Error::Overflow->throw(
        status    => 3,
        kind      => 3,
        kind_name => 'overflow',
        field     => 'out',
        reason    => 'size does not fit',
        position  => undef,
    );
}

# Returns the main count and an array ref of fractions.
sub _space {
    my ( $name, $v ) = @_;
    my $capacity = $v->{capacity};
    _space_capacity_check($capacity);
    my $keep   = [];
    my $matrix = _matrix_argument( $v, { keep => $keep } );
    my $extra  = $v->{b} // [];
    my $input  = _record(
        'Input',
        data => _region( pack( 'q*', @{$extra} ), $keep ),
        len  => scalar @{$extra}
    );
    my $given = $v->{x} // [];
    my $x     = _record(
        'Rationals',
        data => _region( _fraction_bytes($given), $keep ),
        len  => scalar @{$given}
    );
    my $out_at   = _region( "\0" x ( 32 * $capacity + 1 ), $keep );
    my $out      = _record( 'Rationals', data => $out_at, len => $capacity );
    my $out_ix   = $#{$keep};
    my $counts   = _region( "\0" x 16, $keep );
    my $count_ix = $#{$keep};
    my $detail   = _record('Detail');
    my $status
        = _space_function($name)->( $matrix, $input, $x, $v->{param} // 0, $out, $counts, $detail );
    _throw( $status, $detail ) if $status != 0;
    my ( $count, $written ) = unpack 'J2', $keep->[$count_ix];
    my $words = substr $keep->[$out_ix], 0, 32 * $written;
    return ( $count, _unpack_out( 'out_rat', $words ) );
}

sub _whole {
    my ($fractions) = @_;
    return [ map { $_->{numerator} } @{$fractions} ];
}

sub _square_space {
    my ( $name, $a, $n, $capacity, $param ) = @_;
    return _space( $name,
        { a => $a, rows => $n, columns => $n, capacity => $capacity, param => $param } );
}

sub _rect_space {
    my ( $name, $a, $rows, $columns, %more ) = @_;
    return _space( $name, { a => $a, rows => $rows, columns => $columns, %more } );
}

sub inverse {
    my ( $a,    $n )      = @_;
    my ( undef, $values ) = _square_space( 'inverse', $a, $n, $n * $n );
    return $values;
}

sub inverse_with_determinant {
    my ( $a,    $n )      = @_;
    my ( undef, $values ) = _square_space( 'inverse_with_determinant', $a, $n, $n * $n + 1 );
    my $determinant = pop @{$values};
    return { inverse => $values, determinant => $determinant->{numerator} };
}

sub matrix_power {
    my ( $a, $n, $power ) = @_;
    my ( undef, $values ) = _square_space( 'matrix_power', $a, $n, $n * $n, $power );
    return $values;
}

sub trace {
    my ( $a,    $n )      = @_;
    my ( undef, $values ) = _square_space( 'trace', $a, $n, 1 );
    return $values->[0]{numerator};
}

sub transpose {
    my ( $a, $rows, $columns ) = @_;
    my ( undef, $values )
        = _rect_space( 'transpose', $a, $rows, $columns, capacity => $rows * $columns );
    return _whole($values);
}

sub multiply {
    my ( $a, $rows, $k, $b, $columns ) = @_;
    my ( undef, $values ) = _rect_space(
        'multiply', $a, $rows, $k,
        capacity => $rows * $columns,
        b        => $b,
        param    => $columns
    );
    return _whole($values);
}

sub identity {
    my ($n) = @_;
    my ( undef, $values ) = _rect_space( 'identity', [], 0, 0, capacity => $n * $n, param => $n );
    return _whole($values);
}

sub is_symmetric {
    my ( $a, $n ) = @_;
    my ($count) = _square_space( 'is_symmetric', $a, $n, 0 );
    return $count == 1 ? 1 : 0;
}

sub is_positive_definite_exact {
    my ( $a, $n ) = @_;
    my ($count) = _square_space( 'is_positive_definite_exact', $a, $n, 0 );
    return $count == 1 ? 1 : 0;
}

sub nullspace {
    my ( $a, $rows, $columns ) = @_;
    my ( $count, $values )
        = _rect_space( 'nullspace', $a, $rows, $columns, capacity => $columns * $columns );
    return { nullity => $count, out => $values };
}

sub nullspace_integer {
    my ( $a, $rows, $columns ) = @_;
    my ( $count, $values )
        = _rect_space( 'nullspace_integer', $a, $rows, $columns, capacity => $columns * $columns );
    return { nullity => $count, out => _whole($values) };
}

sub column_space {
    my ( $a, $rows, $columns ) = @_;
    my ( $count, $values )
        = _rect_space( 'column_space', $a, $rows, $columns, capacity => $rows * $columns );
    return { rank => $count, out => _whole($values) };
}

sub row_space {
    my ( $a, $rows, $columns ) = @_;
    my ( $count, $values )
        = _rect_space( 'row_space', $a, $rows, $columns, capacity => $rows * $columns );
    return { rank => $count, out => $values };
}

sub rank_nullity {
    my ( $a, $rows, $columns ) = @_;
    my ( $count, $values ) = _rect_space( 'rank_nullity', $a, $rows, $columns, capacity => 1 );
    return { rank => $count, nullity => $values->[0]{numerator}{low} };
}

sub solve_general {
    my ( $a, $rows, $columns, $b ) = @_;
    my ( $count, $values ) = _rect_space(
        'solve_general', $a, $rows, $columns,
        capacity => $columns + $columns * $columns,
        b        => $b
    );
    return if $count == 0;
    my @all = @{$values};
    return { particular => [ splice @all, 0, $columns ], basis => \@all };
}

sub least_squares_exact {
    my ( $a, $rows, $columns, $b ) = @_;
    my ( undef, $values )
        = _rect_space( 'least_squares_exact', $a, $rows, $columns, capacity => $columns, b => $b );
    return $values;
}

sub residual_exact {
    my ( $a, $rows, $columns, $b, $x ) = @_;
    my ( undef, $values ) = _rect_space(
        'residual_exact', $a, $rows, $columns,
        capacity => $rows + 1,
        b        => $b,
        x        => $x
    );
    my $norm = pop @{$values};
    return { residual => $values, squared_norm => $norm };
}

sub projection_matrix {
    my ( $a, $rows, $columns ) = @_;
    my ( undef, $values )
        = _rect_space( 'projection_matrix', $a, $rows, $columns, capacity => $rows * $rows );
    return $values;
}

1;

__END__

=head1 NAME

Math::RiceMath::LinalgSmall - exact linear algebra for small integer matrices

=head1 SYNOPSIS

    use Math::RiceMath::LinalgSmall qw(determinant);
    my $det = determinant( [ 2, 1, 1, 3 ], 2 );    # { low => 5, high => 0 }

=head1 DESCRIPTION

This module binds the C library of ricemath-linalg-small with L<FFI::Platypus>.
A matrix is an array ref of signed 64-bit integers in row order.
An integer result is a hash ref with C<low> (unsigned 64 bits) and C<high> (signed 64 bits).
Its value is C<high * 2**64 + low>.
The argument C<work> is the scratch size in bytes, and C<out> is the number of output entries.
Both are optional: the default is a size that is large enough.

=head1 FUNCTIONS

=head2 determinant

    my $det = determinant( $a, $n, $work );

The exact determinant of the C<$n> by C<$n> matrix C<$a>, as an integer hash ref.

=head2 rank

    my $rank = rank( $a, $rows, $columns, $work );

The rank of C<$a> over the rationals, as a number.

=head2 rref

    my $r = rref( $a, $rows, $columns, $out );

A hash ref. C<rank> is the rank. C<out> is an array ref of the reduced fractions in row order.
Each fraction is a hash ref with C<numerator> and C<denominator>, which are integer hash refs.

=head2 characteristic_polynomial

    my $p = characteristic_polynomial( $a, $n, $work, $out );

An array ref of C<$n + 1> integer hash refs: the coefficients of det(x I - A), highest power first.

=head2 solve

    my $s = solve( $a, $n, $b, $work, $out );

Solves C<A x = b>. A hash ref. C<out> holds C<$n> integer numerators.
C<denominator> is their positive common denominator.

=head2 adjugate

    my $adj = adjugate( $a, $n, $work, $out );

An array ref of the integer hash refs of the adjugate, in row order.

=head2 inverse

    my $inverse = inverse( $a, $n );

An array ref of the C<$n * $n> fractions of the exact inverse, in row order.
It throws for a matrix that is not square and for a singular matrix.

=head2 inverse_with_determinant

    my $r = inverse_with_determinant( $a, $n );

A hash ref. C<inverse> is the array ref of fractions. C<determinant> is an integer hash ref.

=head2 matrix_power

    my $p = matrix_power( $a, $n, $power );

An array ref of the fractions of C<$a> to an integer power. A negative power uses the inverse.

=head2 trace

    my $t = trace( $a, $n );

The sum of the diagonal, as an integer hash ref.

=head2 transpose

    my $t = transpose( $a, $rows, $columns );

An array ref of integer hash refs: the C<$columns> by C<$rows> transpose in row order.

=head2 multiply

    my $m = multiply( $a, $rows, $k, $b, $columns );

An array ref of integer hash refs: the C<$rows> by C<$columns> product of the C<$rows> by C<$k> matrix
C<$a> and the C<$k> by C<$columns> matrix C<$b>.

=head2 identity

    my $i = identity($n);

An array ref of integer hash refs: the C<$n> by C<$n> identity matrix.

=head2 is_symmetric

    my $yes = is_symmetric( $a, $n );

1 when the square matrix equals its transpose, else 0.

=head2 is_positive_definite_exact

    my $yes = is_positive_definite_exact( $a, $n );

1 when the matrix is symmetric and positive definite, tested exactly, else 0.

=head2 nullspace

    my $r = nullspace( $a, $rows, $columns );

A hash ref. C<nullity> is the nullity. C<out> is the array ref of fractions of the basis vectors,
one vector of C<$columns> fractions after another.

=head2 nullspace_integer

    my $r = nullspace_integer( $a, $rows, $columns );

A hash ref. C<nullity> is the nullity. C<out> is the array ref of integer hash refs of the basis,
whole numbers with no common factor in a vector.

=head2 column_space

    my $r = column_space( $a, $rows, $columns );

A hash ref. C<rank> is the rank. C<out> is the array ref of integer hash refs of the pivot columns.

=head2 row_space

    my $r = row_space( $a, $rows, $columns );

A hash ref. C<rank> is the rank. C<out> is the array ref of fractions of the nonzero rows of the
reduced row echelon form.

=head2 rank_nullity

    my $r = rank_nullity( $a, $rows, $columns );

A hash ref with the numbers C<rank> and C<nullity>.

=head2 solve_general

    my $s = solve_general( $a, $rows, $columns, $b );

Solves C<A x = b> for every solution. It returns undef for an inconsistent system. Else a hash ref:
C<particular> is the array ref of C<$columns> fractions. C<basis> is the array ref of the fractions
of the null space basis.

=head2 least_squares_exact

    my $x = least_squares_exact( $a, $rows, $columns, $b );

An array ref of C<$columns> fractions: the exact least-squares solution. The matrix needs full
column rank.

=head2 residual_exact

    my $r = residual_exact( $a, $rows, $columns, $b, $x );

A hash ref. C<residual> is the array ref of the fractions of C<b - A x>. C<squared_norm> is the
fraction of its squared length. C<$x> is an array ref of hash refs with C<numerator> and
C<denominator>; each is a plain integer or an integer hash ref.

=head2 projection_matrix

    my $p = projection_matrix( $a, $rows, $columns );

An array ref of the C<$rows * $rows> fractions of the projection onto the column space.
The matrix needs full column rank.

=head1 ERRORS

A non-zero C status throws an object of a subclass of L<Math::RiceMath::LinalgSmall::Error>:
C<InvalidInput> (1), C<Length> (2), C<Overflow> (3), C<NullPointer> (4), C<Internal> (5).
Its fields C<status>, C<kind>, C<kind_name>, C<field> and C<reason> come from the C detail.
A missing C library throws C<Math::RiceMath::LinalgSmall::Error::LibraryNotFound>.

=head1 LICENSE

MIT OR Apache-2.0

=cut
