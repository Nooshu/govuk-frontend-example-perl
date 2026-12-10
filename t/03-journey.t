use v5.34;
use warnings;
use utf8;
use experimental 'signatures';

# The fishing rod licence journey end to end, plus the routes, headers and session rules every
# language line of this example shares.

use FindBin qw($Bin);
use lib "$Bin/../lib", "$Bin/../local/lib/perl5";

use Test::More;
use Test::Mojo;
use Time::Local qw(timegm);

use GovukExample;
use GovukExample::Service qw(:all);

$ENV{MOJO_LOG_LEVEL} = 'fatal';

# 15 June 2026, midday UTC.
my $NOW = timegm( 0, 0, 12, 15, 5, 2026 );

sub app_tester (%attrs) {
    return Test::Mojo->new( GovukExample->new( now => sub {$NOW}, demos_enabled => 1, %attrs ) );
}

sub csrf ($t) { return $t->tx->res->dom->at('input[name=csrf]')->attr('value') }

# Like text_like, but over the text of every descendant.
sub all_text_like ( $t, $selector, $pattern ) {
    my $element = $t->tx->res->dom->at($selector);
    like( $element ? $element->all_text : '', $pattern, "$selector contains $pattern" );
    return $t;
}

sub location_is ( $t, $expected, $name = undef ) {
    is( $t->tx->res->headers->location, $expected, $name // "redirects to $expected" );
}

subtest 'validation messages' => sub {
    my $first = sub (@errors) { @errors ? $errors[0]{text} : '' };

    is( $first->( validate_name('') ),         'Enter your full name' );
    is( $first->( validate_name(' A ') ),      'Enter your full name' );
    is( $first->( validate_name( 'x' x 101 ) ), 'Full name must be 100 characters or fewer' );
    is( $first->( validate_name('Ada Lovelace') ), '' );

    is( $first->( validate_date_of_birth( '', '3', '1980', $NOW ) ),    'Enter your date of birth' );
    is( $first->( validate_date_of_birth( '31', '2', '1990', $NOW ) ),  'Enter a real date of birth' );
    is( $first->( validate_date_of_birth( 'a', '2', '1990', $NOW ) ),   'Enter a real date of birth' );
    is( $first->( validate_date_of_birth( '1', '1', '2027', $NOW ) ),   'Date of birth must be in the past' );
    is( $first->( validate_date_of_birth( '1', '1', '2020', $NOW ) ),   'You must be at least 13 to use this example' );
    is( $first->( validate_date_of_birth( '16', '6', '2013', $NOW ) ),  'You must be at least 13 to use this example' );
    is( $first->( validate_date_of_birth( '15', '6', '2013', $NOW ) ),  '', '13 today is old enough' );
    is( $first->( validate_date_of_birth( '29', '2', '2000', $NOW ) ),  '', 'leap day' );
    is( $first->( validate_date_of_birth( '31', '3', '1980', $NOW ) ),  '' );

    is( $first->( validate_email('nope') ),            'Enter an email address in the correct format, like name@example.com' );
    is( $first->( validate_email("a\@b.com\n") ),      '', 'surrounding whitespace is trimmed' );
    is( $first->( validate_email('a b@example.com') ), 'Enter an email address in the correct format, like name@example.com' );
    is( $first->( validate_email('name@example.com') ), '' );

    is( $first->( validate_country('France') ),       'Select where you will fish' );
    is( $first->( validate_country('Wales') ),        '' );
    is( $first->( validate_licence_length('2-days') ), 'Select how long you need the licence for' );
    is( $first->( validate_licence_length('8-days') ), '' );
    is( $first->( validate_cookie_choice('maybe') ),  'Select yes if you want to accept analytics cookies' );
    is( $first->( validate_cookie_choice('no') ),     '' );
};

subtest 'saving answers never changes the original application' => sub {
    my $empty = new_application();
    my $named = save_name( $empty, '  Ada  ', 1 );
    is( $named->{full_name}, 'Ada', 'answer is trimmed' );
    is_deeply( $named->{completed}, ['name'], 'step completed' );
    is_deeply( $empty->{completed}, [], 'original untouched' );
    is_deeply( save_name( $named, '', 0 )->{completed}, [], 'invalid answer un-completes the step' );
    is_deeply( save_name( $named, 'Ada', 1 )->{completed}, ['name'], 'no duplicate step' );
};

subtest 'health, robots and unknown routes' => sub {
    my $t = app_tester();
    $t->get_ok('/health')->status_is(200)->content_is('ok')
      ->content_type_is('text/plain; charset=utf-8')->header_is( Server => undef );
    $t->get_ok('/robots.txt')->status_is(200)->content_is("User-agent: *\nDisallow: /\n");
    $t->get_ok('/no-such-page')->status_is(404)->text_is( h1 => 'Page not found' );
    $t->post_ok('/no-such-page')->status_is(404);
    $t->put_ok('/fees')->status_is(405)->content_is('Method not allowed');
    $t->get_ok('/fees/')->status_is(303);
    location_is( $t, '/fees' );
};

subtest 'start page, layout chrome and document headers' => sub {
    my $t = app_tester();
    $t->get_ok('/')->status_is(200)
      ->text_is( title => 'Apply for a fishing rod licence – GOV.UK' )
      ->element_exists('a.govuk-skip-link[href="#main-content"]')
      ->element_exists('header .govuk-header')
      ->element_exists('.govuk-service-navigation nav.govuk-language-navigation')
      ->text_like( '.govuk-phase-banner .govuk-tag' => qr/Example/ )
      ->element_exists('.govuk-notification-banner.app-demo-banner')
      ->element_exists('form[action="/cookie-choices"] .govuk-cookie-banner')
      ->element_exists('.govuk-feedback, footer .govuk-footer')
      ->element_exists('a[href="/components"]')
      ->header_is( 'Cache-Control'   => 'private, no-cache' )
      ->header_is( 'X-Frame-Options' => 'DENY' )
      ->header_is( 'X-Robots-Tag'    => 'noindex, nofollow' )
      ->header_like( 'Content-Security-Policy' => qr/script-src 'self' 'sha256-/ )
      ->header_like( 'Set-Cookie' => qr/\Arod_session=[0-9a-f]{32}; Path=\/; Max-Age=14400; HttpOnly; SameSite=Lax\z/ )
      ->header_is( Server => undef );

    my $dom = $t->tx->res->dom;
    like( $dom->at('link[rel=stylesheet]')->attr('href'), qr{\A/assets/application\.[0-9a-f]{10}\.css\z} );
    like( $dom->at('script[type=module]')->attr('src'), qr{\A/assets/app\.[0-9a-f]{10}\.mjs\z} );

    my $etag = $t->tx->res->headers->etag;
    $t->get_ok( '/' => { 'If-None-Match' => $etag } )->status_is(304);

    $t->get_ok('/cy')->status_is(200)->element_exists('html[lang=cy]')
      ->text_is( h1 => 'Gwneud cais am drwydded bysgota' );

    $t->get_ok( '/' => { 'X-Forwarded-Proto' => 'https' } )
      ->header_like( 'Set-Cookie' => qr/\A__Host-session=[0-9a-f]{32}; Path=\/; Max-Age=14400; HttpOnly; Secure; SameSite=Lax\z/ )
      ->header_like( 'Strict-Transport-Security' => qr/max-age=63072000; includeSubDomains/ );

    $t->get_ok( '/about' => { 'Accept-Encoding' => 'gzip' } )->status_is(200)
      ->text_like( 'main p.govuk-body' => qr/This Perl example/ );
};

subtest 'forms need a CSRF token' => sub {
    my $t = app_tester();
    $t->get_ok('/name');
    $t->post_ok( '/name' => form => { 'full-name' => 'Ada' } )->status_is(403)
      ->text_is( h1 => 'Sorry, your session has expired' );
    $t->post_ok( '/name' => form => { 'full-name' => 'Ada', csrf => 'wrong' } )->status_is(403);
};

subtest 'the full journey' => sub {
    my $t = app_tester();

    $t->get_ok('/check-answers')->status_is(303);
    location_is( $t, '/licence-length', 'check answers needs every answer' );
    $t->get_ok('/confirmation')->status_is(303);
    location_is( $t, '/', 'nothing to confirm yet' );

    $t->get_ok('/licence-length')->status_is(200)->header_is( 'Cache-Control' => 'no-store' )
      ->header_is( ETag => undef )->element_exists('a.govuk-back-link[href="/"]');
    my $csrf = csrf($t);

    my @steps = (
        [ '/licence-length', {},                          'Select how long you need the licence for', { 'licence-length' => '12-months' }, '/name' ],
        [ '/name',           { 'full-name' => '' },       'Enter your full name',                    { 'full-name' => 'Ada Lovelace' },   '/date-of-birth' ],
        [ '/date-of-birth',  { 'date-of-birth-day' => '1', 'date-of-birth-month' => '1', 'date-of-birth-year' => '2020' },
          'You must be at least 13 to use this example',
          { 'date-of-birth-day' => '31', 'date-of-birth-month' => '3', 'date-of-birth-year' => '1980' }, '/where-you-will-fish' ],
        [ '/where-you-will-fish', {}, 'Select where you will fish', { country => 'Wales' }, '/email' ],
        [ '/email', { email => 'nope' }, 'Enter an email address in the correct format, like name@example.com',
          { email => 'ada@example.com' }, '/check-answers' ],
    );
    for my $step (@steps) {
        my ( $path, $bad, $message, $good, $next ) = @$step;
        $t->post_ok( $path => form => { %$bad, csrf => $csrf } )->status_is(303);
        location_is( $t, $path, "$path: a failed answer redirects back (PRG)" );
        $t->get_ok($path)->status_is(200)->text_like( title => qr/\AError: / )
          ->text_is( '.govuk-error-summary__list a' => $message )
          ->text_like( '.govuk-error-message' => qr/\Q$message\E/ );
        $t->get_ok($path)->element_exists_not( '.govuk-error-summary', "$path: errors show once" );
        $t->post_ok( $path => form => { %$good, csrf => $csrf } )->status_is(303);
        location_is( $t, $next, "$path: next is $next" );
    }

    $t->get_ok('/date-of-birth')->element_exists('input[name="date-of-birth-day"][value="31"]');

    $t->get_ok('/check-answers')->status_is(200)->header_is( 'Cache-Control' => 'no-store' );
    all_text_like( $t, '.govuk-summary-list', qr/12 months/ );
    all_text_like( $t, '.govuk-summary-list', qr/31 3 1980/ )
      ->element_exists('a[href="/name?return=check-answers"]');

    $t->get_ok('/name?return=check-answers')->element_exists('a.govuk-back-link[href="/check-answers"]')
      ->element_exists('input[name=returnTo][value=check-answers]');
    $t->post_ok( '/name' => form => { 'full-name' => '', returnTo => 'check-answers', csrf => $csrf } );
    location_is( $t, '/name?return=check-answers', 'errors keep the return flag' );
    $t->post_ok( '/name' => form => { 'full-name' => 'Ada King', returnTo => 'check-answers', csrf => $csrf } );
    location_is( $t, '/check-answers', 'a changed answer returns to the summary' );

    $t->post_ok( '/check-answers' => form => { csrf => $csrf } )->status_is(303);
    location_is( $t, '/confirmation' );
    $t->get_ok('/confirmation')->status_is(200)->header_is( 'Cache-Control' => 'no-store' )
      ->text_like( '.govuk-panel__title' => qr/Application complete/ )
      ->text_like( '.govuk-panel__body strong' => qr/\AFR[0-9]{8}\z/ );
    $t->post_ok( '/check-answers' => form => { csrf => $csrf } );
    location_is( $t, '/confirmation', 'submitting twice does not create a second application' );

    $t->get_ok('/new-application')->status_is(303);
    location_is( $t, '/' );
    $t->get_ok('/check-answers');
    location_is( $t, '/licence-length', 'a new application starts again' );
};

subtest 'cookies' => sub {
    my $t = app_tester();
    $t->get_ok('/cookies')->status_is(200)->header_is( 'Cache-Control' => 'no-store' );
    my $csrf = csrf($t);

    $t->post_ok( '/cookies' => form => { csrf => $csrf } );
    location_is( $t, '/cookies' );
    $t->get_ok('/cookies')->text_is( '.govuk-error-summary__list a' => 'Select yes if you want to accept analytics cookies' );

    $t->post_ok( '/cookies' => form => { analytics => 'yes', csrf => $csrf } );
    all_text_like( $t->get_ok('/cookies'), '.govuk-notification-banner--success', qr/Your cookie settings were saved/ )
      ->element_exists('input[name=analytics][value=yes][checked]')
      ->element_exists_not('.govuk-cookie-banner');

    my $other = app_tester();
    $other->get_ok('/fees');
    $other->post_ok( '/cookie-choices' => form => { cookies => 'reject', returnPath => '/fees', csrf => csrf($other) } );
    location_is( $other, '/fees' );
    all_text_like( $other->get_ok('/fees'), '.govuk-cookie-banner', qr/You have rejected analytics cookies/ );
    $other->post_ok( '/cookie-choices' => form => { cookies => 'hide', returnPath => '//evil.example', csrf => csrf($other) } );
    location_is( $other, '/', 'the return path cannot leave the site' );
    $other->get_ok('/fees')->element_exists_not('.govuk-cookie-banner');
};

subtest 'request bodies' => sub {
    my $t = app_tester();
    $t->get_ok('/name');
    my $csrf = csrf($t);
    $t->post_ok( '/name' => { 'Content-Type' => 'application/json' } => '{"csrf":"x"}' )->status_is(415);
    $t->post_ok( '/name' => form => { 'full-name' => 'x' x 1_100_000, csrf => $csrf } )->status_is(413);
};

subtest 'supporting pages' => sub {
    my $t = app_tester();
    $t->get_ok('/fees')->status_is(200)->element_exists('table.govuk-table')
      ->element_exists('.govuk-breadcrumbs');
    $t->get_ok('/help')->status_is(200)->element_exists('.govuk-accordion');
    $t->get_ok('/guidance')->status_is(200)->element_exists('.govuk-tabs');
    $t->get_ok('/accessibility')->status_is(200)->text_is( h1 => 'Accessibility statement' );
    all_text_like( $t->get_ok('/updates?page=2')->status_is(200), 'main', qr/no further fee changes/ );
    $t->get_ok('/updates?page=9')->status_is(303);
    location_is( $t, '/updates' );
};

subtest 'assets' => sub {
    my $t   = app_tester();
    my $app = $t->app;
    $t->get_ok( $app->assets->stylesheet_href )->status_is(200)
      ->content_type_is('text/css; charset=utf-8')
      ->header_is( 'Cache-Control' => 'public, max-age=31536000, immutable' );
    $t->get_ok( $app->assets->app_module_href )->status_is(200)
      ->content_like( qr{\Aimport \{ initAll \} from '/assets/govuk-frontend\.[0-9a-f]{10}\.min\.js';} );
    $t->get_ok( $app->assets->script_href )->status_is(200)->content_type_is('text/javascript; charset=utf-8');
    $t->get_ok('/assets/images/favicon.svg')->status_is(200)->header_is( 'Cache-Control' => 'no-cache' );
    $t->get_ok('/assets/fonts/light-94a07e06a1-v2.woff2')->status_is(200)
      ->header_is( 'Cache-Control' => 'public, max-age=31536000, immutable' );
    $t->get_ok('/assets/../package.json')->status_is(404);
    $t->get_ok('/assets/%2e%2e/package.json')->status_is(404);
    $t->get_ok('/assets/images/nope.exe')->status_is(404);
};

subtest 'component catalogue when demos are on' => sub {
    my $t = app_tester();
    $t->get_ok('/components')->status_is(200)->element_exists('a[href="/components/date-input"]');
    all_text_like( $t->get_ok('/components/button')->status_is(200), '.govuk-notification-banner--success', qr/HTML matches the fixture/ );
    $t->get_ok('/components/button?fixture=no-such-fixture')->status_is(404);
    $t->get_ok('/components/not-a-component')->status_is(404);
    $t->get_ok('/components/button/fixture?fixture=default')->status_is(200)->content_like(qr/govuk-button/);
    $t->get_ok('/examples')->status_is(200);
    $t->get_ok('/examples/exit-this-page')->status_is(200)->element_exists('.govuk-exit-this-page');
    $t->get_ok('/examples/service-unavailable')->status_is(200);
    $t->get_ok('/examples/problem-with-the-service')->status_is(200);
};

subtest 'demos switched off' => sub {
    my $t = app_tester( demos_enabled => 0 );
    $t->get_ok($_)->status_is(404) for qw(/components /components/button /examples /examples/exit-this-page);
    $t->get_ok('/')->element_exists_not('a[href="/components"]');
};

done_testing;
