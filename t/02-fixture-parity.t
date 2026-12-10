use v5.34;
use warnings;

# Every official fixture in the pinned GOV.UK Frontend release must render byte for byte.

use FindBin qw($Bin);
use lib "$Bin/../lib", "$Bin/../local/lib/perl5";

use Test::More;

use Govuk::Fixtures qw(fixture_components load_fixtures);
use Govuk::Render qw(Render);
use GovukExample::Config;

my $components_root = GovukExample::Config->new->components_root;
plan skip_all => "GOV.UK Frontend is not installed at $components_root; run `npm ci`"
  unless -d $components_root;

my @names = fixture_components("$components_root");
ok( scalar @names, 'the pinned release ships components with fixtures' );

my $total = 0;
for my $name (@names) {
    my $set = load_fixtures( "$components_root", $name );
    for my $fixture ( @{ $set->fixtures } ) {
        $total++;
        my $rendered = eval { Render( $name, $fixture->options ) } // "render failed: $@";
        is( $rendered, $fixture->html, sprintf '%s: %s', $name, $fixture->name );
    }
}

cmp_ok( $total, '>=', 716, "checked $total fixtures" );

done_testing;
