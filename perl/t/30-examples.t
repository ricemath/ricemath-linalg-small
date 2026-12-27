package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Spec;
use File::Temp qw(tempdir);
use FindBin    ();

# Each perl block of docs/perl.md runs as a program of its own. A block that is no program
# (a form with names in place of values) is listed here with its reason.
my %NOT_A_PROGRAM = ();

my $root = File::Spec->catdir( $FindBin::Bin, File::Spec->updir );
my $doc  = File::Spec->catfile( $root, File::Spec->updir, 'docs', 'perl.md' );
my $lib  = File::Spec->catdir( $root, 'lib' );

sub slurp {
    my ($path) = @_;
    open my $fh, '<', $path or croak "$path: $!";
    local $/ = undef;
    my $text = <$fh>;
    close $fh or croak "$path: $!";
    return $text;
}

# The output that follows a block: a text block, or a line "Output: `...`".
sub expected_after {
    my ( $lines, $from ) = @_;
    my $k = $from;
    while (
        $k <= $#{$lines}
        && (   $lines->[$k] =~ m{ \A \s* \z }xms
            || $lines->[$k] =~ m{ \A <!-- }xms )
        )
    {
        $k++;
    }
    return if $k > $#{$lines};
    if ( $lines->[$k] eq '```text' ) {
        my @out;
        for ( my $m = $k + 1; $m <= $#{$lines} && $lines->[$m] ne '```'; $m++ ) {
            push @out, $lines->[$m];
        }
        return join "\n", @out;
    }
    if ( $lines->[$k] =~ m{ \A Output:\s`(.*)`\.\s*\z }xms ) {
        return $1;
    }
    return;
}

# Return the perl blocks as [ number, code, expected output or undef ].
sub perl_blocks {
    my ($text) = @_;
    my @lines  = split /\n/xms, $text;
    my @blocks;
    for my $i ( 0 .. $#lines ) {
        next if $lines[$i] ne '```perl';
        my @code;
        my $j = $i + 1;
        while ( $j <= $#lines && $lines[$j] ne '```' ) {
            push @code, $lines[$j];
            $j++;
        }
        my $code = join( "\n", @code ) . "\n";
        my $want = expected_after( \@lines, $j + 1 );
        push @blocks, [ scalar(@blocks) + 1, $code, $want ];
    }
    return @blocks;
}

my @blocks = perl_blocks( slurp($doc) );
ok( @blocks >= 28, 'the document has at least 28 perl blocks' ) or croak 'too few blocks';

my $dir = tempdir( CLEANUP => 1 );

for my $block (@blocks) {
    my ( $number, $code, $want ) = @{$block};
    next if exists $NOT_A_PROGRAM{$number};

    my $file = File::Spec->catfile( $dir, "example_$number.pl" );
    open my $out, '>', $file or croak "$file: $!";
    print {$out} $code or croak "$file: $!";
    close $out         or croak "$file: $!";

    open my $run, '-|', $^X, "-I$lib", $file or croak "run: $!";
    my $got = do { local $/ = undef; <$run> };
    my $ok  = close $run;

    ok( $ok, "perl block $number runs as a program with exit code 0" )
        or diag( 'exit status: ' . ( $? >> 8 ) . "\n" . ( $got // q{} ) );

    next if !defined $want;
    ( my $have   = $got // q{} ) =~ s/\s+\z//xms;
    ( my $expect = $want )       =~ s/\s+\z//xms;
    is( $have, $expect, "perl block $number prints the output of the document" );
}

done_testing;

1;
