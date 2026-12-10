package GovukExample::Baseline;

# baseline/policy.json: OWASP security headers, cache policy per response kind, CSP, and
# Set-Cookie defaults.

use v5.34;
use warnings;
use experimental 'signatures';

use Carp qw(croak);
use Digest::SHA qw(sha256_base64);
use Exporter 'import';
use Mojo::File qw(path);

use Govuk::Params qw(parse_json_value is_params is_bool is_number bool_value is_undefined);

our @EXPORT_OK = qw(
  KIND_DOCUMENT KIND_SENSITIVE_DOCUMENT KIND_FINGERPRINTED_ASSET KIND_STATIC_ASSET
  KIND_DOWNLOAD KIND_SENSITIVE_DOWNLOAD
  is_document strong_etag
);

use constant {
    KIND_DOCUMENT            => 'document',
    KIND_SENSITIVE_DOCUMENT  => 'sensitive-document',
    KIND_FINGERPRINTED_ASSET => 'fingerprinted-asset',
    KIND_STATIC_ASSET        => 'static-asset',
    KIND_DOWNLOAD            => 'download',
    KIND_SENSITIVE_DOWNLOAD  => 'sensitive-download',
};

my %PRELOAD_AS = map { $_ => 1 } qw(style script font image fetch);

sub is_document ($kind) {
    return ( $kind eq KIND_DOCUMENT || $kind eq KIND_SENSITIVE_DOCUMENT ) ? 1 : 0;
}

# A strong validator: base64url SHA-256 of the body bytes, quoted.
sub strong_etag ($bytes) {
    ( my $digest = sha256_base64($bytes) ) =~ tr{+/}{-_};
    return qq{"$digest"};
}

sub load ( $class, $file ) {
    my $raw = eval { path($file)->slurp('UTF-8') }
      // croak "baseline: reading $file: " . ( $@ || 'unknown error' );
    return $class->parse($raw);
}

