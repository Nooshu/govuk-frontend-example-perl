package GovukExample::Assets;

# The compiled stylesheet, GOV.UK Frontend's script, the module that calls initAll(), and the
# fonts and images under /assets/.
#
# The stylesheet, script and app module are read once and published at URLs containing the first
# 10 hex characters of their SHA-256, which is what lets them be cached immutably: the URL
# changes as soon as the content does.

use v5.34;
use warnings;
use experimental 'signatures';

use Cwd qw(realpath);
use Digest::SHA qw(sha256_hex);
use Mojo::File qw(path);

use GovukExample::Baseline qw(KIND_FINGERPRINTED_ASSET KIND_STATIC_ASSET);

# Served from dist/govuk rather than dist/govuk/assets.
my %ROOT_FILES = ( 'govuk-frontend.min.js' => 1 );

my %CONTENT_TYPES = (
    '.css'   => 'text/css; charset=utf-8',
    '.js'    => 'text/javascript; charset=utf-8',
    '.mjs'   => 'text/javascript; charset=utf-8',
    '.woff2' => 'font/woff2',
    '.woff'  => 'font/woff',
    '.svg'   => 'image/svg+xml',
    '.png'   => 'image/png',
    '.ico'   => 'image/x-icon',
    '.json'  => 'application/json; charset=utf-8',
    '.gif'   => 'image/gif',
    '.jpg'   => 'image/jpeg',
    '.jpeg'  => 'image/jpeg',
);

my $HASHED_FONT = qr/-[a-f0-9]{8,}-/;
my $FONT_URL    = qr{url\(\s*["']?(/assets/fonts/[^"')\s]+\.woff2)["']?\s*\)};

sub fingerprint ($bytes) { return substr sha256_hex($bytes), 0, 10 }

# A missing stylesheet or script does not stop start-up: it is recorded in missing() so the
# caller can warn, and an empty file is published in its place.
sub new ( $class, %args ) {
    my $govuk_root     = path( $args{govuk_root} );
    my $script_path    = $govuk_root->child('govuk-frontend.min.js');
    my $stylesheet     = path( $args{stylesheet} );
    my @missing;

    my $css    = _read( $stylesheet,  \@missing, 'run `npm run build:styles`' );
    my $script = _read( $script_path, \@missing, 'run `npm ci`' );

    my $css_href    = '/assets/application.' . fingerprint($css) . '.css';
    my $script_href = '/assets/govuk-frontend.' . fingerprint($script) . '.min.js';
    my $app         = "import { initAll } from '$script_href';\n\ninitAll();\n";

    return bless {
        govuk_root      => $govuk_root,
        frontend_assets => path( $args{frontend_assets} ),
        missing         => \@missing,
        css_href        => $css_href,
        script_href     => $script_href,
        app_href        => '/assets/app.' . fingerprint($app) . '.mjs',
        fixed           => {
            $css_href    => { body => $css,    content_type => 'text/css; charset=utf-8' },
            $script_href => { body => $script, content_type => 'text/javascript; charset=utf-8' },
        },
        app      => $app,
        preloads => [ font_preloads($css) ],
    }, $class;
}

sub _read ( $file, $missing, $hint ) {
    return $file->slurp if -f $file;
    push @$missing, "missing $file, $hint";
    return '';
}

sub missing         ($self) { @{ $self->{missing} } }
sub stylesheet_href ($self) { $self->{css_href} }
sub script_href     ($self) { $self->{script_href} }
sub app_module_href ($self) { $self->{app_href} }
sub preloads        ($self) { [ map { +{%$_} } @{ $self->{preloads} } ] }

# Map an /assets/... URL path to { body | file, content_type, kind }, or undef.
#
# Anything outside the Frontend package, any unknown extension, and anything that is not a
# regular file is refused, so the route cannot read arbitrary paths from the host.
sub resolve ( $self, $url_path ) {
    return undef unless defined $url_path && $url_path =~ m{\A/assets/(.+)\z}s;
    my $requested = $1;

    if ( my $fixed = $self->{fixed}{$url_path} ) {
        return { %$fixed, kind => KIND_FINGERPRINTED_ASSET };
    }
    if ( $url_path eq $self->{app_href} ) {
        return {
            body         => $self->{app},
            content_type => 'text/javascript; charset=utf-8',
            kind         => KIND_FINGERPRINTED_ASSET,
        };
    }

    return undef if $requested =~ /[\0\\]/;
    my @segments = split m{/}, $requested, -1;
    return undef if grep { $_ eq '' || $_ eq '.' || $_ eq '..' } @segments;

    my ($extension) = $requested =~ /(\.[^.\/]+)\z/;
    my $content_type = $CONTENT_TYPES{ lc( $extension // '' ) } // return undef;

    my $root   = $ROOT_FILES{$requested} ? $self->{govuk_root} : $self->{frontend_assets};
    my $target = $root->child(@segments);
    return undef unless -f $target && _inside( $root, $target );

    my $kind = $requested =~ m{\Afonts/} && $requested =~ $HASHED_FONT ? KIND_FINGERPRINTED_ASSET : KIND_STATIC_ASSET;
    return { file => "$target", content_type => $content_type, kind => $kind };
}

# Symlinks must not lead outside the root.
sub _inside ( $root, $target ) {
    my $real_root   = realpath("$root")   // return 0;
    my $real_target = realpath("$target") // return 0;
    return index( $real_target, "$real_root/" ) == 0 ? 1 : 0;
}

# The woff2 files the stylesheet references, so the browser can fetch them before it has
# finished parsing the CSS.
sub font_preloads ($css) {
    my ( %seen, @links );
    while ( $css =~ /$FONT_URL/g ) {
        my $href = $1;
        next if $seen{$href}++;
        push @links, { href => $href, as => 'font', type => 'font/woff2' };
    }
    return @links;
}

1;
