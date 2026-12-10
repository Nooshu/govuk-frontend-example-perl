package GovukExample::Compress;

# Brotli-first response compression with a Gzip fallback.
#
# Brotli is the standard in baseline/policy.json. It is used when IO::Compress::Brotli is
# installed and the client advertises br; otherwise Gzip, which ships with Perl.

use v5.34;
use warnings;
use experimental 'signatures';

use Exporter 'import';
use IO::Compress::Gzip qw(gzip);

our @EXPORT_OK = qw(compress compressible brotli_available);

my $HAS_BROTLI = eval { require IO::Compress::Brotli; 1 } ? 1 : 0;

sub brotli_available () { return $HAS_BROTLI }

# Images, fonts and other already-compressed formats are left alone.
sub compressible ($content_type) {
    return ( $content_type // '' ) =~ m{\A(?:text/|application/(?:javascript|json)|image/svg\+xml)} ? 1 : 0;
}

sub _accepted ($header) {
    my %found;
    for my $part ( split /,/, lc( $header // '' ) ) {
        ( my $token = $part ) =~ s/;.*//s;
        $token =~ s/\A\s+|\s+\z//g;
        $found{$token} = 1 if length $token;
    }
    return \%found;
}

# Encode a body (bytes) for the client. Returns (bytes, coding); coding is '' when the body was
# left alone, in which case no Content-Encoding should be sent.
sub compress ( $body, $accept_encoding, $content_type ) {
    return ( $body, '' ) if !length($body) || !compressible($content_type);
    my $accepted = _accepted($accept_encoding);
    if ( $HAS_BROTLI && $accepted->{br} ) {
        my $encoded = eval { IO::Compress::Brotli::bro($body) };
        return ( $encoded, 'br' ) if defined $encoded;
    }
    if ( $accepted->{gzip} ) {
        my $encoded;
        return ( $encoded, 'gzip' ) if gzip( \$body => \$encoded, Minimal => 1 );
    }
    return ( $body, '' );
}

1;
