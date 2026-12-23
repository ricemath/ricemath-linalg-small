package Math::RiceMath::LinalgSmall::FFI;

use strict;
use warnings;
use File::Basename ();
use File::Spec;
use Math::RiceMath::LinalgSmall::Error;

our $VERSION = '0.0.0';

my $LIB_NAME = 'libricemath_linalg_small_capi';
my $PREFIX   = 'Math::RiceMath::LinalgSmall::FFI';
my $ffi;

sub library_paths {
    my $ext   = $^O eq 'darwin' ? 'dylib' : 'so';
    my $root  = File::Spec->catdir( File::Basename::dirname(__FILE__), ( File::Spec->updir ) x 5 );
    my $built = File::Spec->catfile( $root, 'target', 'release', "$LIB_NAME.$ext" );
    return ( $ENV{RICEMATH_LINALG_SMALL_LIB}, $built );
}

sub find_library {
    my ( $env, $built ) = library_paths();
    return $env   if defined $env && length $env && -f $env;
    return $built if -f $built;
    my $env_text = defined $env && length $env ? $env : '(unset)';
    return Math::RiceMath::LinalgSmall::Error::LibraryNotFound->throw(
        kind_name => 'library_not_found',
        reason    => "library not found: RICEMATH_LINALG_SMALL_LIB=$env_text; $built",
    );
}

# Each record is built by record_layout_1 in its own package (it reads its caller).
# Field order and types follow capi/include/ricemath_linalg_small.h.
## no critic (Modules::ProhibitMultiplePackages) -- record_layout_1 reads its caller package
package Math::RiceMath::LinalgSmall::FFI::Integer;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1( $object, uint64 => 'low', sint64 => 'high' );
}

package Math::RiceMath::LinalgSmall::FFI::Rational;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1(
        $object,
        uint64 => 'num_low',
        sint64 => 'num_high',
        uint64 => 'den_low',
        sint64 => 'den_high'
    );
}

package Math::RiceMath::LinalgSmall::FFI::Matrix;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1(
        $object,
        opaque => 'data',
        size_t => 'len',
        size_t => 'rows',
        size_t => 'columns'
    );
}

package Math::RiceMath::LinalgSmall::FFI::Input;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1( $object, opaque => 'data', size_t => 'len' );
}

package Math::RiceMath::LinalgSmall::FFI::Buffer;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1( $object, opaque => 'data', size_t => 'len' );
}

package Math::RiceMath::LinalgSmall::FFI::Integers;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1( $object, opaque => 'data', size_t => 'len' );
}

package Math::RiceMath::LinalgSmall::FFI::Rationals;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1( $object, opaque => 'data', size_t => 'len' );
}

package Math::RiceMath::LinalgSmall::FFI::Detail;

sub layout {
    my ($object) = @_;
    return FFI::Platypus::Record::record_layout_1(
        $object,
        sint32       => 'kind',
        'string(32)' => 'argument',
        'string(96)' => 'reason'
    );
}

package Math::RiceMath::LinalgSmall::FFI;

my @RECORDS = qw(Integer Rational Matrix Input Buffer Integers Rationals Detail);

sub ffi {
    return $ffi if $ffi;
    my $path = find_library();
    require FFI::Platypus;
    require FFI::Platypus::Record;
    my $object = FFI::Platypus->new( api => 2 );
    $object->lib($path);
    for my $name (@RECORDS) {
        my $class = "${PREFIX}::$name";
        $class->can('layout')->($object);
    }
    $ffi = $object;
    return $ffi;
}

sub record_class {
    my ($name) = @_;
    return "${PREFIX}::$name";
}

1;

__END__

=head1 NAME

Math::RiceMath::LinalgSmall::FFI - internal FFI::Platypus plumbing

=head1 DESCRIPTION

Internal. Finds the C library, and builds the FFI::Platypus object and the records
of the C header. The library is the file in C<RICEMATH_LINALG_SMALL_LIB>, else
C<target/release/libricemath_linalg_small_capi.so> (C<.dylib> on macOS) under the
repository root. If neither file exists, it throws
C<Math::RiceMath::LinalgSmall::Error::LibraryNotFound>.

=cut
