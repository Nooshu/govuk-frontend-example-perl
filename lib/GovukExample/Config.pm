package GovukExample::Config;

# Repository paths, the GOV.UK Frontend pin, PORT/HOST and the demos switch.

use v5.34;
use warnings;
use experimental 'signatures';

use Carp qw(croak);
use Exporter 'import';
use Mojo::File qw(path);
use Mojo::JSON qw(decode_json);

our @EXPORT_OK = qw(
  SERVICE_NAME SERVICE_NAME_CY GOVUK_FRONTEND_VERSION MAX_BODY_BYTES DEFAULT_PORT DEFAULT_HOST
  resolve_port resolve_host listen_url demos_enabled_from_env
);

use constant {
    SERVICE_NAME           => 'Apply for a fishing rod licence',
    SERVICE_NAME_CY        => 'Gwneud cais am drwydded bysgota',
    GOVUK_FRONTEND_VERSION => '6.5.1',
    MAX_BODY_BYTES         => 1_000_000,
    DEFAULT_PORT           => 3000,
    DEFAULT_HOST           => '0.0.0.0',
};

# lib/GovukExample/Config.pm -> repository root.
my $DEFAULT_ROOT = path(__FILE__)->realpath->dirname->dirname->dirname;

# Build the configuration. `root` defaults to this checkout; `env` defaults to %ENV.
sub new ( $class, %args ) {
    my $root = path( $args{root} // $DEFAULT_ROOT )->to_abs;
    my $env  = $args{env} // \%ENV;
    my $govuk_root = $root->child( 'node_modules', 'govuk-frontend', 'dist', 'govuk' );
    return bless {
        root             => $root,
        govuk_package    => $root->child( 'node_modules', 'govuk-frontend', 'package.json' ),
        govuk_root       => $govuk_root,
        components_root  => $govuk_root->child('components'),
        frontend_assets  => $govuk_root->child('assets'),
        stylesheet       => $root->child( 'dist', 'stylesheets', 'application.css' ),
        policy_file      => $root->child( 'baseline', 'policy.json' ),
        frontend_version => GOVUK_FRONTEND_VERSION,
        port             => resolve_port($env),
        host             => resolve_host($env),
        demos_enabled    => demos_enabled_from_env($env),
    }, $class;
}

sub root             ($self) { $self->{root} }
sub govuk_root       ($self) { $self->{govuk_root} }
sub components_root  ($self) { $self->{components_root} }
sub frontend_assets  ($self) { $self->{frontend_assets} }
sub stylesheet       ($self) { $self->{stylesheet} }
sub policy_file      ($self) { $self->{policy_file} }
sub frontend_version ($self) { $self->{frontend_version} }
sub port             ($self) { $self->{port} }
sub host             ($self) { $self->{host} }
sub demos_enabled    ($self) { $self->{demos_enabled} }
sub listen           ($self) { listen_url( $self->{host}, $self->{port} ) }

# The govuk-frontend version installed in node_modules, or undef when it is not installed.
sub installed_frontend_version ($self) {
    my $file = $self->{govuk_package};
    return undef unless -f $file;
    my $meta = eval { decode_json( $file->slurp ) };
    return ref $meta eq 'HASH' ? $meta->{version} : undef;
}

# PORT from the environment; DEFAULT_PORT when unset or empty. A typo fails loudly.
sub resolve_port ($env) {
    my $raw = $env->{PORT} // '';
    return DEFAULT_PORT if $raw eq '';
    croak "config: invalid PORT: $raw" unless $raw =~ /\A[0-9]{1,5}\z/ && $raw <= 65535;
    return 0 + $raw;
}

# HOST from the environment; 0.0.0.0 (the IPv4 wildcard) when unset or empty.
sub resolve_host ($env) {
    my $host = $env->{HOST} // '';
    return $host eq '' ? DEFAULT_HOST : $host;
}

# Mojo::Server::Daemon listen URL. IPv6 literals need brackets; everything else stays IPv4.
sub listen_url ( $host, $port ) {
    return $host =~ /:/ ? "http://[$host]:$port" : "http://$host:$port";
}

# DEMOS_ENABLED true/1/yes forces on, false/0/no forces off; otherwise off in production.
sub demos_enabled_from_env ($env) {
    my $flag = $env->{DEMOS_ENABLED} // q{};
    return 1 if $flag eq 'true'  || $flag eq '1' || $flag eq 'yes';
    return 0 if $flag eq 'false' || $flag eq '0' || $flag eq 'no';
    return ( $env->{NODE_ENV} // '' ) eq 'production' ? 0 : 1;
}

1;
