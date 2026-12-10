package GovukExample::Views;

# View builders: each decides what one page shows. They hold no HTML: a view names a content
# template in GovukExample::Pages and the component options that template needs.

use v5.34;
use warnings;
use utf8;
use experimental 'signatures';

use Exporter 'import';

use Govuk::Params qw(new_params true false number);
use GovukExample::Chrome qw(LANG_CY);
use GovukExample::Service qw(
  previous_step error_summary licence_fields name_field date_field country_fields email_field
  cookie_fields summary_rows fees_table help_accordion guidance_tabs confirmation_panel
  STEP_LICENCE_LENGTH STEP_NAME STEP_DATE_OF_BIRTH STEP_WHERE_YOU_WILL_FISH
);

our @EXPORT_OK = qw(
  start_view step_view check_answers_view confirmation_view updates_view fees_view help_view
  guidance_view cookies_view accessibility_view about_view components_view component_view
  examples_view exit_this_page_view unavailable_view not_found_view problem_view
  session_expired_view
);

sub crumbs ($current) {
    return new_params( items => [ new_params( href => '/', text => 'Home' ), new_params( text => $current ) ] );
}

sub _view (%fields) {
    return { status => 200, context => {}, %fields };
}

sub start_view ($lang) {
    my $welsh = $lang eq LANG_CY;
    my $pick  = sub ( $english, $cymraeg ) { $welsh ? $cymraeg : $english };
    return _view(
        template      => 'start',
        heading       => $pick->( 'Apply for a fishing rod licence', 'Gwneud cais am drwydded bysgota' ),
        lang          => $lang,
        show_feedback => 1,
        context       => {
            lede => $pick->(
                'Use this service to apply for a licence to fish with a rod.',
                'Defnyddiwch y gwasanaeth hwn i wneud cais am drwydded i bysgota gyda gwialen.',
            ),
            timing      => $pick->( 'Applying takes about 10 minutes.', 'Mae’n cymryd tua 10 munud.' ),
            startButton => new_params(
                text          => $pick->( 'Start now', 'Dechrau nawr' ),
                href          => '/licence-length',
                isStartButton => true,
            ),
            notification => new_params(
                titleText => $pick->( 'Important', 'Pwysig' ),
                text      => $pick->(
                    'The 2026 to 2027 rod licence is now available.',
                    'Mae trwydded gwialen 2026 i 2027 ar gael nawr.',
                ),
            ),
            warning => new_params(
                text => $pick->(
                    'You must have a valid rod licence before you fish.',
                    'Rhaid i chi gael trwydded gwialen ddilys cyn i chi bysgota.',
                ),
                iconFallbackText => $pick->( 'Warning', 'Rhybudd' ),
            ),
            inset => new_params(
                text => $pick->(
                    'You need to be 13 or over. This example does not take payment.',
                    'Mae gweddill yr enghraifft hon yn Saesneg.',
                ),
            ),
            details => new_params(
                summaryText => $pick->( 'What you will need', 'Beth fydd ei angen arnoch' ),
                html        => $pick->(
                    '<ul class="govuk-list govuk-list--bullet"><li>How long you need the licence</li><li>Your name</li><li>Your date of birth</li><li>The country where you will fish</li><li>Your email address</li></ul>',
                    '<ul class="govuk-list govuk-list--bullet"><li>Pa mor hir mae angen y drwydded</li><li>Eich enw</li><li>Eich dyddiad geni</li><li>Y wlad lle byddwch yn pysgota</li><li>Eich cyfeiriad e-bost</li></ul>',
                ),
            ),
        },
    );
}

my %STEP_FIELDS = (
    STEP_LICENCE_LENGTH()      => \&licence_fields,
    STEP_NAME()                => \&name_field,
    STEP_DATE_OF_BIRTH()       => \&date_field,
    STEP_WHERE_YOU_WILL_FISH() => \&country_fields,
);

# One question. The back link returns to check-your-answers when the applicant came from there;
# otherwise it follows the journey, with the first question linking back to the start page.
sub step_view ( $step, $application, $return_to, $errors ) {
    my $previous = previous_step( $step->{id} );
    my $back     = $return_to ? '/check-answers' : $previous ? $previous->{path} : '/';
    my $fields   = $STEP_FIELDS{ $step->{id} } // \&email_field;
    my $context  = $fields->( $application, $errors );
    $context->{errorSummary} = error_summary($errors) if @$errors;
    $context->{returnTo}     = $return_to             if $return_to;
    return _view(
        template     => $step->{id},
        heading      => $step->{heading},
        has_errors   => scalar @$errors,
        personal     => 1,
        back_link    => new_params( text => 'Back', href => $back ),
        main_classes => 'govuk-main-wrapper--l',
        context      => $context,
    );
}

