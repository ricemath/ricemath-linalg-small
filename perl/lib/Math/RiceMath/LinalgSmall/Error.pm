package Math::RiceMath::LinalgSmall::Error;

use strict;
use warnings;

use overload
    q{""}    => sub { return $_[0]->{message} },
    fallback => 1;

our $VERSION = '0.0.0';

my @FIELDS = qw(status kind kind_name field reason position message);

for my $name (@FIELDS) {
    my $code = sub { my ($self) = @_; return $self->{$name} };
    no strict 'refs';    ## no critic (TestingAndDebugging::ProhibitNoStrict) -- accessor table
    *{ __PACKAGE__ . q{::} . $name } = $code;
}

sub new {
    my ( $class, %args ) = @_;
    my $self = bless {%args}, $class;
    $self->{message} //= $self->_default_message;
    return $self;
}

sub _default_message {
    my ($self) = @_;
    my $name = $self->{kind_name} // 'error';
    my $text = "linalgsmall $name";
    $text .= " in $self->{field}" if defined $self->{field} && length $self->{field};
    $text .= ": $self->{reason}"  if defined $self->{reason} && length $self->{reason};
    return $text;
}

sub throw {
    my ( $class, %args ) = @_;
    die $class->new(%args);
}

package Math::RiceMath::LinalgSmall::Error::InvalidInput;
use parent -norequire, 'Math::RiceMath::LinalgSmall::Error';

package Math::RiceMath::LinalgSmall::Error::Length;
use parent -norequire, 'Math::RiceMath::LinalgSmall::Error';

package Math::RiceMath::LinalgSmall::Error::Overflow;
use parent -norequire, 'Math::RiceMath::LinalgSmall::Error';

package Math::RiceMath::LinalgSmall::Error::NullPointer;
use parent -norequire, 'Math::RiceMath::LinalgSmall::Error';

package Math::RiceMath::LinalgSmall::Error::Internal;
use parent -norequire, 'Math::RiceMath::LinalgSmall::Error';

package Math::RiceMath::LinalgSmall::Error::LibraryNotFound;
use parent -norequire, 'Math::RiceMath::LinalgSmall::Error';

1;

__END__

=head1 NAME

Math::RiceMath::LinalgSmall::Error - error classes of Math::RiceMath::LinalgSmall

=head1 DESCRIPTION

A function that gets a non-zero C status throws an object of a subclass of this class.
The object stringifies to its message.

=head1 METHODS

=head2 throw

Builds an object from the named fields and dies with it.

=head2 status, kind, kind_name, field, reason, position, message

Read the fields. C<status> and C<kind> hold the C code (1 to 5).
C<field> is the argument name of the C detail, and C<reason> its text.
C<position> is undef: the C detail has no position.

=head1 CLASSES

C<InvalidInput> (1), C<Length> (2), C<Overflow> (3), C<NullPointer> (4), C<Internal> (5),
and C<LibraryNotFound> (the C library file is missing).

=cut
