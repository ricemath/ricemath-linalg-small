use strict;
use warnings;
use Test2::V0;
use File::Find ();
use File::Spec;
use FindBin ();

my $root = File::Spec->catdir( $FindBin::Bin, File::Spec->updir );

my @listed;
open my $mh, '<', File::Spec->catfile( $root, 'MANIFEST' ) or die "MANIFEST: $!";
while ( my $line = <$mh> ) {
    chomp $line;
    next if $line eq q{};
    push @listed, $line;
}
close $mh or die "MANIFEST: $!";

my @files;
File::Find::find(
    {
        no_chdir => 1,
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
open my $ch, '<', $cargo or die "Cargo.toml: $!";
my $version;
while ( my $line = <$ch> ) {
    if ( $line =~ m{\A version \s* = \s* "([^"]+)"}xms ) { $version = $1; last }
}
close $ch or die "Cargo.toml: $!";

require_ok('Math::RiceMath::LinalgSmall');
is( $Math::RiceMath::LinalgSmall::VERSION, $version, 'VERSION equals Cargo.toml version' );

done_testing;
