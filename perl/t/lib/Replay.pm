package Replay;

use strict;
use warnings;
use Carp qw(croak);
use Math::BigInt;
use Exporter 'import';

our @EXPORT_OK = qw(read_results parse_list call_row int_value render bits64 bits32 double_bits single_bits);

# One entry for each function: the number of size arguments and slice arguments in the
# shown argument list (sizes first, then slices), and the order of the public sub arguments.
my %TABLE = (
    determinant               => { sizes => 1, slices => 1, order => [ 'a', 'size0' ] },
    rank                      => { sizes => 2, slices => 1, order => [ 'a', 'size0', 'size1' ] },
    rref                      => { sizes => 2, slices => 1, order => [ 'a', 'size0', 'size1' ] },
    characteristic_polynomial => { sizes => 1, slices => 1, order => [ 'a', 'size0' ] },
    solve                     => { sizes => 1, slices => 2, order => [ 'a', 'size0', 'b' ] },
    adjugate                  => { sizes => 1, slices => 1, order => [ 'a', 'size0' ] },
);

sub bits64 {
    my ($x) = @_;
    return unpack 'H16', pack 'Q>', $x;
}

sub bits32 {
    my ($x) = @_;
    return unpack 'H8', pack 'L>', $x;
}

sub double_bits {
    my ($d) = @_;
    return unpack 'Q<', pack 'd<', $d;
}

sub single_bits {
    my ($f) = @_;
    return unpack 'L<', pack 'f<', $f;
}

# The value of an integer record: high * 2**64 + low.
sub int_value {
    my ($record) = @_;
    my ( $low, $high ) = unpack 'Q< q<', pack 'Q< q<', $record->{low}, $record->{high};
    my $scale = Math::BigInt->new(2)->bpow(64);
    return Math::BigInt->new("$high")->bmul($scale)->badd( Math::BigInt->new("$low") );
}

sub read_results {
    my ($path) = @_;
    open my $handle, '<', $path or croak "cannot open $path: $!";
    my ( @rows, $end );
    while ( my $line = <$handle> ) {
        chomp $line;
        my @f = split /\t/xms, $line, -1;
        if ( $f[0] eq 'R' ) {
            croak "bad R line $.: expected 8 fields" if @f != 8;
            push @rows,
                {
                type            => $f[1],
                function_number => $f[2],
                id              => $f[3],
                args            => $f[4],
                results         => $f[5],
                status          => $f[6],
                detail          => $f[7],
                };
        }
        elsif ( $f[0] eq 'END' ) {
            $end = $f[1];
        }
        else {
            croak "unknown line $.: $f[0]";
        }
    }
    close $handle or croak "cannot close $path: $!";
    return ( \@rows, $end );
}

sub parse_list {
    my ($text) = @_;
    return [] if $text eq q{-};
    return [ split /,/xms, $text ];
}

# Splits the shown arguments and orders them for the public sub.
sub _arguments {
    my ( $function, $text ) = @_;
    my $spec = $TABLE{$function} or croak "no table entry for $function";
    my @items = @{ parse_list($text) };
    my %got;
    for my $i ( 0 .. $spec->{sizes} - 1 ) {
        my $item = shift @items;
        croak "bad size item in $function" if !defined $item || $item !~ /\Ai(\d+)\z/xms;
        $got{"size$i"} = $1;
    }
    my @names = ( 'a', 'b' );
    for my $i ( 0 .. $spec->{slices} - 1 ) {
        my $head = shift @items;
        croak "bad slice item in $function" if !defined $head || $head !~ /\An(\d+)\z/xms;
        my @values = splice @items, 0, $1;
        s/\Ai//xms for @values;
        $got{ $names[$i] } = \@values;
    }
    return map { $got{$_} } @{ $spec->{order} };
}

sub render {
    my @values = @_;
    return q{-} if !@values;
    return join q{,}, map { 'i' . $_ } @values;
}

# Runs the public sub; returns ( status, detail, results ) in the text form of the results file.
sub call_row {
    my ( $code, $function, $text ) = @_;
    my @args = _arguments( $function, $text );
    my $out  = eval { $code->(@args) };
    if ( my $caught = $@ ) {
        croak $caught if !ref $caught || !$caught->can('status');
        my $detail = $caught->field;
        return ( $caught->status, ( defined $detail && length $detail ? $detail : q{-} ), q{-} );
    }
    my @values;
    if ( $function eq 'rank' ) {
        @values = ($out);
    }
    elsif ( $function eq 'determinant' ) {
        @values = ( int_value($out) );
    }
    elsif ( $function eq 'rref' ) {
        @values = ( $out->{rank} );
        for my $r ( @{ $out->{out} } ) {
            push @values, int_value( $r->{numerator} ), int_value( $r->{denominator} );
        }
    }
    elsif ( $function eq 'solve' ) {
        @values = ( ( map { int_value($_) } @{ $out->{out} } ), int_value( $out->{denominator} ) );
    }
    else {
        @values = map { int_value($_) } @{$out};
    }
    return ( 0, q{-}, render(@values) );
}

1;

__END__

=head1 NAME

Replay - helpers of the fixture replay test

=head1 DESCRIPTION

Reads the fixture results file of the Rust core and calls the public subs of
Math::RiceMath::LinalgSmall with the same arguments. It renders the outcome in the text
form of the file. It also holds bit helpers built on C<pack> and C<unpack>.

=cut
