package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Copy ();
use File::Find ();
use File::Path qw(make_path);
use File::Spec;
use File::Temp qw(tempdir);
use FindBin    ();
use Cwd        ();

my ($make) = grep { -x File::Spec->catfile( $_, 'make' ) } File::Spec->path;
skip_all('make is not installed') if !defined $make;

my $root = Cwd::abs_path( File::Spec->catdir( $FindBin::Bin, File::Spec->updir ) );
my $temp = tempdir( CLEANUP => 1, TMPDIR => 1 );
my $copy = File::Spec->catdir( $temp, 'perl' );

File::Find::find(
    {   no_chdir => 1,
        wanted   => sub {
            my $rel = File::Spec->abs2rel( $File::Find::name, $root );
            my $to  = File::Spec->catfile( $copy, $rel );
            if ( -d $File::Find::name ) { make_path($to); return }
            File::Copy::copy( $File::Find::name, $to ) or croak "copy $rel: $!";
        },
    },
    $root,
);

my $start = Cwd::getcwd();
chdir $copy or croak "chdir: $!";
my $perl = $^X;
is( system( $perl,  'Makefile.PL' ), 0, 'perl Makefile.PL works' );
is( system( 'make', 'distcheck' ),   0, 'make distcheck works' );
is( system( 'make', 'dist' ),        0, 'make dist works' );
my @tarballs = glob 'Math-RiceMath-LinalgSmall-*.tar.gz';
is( scalar @tarballs, 1, 'make dist made one tarball' );
chdir $start or croak "chdir: $!";

done_testing;

1;