sub check_answers_view ($application) {
    return _view(
        template     => 'check-answers',
        heading      => 'Check your answers',
        back_link    => new_params( text => 'Back', href => '/email' ),
        main_classes => 'govuk-main-wrapper--l',
        personal     => 1,
        context      => { rows => summary_rows($application) },
    );
}

sub confirmation_view ($application) {
    return _view(
        template      => 'confirmation',
        heading       => 'Application complete',
        show_feedback => 1,
        personal      => 1,
        context       => { panel => confirmation_panel( $application->{reference} ) },
    );
}

# Page 1 or 2 of service updates.
sub updates_view ($page) {
    my $pagination = new_params(
        items => [
            new_params( number => number(1), href => '/updates',        current => $page == 1 ? true : false ),
            new_params( number => number(2), href => '/updates?page=2', current => $page == 2 ? true : false ),
        ],
    );
    $pagination->set( previous => new_params( href => '/updates' ) )        if $page > 1;
    $pagination->set( next     => new_params( href => '/updates?page=2' ) ) if $page < 2;
    return _view(
        template    => 'updates',
        heading     => 'Service updates',
        breadcrumbs => crumbs('Service updates'),
        context     => {
            body => $page == 2
            ? 'There are no further fee changes planned in this example.'
            : 'Example fees for the 2026 to 2027 season are on the fees page.',
            pagination => $pagination,
        },
    );
}

sub fees_view () {
    return _view(
        template    => 'fees',
        heading     => 'Licence fees',
        breadcrumbs => crumbs('Licence fees'),
        context     => { table => fees_table() },
    );
}

sub help_view () {
    return _view(
        template      => 'help',
        heading       => 'Help',
        show_feedback => 1,
        breadcrumbs   => crumbs('Help'),
        context       => { accordion => help_accordion() },
    );
}

sub guidance_view () {
    return _view(
        template    => 'guidance',
        heading     => 'Guidance',
        breadcrumbs => crumbs('Guidance'),
        context     => { tabs => guidance_tabs() },
    );
}

sub cookies_view ( $cookie_choice, $errors, $notice ) {
    my $context = cookie_fields( $cookie_choice, $errors );
    $context->{errorSummary} = error_summary($errors) if @$errors;
    $context->{notice} = new_params( type => 'success', titleText => 'Success', text => $notice )
      if length( $notice // '' );
    return _view(
        template    => 'cookies',
        heading     => 'Cookies',
        has_errors  => scalar @$errors,
        personal    => 1,
        breadcrumbs => crumbs('Cookies'),
        context     => $context,
    );
}

sub accessibility_view () {
    return _view(
        template      => 'accessibility',
        heading       => 'Accessibility statement',
        show_feedback => 1,
        breadcrumbs   => crumbs('Accessibility statement'),
    );
}

sub about_view () {
    return _view(
        template      => 'about',
        heading       => 'About this example',
        show_feedback => 1,
        breadcrumbs   => crumbs('About this example'),
    );
}

sub components_view ($catalogue) {
    return _view(
        template    => 'components',
        heading     => 'Component catalogue',
        breadcrumbs => crumbs('Component catalogue'),
        context     => { components => $catalogue },
    );
}

# info is GovukExample::Catalogue::describe output; fixtures are Govuk::Fixtures::Fixture objects.
sub component_view (%args) {
    my ( $info, $fixture ) = @args{qw(info fixture)};
    return _view(
        template  => 'component',
        heading   => $info->{title},
        back_link => new_params( text => 'Back', href => '/components' ),
        context   => {
            componentName   => $info->{name},
            componentTitle  => $info->{title},
            designSystemUrl => $info->{url},
            description     => $fixture->description,
            fixtureName     => $fixture->name,
            rendered        => $args{rendered},
            parity          => $args{parity},
            fixtures        => [ map { +{ name => $_->name, current => $_->name eq $fixture->name } } @{ $args{fixtures} } ],
        },
    );
}

sub examples_view () {
    return _view(
        template    => 'examples',
        heading     => 'Example pages',
        breadcrumbs => crumbs('Example pages'),
    );
}

sub exit_this_page_view () {
    return _view(
        template       => 'exit-this-page',
        heading        => 'Exit this page',
        back_link      => new_params( text => 'Back', href => '/examples' ),
        exit_this_page => new_params( redirectUrl => 'https://www.bbc.co.uk/weather' ),
    );
}

sub unavailable_view () {
    return _view(
        template  => 'unavailable',
        heading   => 'Sorry, the service is unavailable',
        back_link => new_params( text => 'Back', href => '/examples' ),
    );
}

sub not_found_view () {
    return _view( template => 'not-found', status => 404, heading => 'Page not found' );
}

sub problem_view ($status) {
    return _view( template => 'problem', status => $status, heading => 'Sorry, there is a problem with the service' );
}

sub session_expired_view () {
    return _view( template => 'session-expired', status => 403, heading => 'Sorry, your session has expired' );
}

1;
