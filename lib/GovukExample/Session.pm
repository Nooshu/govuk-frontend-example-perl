package GovukExample::Session;

# In-memory session store, session cookie names and the confirmation reference.
#
# A session is a plain hash:
#   id            - session id and cookie value (32 hex characters)
#   csrf          - token every form must post back as "csrf"
#   application   - answers so far (see GovukExample::Service)
#   cookie_choice - saved analytics decision: 'accept', 'reject' or ''
#   cookie_banner - decision to confirm in the banner, or ''
#   errors        - { path, items } waiting to be shown once, or undef
#   notice        - { path, text } waiting to be shown once, or undef
#
# Sessions live in this process only, so run a single Mojo::Server::Daemon process; a
# preforking server (hypnotoad) would give each worker its own store.

use v5.34;
use warnings;
use experimental 'signatures';

use Crypt::URandom qw(urandom);
use Exporter 'import';

use GovukExample::Service qw(new_application);

our @EXPORT_OK = qw(
  COOKIE_NAME HOST_COOKIE_NAME MAX_AGE CHOICE_ACCEPT CHOICE_REJECT
  new_session reference_for
);

use constant {
    # Over HTTPS the __Host- prefix locks the cookie to this exact origin. Plain HTTP cannot use
    # that prefix, which is why local development falls back to rod_session.
    COOKIE_NAME      => 'rod_session',
    HOST_COOKIE_NAME => '__Host-session',
    MAX_AGE          => 4 * 60 * 60,
    CHOICE_ACCEPT    => 'accept',
    CHOICE_REJECT    => 'reject',
};

my $ID_PATTERN = qr/\A[0-9a-f]{32}\z/;

sub _random_hex ($bytes) { return unpack 'H*', urandom($bytes) }

# A fresh session with a new id, CSRF token and empty application. Not stored until saved.
sub new_session () {
    return {
        id            => _random_hex(16),
        csrf          => _random_hex(16),
        application   => new_application(),
        cookie_choice => '',
        cookie_banner => '',
        errors        => undef,
        notice        => undef,
    };
}

# `now` is a code ref returning epoch seconds, so tests can move the clock.
sub new ( $class, %args ) {
    return bless {
        sessions => {},
        expires  => {},
        max_age  => $args{max_age} // MAX_AGE,
        now      => $args{now} // sub { time },
    }, $class;
}

sub create ($self) {
    $self->_sweep;
    my $session = new_session();
    $self->save($session);
    return $session;
}

# The stored session for id, or undef when it is unknown, malformed or expired.
sub get ( $self, $id ) {
    return undef unless defined $id && $id =~ $ID_PATTERN;
    my $expires = $self->{expires}{$id} // return undef;
    if ( $expires <= $self->{now}->() ) {
        $self->_forget($id);
        return undef;
    }
    return $self->{sessions}{$id};
}

# Store a session under its id; each save extends its life to match the cookie Max-Age.
sub save ( $self, $session ) {
    $self->{sessions}{ $session->{id} } = $session;
    $self->{expires}{ $session->{id} }  = $self->{now}->() + $self->{max_age};
    return;
}

sub count ($self) { return scalar keys %{ $self->{sessions} } }

sub _forget ( $self, $id ) {
    delete $self->{sessions}{$id};
    delete $self->{expires}{$id};
    return;
}

sub _sweep ($self) {
    my $now = $self->{now}->();
    for my $id ( keys %{ $self->{expires} } ) {
        $self->_forget($id) if $self->{expires}{$id} <= $now;
    }
    return;
}

# "FR" plus eight digits derived from the session id, so one application always quotes the
# same reference.
sub reference_for ($session_id) {
    my $prefix = substr( $session_id // '', 0, 8 );
    my $value  = $prefix =~ /\A[0-9a-fA-F]+\z/ ? hex $prefix : 0;
    my $digits = sprintf '%08d', $value;
    return 'FR' . substr( $digits, -8 );
}

1;
