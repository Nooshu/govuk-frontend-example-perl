package GovukExample::Chrome;

# Options for the GOV.UK components every page shares: service navigation with language
# navigation, phase banner, demo banner, feedback, footer and cookie banner.

use v5.34;
use warnings;
use utf8;
use experimental 'signatures';

use Exporter 'import';

use Govuk::Params qw(new_params true);
use Govuk::Render qw(MustRender);
use GovukExample::Config qw(SERVICE_NAME SERVICE_NAME_CY);
use GovukExample::Session qw(CHOICE_ACCEPT CHOICE_REJECT);

our @EXPORT_OK = qw(
  LANG_EN LANG_CY
  service_navigation phase_banner demo_banner feedback footer cookie_banner
);

use constant {
    LANG_EN => 'en',
    LANG_CY => 'cy',
};

sub service_navigation ($lang) {
    my $welsh     = $lang eq LANG_CY;
    my $languages = MustRender(
        'language-navigation',
        new_params(
            ariaLabel => $welsh ? 'Iaith' : 'Language',
            items     => $welsh
            ? [
                new_params( text => 'English', lang => 'en', href    => '/' ),
                new_params( text => 'Cymraeg', lang => 'cy', current => true ),
              ]
            : [
                new_params( text => 'English', lang => 'en', current => true ),
                new_params( text => 'Cymraeg', lang => 'cy', href    => '/cy' ),
            ],
        )
    );
    return new_params(
        serviceName => $welsh ? SERVICE_NAME_CY : SERVICE_NAME,
        serviceUrl  => $welsh ? '/cy'           : '/',
        slots       => new_params( end => $languages ),
    );
}

sub phase_banner ($lang) {
    return new_params(
        tag  => new_params( text => 'Enghraifft' ),
        html => 'Mae hon yn arddangosiad – nid gwasanaeth llywodraeth byw mohono. Bydd eich <a class="govuk-link" href="/about">adborth</a> yn helpu i wella’r enghraifft.',
    ) if $lang eq LANG_CY;
    return new_params(
        tag  => new_params( text => 'Example' ),
        html => 'This is a demonstration – it is not a live government service. Your <a class="govuk-link" href="/about">feedback</a> will help us improve the example.',
    );
}

# The Important notification at the top of every page. app-demo-banner turns it yellow (see
# styles/govuk-overrides.scss); the unique titleId avoids clashing with a page's own banner.
sub demo_banner ($lang) {
    my $welsh = $lang eq LANG_CY;
    return new_params(
        classes   => 'app-demo-banner',
        titleId   => 'app-demo-banner-title',
        titleText => $welsh ? 'Pwysig' : 'Important',
        text      => $welsh
        ? 'Mae hwn yn arddangosiad byw. Nid gwasanaeth llywodraeth go iawn mohono.'
        : 'This is a live demo. It is not a real government service.',
    );
}

sub feedback () {
    return new_params(
        titleText => 'Help us improve this service',
        html      => '<p class="govuk-body">This example does not send feedback. <a class="govuk-link" href="/help">Get help with this example</a>.</p>',
    );
}

sub footer ( $lang, $demos_enabled ) {
    my @items = (
        [ '/help',          'Help' ],
        [ '/fees',          'Licence fees' ],
        [ '/updates',       'Service updates' ],
        [ '/guidance',      'Guidance' ],
        [ '/cookies',       'Cookies' ],
        [ '/accessibility', 'Accessibility' ],
        [ '/about',         'About this example' ],
    );
    push @items, [ '/components', 'Component catalogue' ], [ '/examples', 'Example pages' ] if $demos_enabled;

    my $footer = new_params(
        meta => new_params( items => [ map { new_params( href => $_->[0], text => $_->[1] ) } @items ] ) );
    return $footer unless $lang eq LANG_CY;

    $footer->set(
        contentLicence => new_params( html =>
              'Mae’r holl gynnwys ar gael dan <a class="govuk-footer__link" href="https://www.nationalarchives.gov.uk/doc/open-government-licence-cymraeg/version/3/" rel="license">Drwydded y Llywodraeth Agored v3.0</a>, ac eithrio lle nodir yn wahanol'
        )
    );
    $footer->set( copyright => new_params( html => '<span>Hawlfraint y Goron</span>' ) );
    return $footer;
}

# The banner to show, or undef when there is nothing to say. Once a choice is saved the banner
# is replaced by a confirmation announced with role="alert".
sub cookie_banner ($session) {
    my $banner = $session->{cookie_banner} // '';
    return _confirmation('You have accepted analytics cookies.') if $banner eq CHOICE_ACCEPT;
    return _confirmation('You have rejected analytics cookies.') if $banner eq CHOICE_REJECT;
    return undef if ( $session->{cookie_choice} // '' ) ne '';

    my $action = sub ( $text, $value ) {
        new_params( text => $text, type => 'submit', name => 'cookies', value => $value );
    };
    return new_params(
        messages => [
            new_params(
                headingText => 'Cookies on Apply for a fishing rod licence',
                text        =>
                  'We use analytics cookies to understand how you use this example service. This example does not set analytics cookies.',
                actions => [
                    $action->( 'Accept analytics cookies', 'accept' ),
                    $action->( 'Reject analytics cookies', 'reject' ),
                    new_params( text => 'View cookies', href => '/cookies' ),
                ],
            )
        ]
    );
}

sub _confirmation ($text) {
    return new_params(
        messages => [
            new_params(
                text    => $text,
                role    => 'alert',
                actions => [
                    new_params( text => 'Hide cookie message', type => 'submit', name => 'cookies', value => 'hide' )
                ],
            )
        ]
    );
}

1;
