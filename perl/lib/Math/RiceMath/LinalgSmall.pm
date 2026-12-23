package Math::RiceMath::LinalgSmall;

use strict;
use warnings;

our $VERSION   = '0.0.0';
our @EXPORT_OK = ();

1;

__END__

=head1 NAME

Math::RiceMath::LinalgSmall - exact linear algebra for small integer matrices

=head1 SYNOPSIS

    use Math::RiceMath::LinalgSmall;
    print "version $Math::RiceMath::LinalgSmall::VERSION\n";

=head1 DESCRIPTION

This module binds the C library of ricemath-linalg-small with L<FFI::Platypus>.
This version exports no function. Later versions add the functions.

=head1 LICENSE

MIT OR Apache-2.0

=cut
