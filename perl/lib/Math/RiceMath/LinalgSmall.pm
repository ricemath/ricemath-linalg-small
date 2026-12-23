package Math::RiceMath::LinalgSmall;

use strict;
use warnings;
use Exporter 'import';
use FFI::Platypus::Buffer ();
use Math::RiceMath::LinalgSmall::Error;
use Math::RiceMath::LinalgSmall::FFI;

our $VERSION = '0.0.0';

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

=head1 ERRORS

A non-zero C status throws an object of a subclass of L<Math::RiceMath::LinalgSmall::Error>:
C<InvalidInput> (1), C<Length> (2), C<Overflow> (3), C<NullPointer> (4), C<Internal> (5).
Its fields C<status>, C<kind>, C<kind_name>, C<field> and C<reason> come from the C detail.
A missing C library throws C<Math::RiceMath::LinalgSmall::Error::LibraryNotFound>.

=head1 LICENSE

MIT OR Apache-2.0

=cut
