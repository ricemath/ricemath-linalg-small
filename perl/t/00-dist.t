package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Find ();
use File::Spec;
use FindBin ();

my $root = File::Spec->catdir( $FindBin::Bin, File::Spec->updir );

my @listed;
open my $mh, '<', File::Spec->catfile( $root, 'MANIFEST' ) or croak "MANIFEST: $!";
while ( my $line = <$mh> ) {
    chomp $line;
    next if $line eq q{};
    push @listed, $line;
}
close $mh or croak "MANIFEST: $!";

my @files;
File::Find::find(
    {   no_chdir => 1,
        wanted   => sub {
            return if -d $File::Find::name;
            my $rel = File::Spec->abs2rel( $File::Find::name, $root );
            push @files, $rel;
        },
    },
    $root,
);

is( [ sort @files ], [ sort @listed ], 'MANIFEST lists exactly the files of perl/' );
ok( -f File::Spec->catfile( $root, $_ ), "listed file exists: $_" ) for @listed;

my $cargo = File::Spec->catfile( $root, File::Spec->updir, 'Cargo.toml' );
open my $ch, '<', $cargo or croak "Cargo.toml: $!";
my $version;
while ( my $line = <$ch> ) {
    if ( $line =~ m{\A version \s* = \s* "([^"]+)"}xms ) { $version = $1; last }
}
close $ch or croak "Cargo.toml: $!";

ok( lives { require Math::RiceMath::LinalgSmall }, 'module loads' );
is( $Math::RiceMath::LinalgSmall::VERSION, $version, 'VERSION equals Cargo.toml version' );

done_testing;

1;