# Parse policy JSON, failing when a field the server depends on is missing so a truncated or
# mis-synced policy.json is reported at start-up.
sub parse ( $class, $raw ) {
    my $document = eval { parse_json_value($raw) };
    croak "baseline: parsing policy: $@" if $@;
    croak 'baseline: policy must be a JSON object' unless is_params($document);

    my $policy = _plain($document);
    croak 'baseline: policy has no jsEnabledSnippet'    unless length( $policy->{jsEnabledSnippet} // '' );
    croak 'baseline: policy has no jsEnabledScriptHash' unless length( $policy->{jsEnabledScriptHash} // '' );
    croak 'baseline: policy has no cacheControl'        unless %{ $policy->{cacheControl} // {} };

    # Directives keep their policy.json order: the header is one ordered string.
    my $directives = $document->get('csp');
    $directives = is_params($directives) ? $directives->get('directives') : undef;
    croak 'baseline: policy has no csp.directives' unless is_params($directives) && $directives->len;
    my @csp = map { [ $_->[0], _plain( $_->[1] ) // [] ] } $directives->items;

    return bless { %$policy, _csp => \@csp }, $class;
}

# Params / Bool / Number -> plain Perl data.
sub _plain ($value) {
    return undef if !defined $value || is_undefined($value);
    return { map { $_->[0] => _plain( $_->[1] ) } $value->items } if is_params($value);
    return [ map { _plain($_) } @$value ] if ref $value eq 'ARRAY';
    return bool_value($value) if is_bool($value);
    return 0 + $$value if is_number($value);
    return $value;
}

sub js_enabled_snippet ($self) { $self->{jsEnabledSnippet} }

sub content_security_policy ($self) {
    my @parts;
    for my $directive ( @{ $self->{_csp} } ) {
        my ( $name, $sources ) = @$directive;
        my @sources = @$sources;
        push @sources, "'$self->{jsEnabledScriptHash}'" if $name eq 'script-src';
        push @parts, @sources ? join( ' ', $name, @sources ) : $name;
    }
    return join '; ', @parts;
}

sub permissions_policy ($self) {
    return join ', ', map { "$_=()" } @{ $self->{permissionsPolicy} // [] };
}

sub strict_transport_security ($self) {
    my $hsts  = $self->{hsts} // {};
    my $value = 'max-age=' . ( $hsts->{maxAge} // 0 );
    $value .= '; includeSubDomains' if $hsts->{includeSubDomains};
    return $value;
}

# Link header value for same-origin preload hints.
sub preload_link_header ( $self, $links ) {
    croak 'baseline: preload links must not be empty' unless @$links;
    my @formatted;
    for my $link (@$links) {
        my $href = $link->{href} // '';
        croak "baseline: preload href must be a same-origin path: $href"
          unless $href =~ m{\A/(?!/)} && $href !~ /[ \t"<>]/;
        croak "baseline: unsupported preload as: $link->{as}" unless $PRELOAD_AS{ $link->{as} // '' };
        my @parts = ( "<$href>", 'rel=preload', "as=$link->{as}" );
        if ( my $type = $link->{type} ) {
            croak "baseline: invalid preload type: $type" unless $type =~ m{\A[\w.+-]+/[\w.+-]+\z};
            push @parts, qq{type="$type"};
        }
        push @parts, 'crossorigin' if $link->{as} eq 'font';
        push @formatted, join '; ', @parts;
    }
    return join ', ', @formatted;
}

sub _content_type ( $self, $kind, $override ) {
    my $chosen = $override // $self->{contentTypes}{$kind} // '';
    return '' if $chosen eq '';
    croak "baseline: invalid Content-Type: $chosen" if $chosen =~ /[\r\n]/;
    return $chosen if $chosen =~ /charset=/i;
    return "$chosen; charset=utf-8" if $chosen =~ m{\Atext/}i || $chosen =~ /json|xml|javascript/i;
    return $chosen;
}

# Write the baseline headers for one response onto a Mojo::Headers object.
#
# Options: kind (required), secure, sets_cookie, content_type, preload => [ { href, as, type } ].
# Banned headers are removed first, so a Server banner cannot survive. Documents also get the
# frame, cross-origin, permissions and content security policies.
sub apply_headers ( $self, $headers, %options ) {
    my $kind          = $options{kind} // '';
    my $cache_control = $self->{cacheControl}{$kind}
      // croak "baseline: unknown response kind: $kind";
    my $document = is_document($kind);
    croak "baseline: Set-Cookie belongs on HTML documents, not on $kind"
      if $options{sets_cookie} && !$document;

    $headers->remove($_) for @{ $self->{remove} // [] };

    my $content_type = $self->_content_type( $kind, $options{content_type} );
    $headers->content_type($content_type) if $content_type ne '';

    $cache_control = 'private, no-cache' if $options{sets_cookie} && $kind eq KIND_DOCUMENT;
    $headers->cache_control($cache_control);

    my $all = $self->{headers}{all} // {};
    $headers->header( $_ => $all->{$_} ) for sort keys %$all;
    if ($document) {
        my $extra = $self->{headers}{document} // {};
        $headers->header( $_ => $extra->{$_} ) for sort keys %$extra;
        $headers->header( 'Permissions-Policy'      => $self->permissions_policy );
        $headers->header( 'Content-Security-Policy' => $self->content_security_policy );
    }
    $headers->header( 'Strict-Transport-Security' => $self->strict_transport_security )
      if $options{secure};
    $headers->vary('Accept-Encoding');
    $headers->link( $self->preload_link_header( $options{preload} ) )
      if $options{preload} && @{ $options{preload} };
    return $headers;
}

my %SAME_SITE = map { $_ => 1 } qw(Lax Strict None);

# A Set-Cookie header value built from the policy defaults, in the attribute order Go's
# net/http writes. Cookies browsers would silently drop are errors instead.
#
# Options: same_site, secure, http_only, path, max_age, host_prefix.
sub set_cookie ( $self, $name, $value, %options ) {
    my $defaults  = $self->{cookie} // {};
    my $same_site = $options{same_site} // $defaults->{sameSite} // 'Lax';
    my $secure    = $options{secure} // $defaults->{secure} // 1;
    my $http_only = $options{http_only} // $defaults->{httpOnly} // 1;
    my $path      = $options{path} // $defaults->{path} // '/';
    my $max_age   = $options{max_age};

    croak "baseline: invalid SameSite: $same_site" unless $SAME_SITE{$same_site};
    croak 'baseline: SameSite=None requires Secure' if $same_site eq 'None' && !$secure;
    croak "baseline: cookie Path must start with /, got $path" unless $path =~ m{\A/};
    croak "baseline: invalid cookie name: $name" unless $name =~ /\A[!#\$%&'*+\-.^_`|~0-9A-Za-z]+\z/;
    croak 'baseline: invalid cookie value' unless $value =~ /\A[\x21\x23-\x2B\x2D-\x3A\x3C-\x5B\x5D-\x7E]*\z/;

    my $host_prefixed = $name =~ /\A__Host-/;
    croak 'baseline: HostPrefix requires a __Host- cookie name' if $options{host_prefix} && !$host_prefixed;
    croak 'baseline: __Host- cookies require Secure'            if $host_prefixed && !$secure;
    croak 'baseline: __Host- cookies require Path=/'            if $host_prefixed && $path ne '/';
    croak 'baseline: Max-Age must not be negative'              if defined $max_age && $max_age < 0;

    my @parts = ( "$name=$value", "Path=$path" );
    push @parts, "Max-Age=$max_age" if defined $max_age && $max_age > 0;
    push @parts, 'HttpOnly'         if $http_only;
    push @parts, 'Secure'           if $secure;
    push @parts, "SameSite=$same_site";
    return join '; ', @parts;
}

1;
