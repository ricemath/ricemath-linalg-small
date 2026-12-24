package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Spec;
use FindBin ();

use Math::RiceMath::LinalgSmall ();

my $root    = File::Spec->catdir( $FindBin::Bin, File::Spec->updir );
my $example = File::Spec->catfile( $root, 'examples', 'example.pl' );
my $doc     = File::Spec->catfile( $root, File::Spec->updir, 'docs', 'perl.md' );

sub slurp {
    my ($path) = @_;
    open my $fh, '<', $path or croak "$path: $!";
    local $/ = undef;
    my $text = <$fh>;
    close $fh or croak "$path: $!";
    return $text;
}

my $text   = slurp($doc);
my $marker = '<!-- expected output of perl/examples/example.pl -->';
my $at     = index $text, $marker;
ok( $at >= 0, 'the document has the output marker' ) or croak 'no marker';

my $before         = substr $text, 0, $at;
my $after          = substr $text, $at + length $marker;
my ($script_block) = $before =~ m{ ```perl\n ((?:(?!```).)*) ```\s*\z }xms;
my ($output_block) = $after  =~ m{ \A\s* ```text\n (.*?) ```}xms;
ok( defined $script_block, 'a perl block is before the marker' );
ok( defined $output_block, 'a text block is after the marker' );

is( $script_block, slurp($example), 'the perl block equals perl/examples/example.pl' );

my @inc = map {"-I$_"} @INC;
open my $run, '-|', $^X, @inc, $example or croak "run: $!";
my $got = do { local $/ = undef; <$run> };
close $run or croak "example exit status $?";

my @want = split /\n/xms, $output_block;
my @have = split /\n/xms, $got;
for my $i ( 0 .. ( @want > @have ? $#want : $#have ) ) {
    is( $have[$i], $want[$i],
        'output line ' . ( $i + 1 ) . " matches the document: " . ( $want[$i] // '(none)' ) );
}

for my $name (@Math::RiceMath::LinalgSmall::EXPORT_OK) {
    like( $text, qr{ \#\#\# \s `\Q$name\E` }xms, "the document names $name" );
}

done_testing;

1;
