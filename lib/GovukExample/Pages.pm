package GovukExample::Pages;

# Turns a view into a complete HTML document: the GOV.UK page template (following
# node_modules/govuk-frontend/dist/govuk/template.njk) around one content template.
#
# Every GOV.UK block is rendered by Govuk::Render; only the page shell and the plain paragraphs
# between components are written here.
#
# A view is a hash:
#   template       content template name, such as 'check-answers'
#   status         HTTP status
#   heading        the page h1, used in the document title
#   has_errors     prefixes the title with "Error: "
#   lang           'en' (default) or 'cy'
#   back_link      back-link options        } a page has one or the other, never both
#   breadcrumbs    breadcrumbs options      }
#   main_classes   extra classes for <main>
#   show_feedback  adds the feedback component above the footer
#   personal       shows the applicant's answers, so it is sent no-store
#   exit_this_page exit-this-page options, placed first in the body
#   context        whatever the content template needs

use v5.34;
use warnings;
use utf8;
use experimental 'signatures';

use Carp qw(croak);
use Exporter 'import';

use Govuk::Params qw(new_params);
use Govuk::Render qw(MustRender);
use GovukExample::Chrome qw(
  LANG_EN LANG_CY service_navigation phase_banner demo_banner feedback footer cookie_banner
);
use GovukExample::Config qw(SERVICE_NAME SERVICE_NAME_CY);

our @EXPORT_OK = qw(escape_html page_title safe_local_path);

# Content template name => sub ($page) returning HTML; filled in below the shared wrappers.
my %CONTENT;

my %ENTITY = ( '&' => '&amp;', '<' => '&lt;', '>' => '&gt;', '"' => '&quot;', "'" => '&#39;' );

sub escape_html ($text) {
    ( my $escaped = $text // '' ) =~ s/([&<>"'])/$ENTITY{$1}/g;
    return $escaped;
}

# The service name is not repeated when it is already the heading, and "Error:" comes first so a
# screen reader announces it before anything else.
sub page_title ( $heading, $service_name, $has_errors ) {
    my $prefix = $has_errors ? 'Error: ' : '';
    return "$prefix$service_name – GOV.UK" if $heading eq $service_name;
    return "$prefix$heading – $service_name – GOV.UK";
}

# value when it is a same-origin path, '/' otherwise, so a return path taken from the request
# can neither leave the site nor inject a header.
sub safe_local_path ($value) {
    return '/'
      if !defined $value
      || $value !~ m{\A/}
      || $value =~ m{\A//}
      || index( $value, '://' ) >= 0
      || index( $value, '\\' ) >= 0
      || $value =~ /[\r\n]/;
    return $value;
}

sub component ( $name, $params = undef ) { return MustRender( $name, $params ) }

# Options: assets (GovukExample::Assets), js_enabled_snippet, frontend_version, demos_enabled.
sub new ( $class, %options ) {
    return bless {%options}, $class;
}

# The full HTML document (a character string) for one view.
sub render ( $self, $view, $session, $current_path ) {
    croak "pages: '$view->{template}' sets both a back link and breadcrumbs"
      if $view->{back_link} && $view->{breadcrumbs};
    my $content = $CONTENT{ $view->{template} }
      // croak "pages: no content template named '$view->{template}'";

    my $lang  = $view->{lang} || LANG_EN;
    my $welsh = $lang eq LANG_CY;
    my $page  = {
        heading          => $view->{heading},
        html_lang        => $lang,
        csrf             => $session->{csrf},
        demos_enabled    => $self->{demos_enabled},
        frontend_version => $self->{frontend_version},
        context          => $view->{context} // {},
    };
    return $self->_layout( $view, $session, $current_path, $lang, $welsh, $content->($page) );
}

sub _layout ( $self, $view, $session, $current_path, $lang, $welsh, $content ) {
    my $assets = $self->{assets};
    my $title  = page_title( $view->{heading}, $welsh ? SERVICE_NAME_CY : SERVICE_NAME, $view->{has_errors} );
    my $banner = cookie_banner($session);

    my @body = ( '<script>' . $self->{js_enabled_snippet} . '</script>' );
    push @body, component( 'exit-this-page', $view->{exit_this_page} ) if $view->{exit_this_page};
    push @body,
      component( 'skip-link',
        new_params( href => '#main-content', text => $welsh ? "Neidio i'r prif gynnwys" : 'Skip to main content' ) );
    push @body, join "\n",
      '<form method="post" action="/cookie-choices" novalidate>',
      '      <input type="hidden" name="csrf" value="' . escape_html( $session->{csrf} ) . '">',
      '      <input type="hidden" name="returnPath" value="' . escape_html( safe_local_path($current_path) ) . '">',
      '      ' . component( 'cookie-banner', $banner ),
      '    </form>'
      if $banner;
    push @body, join "\n",
      '<header class="govuk-template__header">',
      '      ' . component( 'header', new_params( homepageUrl => $welsh ? '/cy' : '/' ) ),
      '      ' . component( 'service-navigation', service_navigation($lang) ),
      '    </header>';

    my @width = ( component( 'phase-banner', phase_banner($lang) ) );
    push @width, component( 'back-link',   $view->{back_link} )   if $view->{back_link};
    push @width, component( 'breadcrumbs', $view->{breadcrumbs} ) if $view->{breadcrumbs};
    my $main_classes = $view->{main_classes} ? " $view->{main_classes}" : '';
    push @width, join "\n",
      qq{<main class="govuk-main-wrapper$main_classes" id="main-content">},
      '        ' . component( 'notification-banner', demo_banner($lang) ),
      "        $content",
      '      </main>';
    push @body, join "\n", '<div class="govuk-width-container">', ( map {"      $_"} @width ), '    </div>';

    my @footer = ( component( 'footer', footer( $lang, $self->{demos_enabled} ) ) );
    unshift @footer, component( 'feedback', feedback() ) if $view->{show_feedback};
    push @body, join "\n", '<footer class="govuk-template__footer">', ( map {"      $_"} @footer ), '    </footer>';
    push @body, '<script type="module" src="' . escape_html( $assets->app_module_href ) . '"></script>';

    return join "\n",
      '<!DOCTYPE html>',
      '<html lang="' . escape_html($lang) . '" class="govuk-template">',
      '  <head>',
      '    <meta charset="utf-8">',
      '    <title>' . escape_html($title) . '</title>',
      '    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">',
      '    <meta name="theme-color" content="#1d70b8">',
      '    <link rel="stylesheet" href="' . escape_html( $assets->stylesheet_href ) . '">',
      '    <meta name="robots" content="noindex, nofollow">',
      '    <link rel="icon" sizes="48x48" href="/assets/images/favicon.ico">',
      '    <link rel="icon" sizes="any" href="/assets/images/favicon.svg" type="image/svg+xml">',
      '    <link rel="mask-icon" href="/assets/images/govuk-icon-mask.svg" color="#1d70b8">',
      '    <link rel="apple-touch-icon" href="/assets/images/govuk-icon-180.png">',
      '    <link rel="manifest" href="/assets/manifest.json">',
      '  </head>',
      '  <body class="govuk-template__body">',
      ( map {"    $_"} @body ),
      '  </body>',
      "</html>\n";
}

# ---------------------------------------------------------------------------
# Shared wrappers
# ---------------------------------------------------------------------------

sub _columns ( $width, @parts ) {
    return join "\n",
      '<div class="govuk-grid-row">',
      qq{      <div class="govuk-grid-column-$width">},
      ( map {"        $_"} @parts ),
      '      </div>',
      '    </div>';
}

sub _two_thirds (@parts) { return _columns( 'two-thirds', @parts ) }
sub _full_width (@parts) { return _columns( 'full', @parts ) }

sub _heading ($page) { return '<h1 class="govuk-heading-l">' . escape_html( $page->{heading} ) . '</h1>' }
sub _body ($html)    { return qq{<p class="govuk-body">$html</p>} }

# A question page: the error summary, then a form that posts back to the same path. novalidate
# turns off browser validation so the applicant always sees GOV.UK error messages instead.
sub _question_form ( $page, @fields ) {
    my $context = $page->{context};
    my @parts;
    push @parts, component( 'error-summary', $context->{errorSummary} ) if $context->{errorSummary};
    my @form = ( '<input type="hidden" name="csrf" value="' . escape_html( $page->{csrf} ) . '">' );
    push @form, '<input type="hidden" name="returnTo" value="' . escape_html( $context->{returnTo} ) . '">'
      if $context->{returnTo};
    push @parts, join "\n", '<form method="post" novalidate>', ( map {"          $_"} @form, @fields ), '        </form>';
    return _two_thirds(@parts);
}

sub _continue () { return component( 'button', new_params( text => 'Continue' ) ) }

# ---------------------------------------------------------------------------
# Content templates
# ---------------------------------------------------------------------------

%CONTENT = (
    'start'               => \&_start,
    'licence-length'      => sub ($page) { _question_form( $page, component( 'radios', $page->{context}{radios} ), _continue() ) },
    'name'                => sub ($page) { _question_form( $page, component( 'input', $page->{context}{fullName} ), _continue() ) },
    'date-of-birth'       => sub ($page) { _question_form( $page, component( 'date-input', $page->{context}{dateOfBirth} ), _continue() ) },
    'where-you-will-fish' => sub ($page) { _question_form( $page, component( 'radios', $page->{context}{radios} ), _continue() ) },
    'email'               => sub ($page) { _question_form( $page, component( 'input', $page->{context}{email} ), _continue() ) },
    'check-answers'       => \&_check_answers,
    'confirmation'        => \&_confirmation,
    'fees'                => \&_fees,
    'help'                => \&_help,
    'guidance'            => sub ($page) { _full_width( _heading($page), component( 'tabs', $page->{context}{tabs} ) ) },
    'accessibility'       => \&_accessibility,
    'about'               => \&_about,
    'updates'             => \&_updates,
    'cookies'             => \&_cookies,
    'components'          => \&_components,
    'component'           => \&_component,
    'examples'            => \&_examples,
    'exit-this-page'      => \&_exit_this_page,
    'unavailable'         => \&_unavailable,
    'problem'             => \&_problem,
    'not-found'           => \&_not_found,
    'session-expired'     => \&_session_expired,
);

sub _start ($page) {
    my $context = $page->{context};
    my @parts   = (
        component( 'notification-banner', $context->{notification} ),
        '<h1 class="govuk-heading-xl">' . escape_html( $page->{heading} ) . '</h1>',
        '<p class="govuk-body-l">' . escape_html( $context->{lede} ) . '</p>',
        component( 'button', $context->{startButton} ),
        _body( escape_html( $context->{timing} ) ),
        component( 'warning-text', $context->{warning} ),
        component( 'inset-text',   $context->{inset} ),
        component( 'details',      $context->{details} ),
    );
    if ( $page->{demos_enabled} ) {
        my $welsh = $page->{html_lang} eq LANG_CY;
        push @parts,
          '<h2 class="govuk-heading-m">' . ( $welsh ? 'Rhagolygon datblygwyr' : 'Developer previews' ) . '</h2>',
          _body(
            $welsh
            ? '<a class="govuk-link" href="/components">Rhagolwg o gydrannau GOV.UK</a> — tudalen ar wahân ar gyfer pob cydran, wedi’i rendro gan y llyfrgell Perl.'
            : '<a class="govuk-link" href="/components">Preview GOV.UK components</a> — a separate page for each component, rendered by this service’s Perl library.'
          );
    }
    return _two_thirds(@parts);
}

sub _check_answers ($page) {
    return _question_form(
        $page,
        '<h1 class="govuk-heading-l">' . escape_html( $page->{heading} ) . '</h1>',
        component( 'summary-list', new_params( rows => $page->{context}{rows} ) ),
        component( 'button',       new_params( text => 'Accept and continue' ) ),
    );
}

sub _confirmation ($page) {
    return _two_thirds(
        component( 'panel', $page->{context}{panel} ),
        _body('This is a fictional example. Nobody will send you a fishing rod licence.'),
        _body('<a class="govuk-link" href="/components">Back to the component list</a>'),
    );
}

sub _fees ($page) {
    return _two_thirds(
        _heading($page),
        _body('These are example fees for this service. A live service would take payment after you check your answers.'),
        component( 'table', $page->{context}{table} ),
    );
}

sub _help ($page) {
    return _two_thirds(
        _heading($page),
        _body('Help for this example service.'),
        component( 'accordion', $page->{context}{accordion} ),
    );
}

sub _accessibility ($page) {
    return _two_thirds(
        _heading($page),
        _body('This is an example service, not a live government service. It is built with the GOV.UK Design System and GOV.UK Frontend so pages can be used with a keyboard, screen reader, and without JavaScript.'),
        _body('Using this example does not replace an accessibility audit or an accessibility statement for a real service.'),
        _body('<a class="govuk-link" href="https://design-system.service.gov.uk/accessibility/">Read about accessibility in the GOV.UK Design System</a>.'),
    );
}

sub _about ($page) {
    my @links = (
        [ '/',               'Start page' ],
        [ '/licence-length', 'Apply for a fishing rod licence' ],
        [ '/fees',           'Licence fees' ],
        [ '/help',           'Help' ],
        [ '/guidance',       'Guidance' ],
    );
    push @links, [ '/components', 'Component catalogue' ], [ '/examples', 'Example pages' ] if $page->{demos_enabled};
    return _two_thirds(
        _heading($page),
        _body('This Perl example shows how to build a GOV.UK service where the Perl server generates every page. It is not a real licensing service.'),
        _body( 'Component HTML comes from GOV.UK Frontend '
              . escape_html( $page->{frontend_version} )
              . ', and tests compare it with every official fixture in that release.' ),
        '<h2 class="govuk-heading-m">In this example</h2>',
        _link_list( 'govuk-list govuk-list--bullet', @links ),
    );
}

sub _link_list ( $classes, @links ) {
    return join "\n", qq{<ul class="$classes">},
      ( map { qq{          <li><a class="govuk-link" href="$_->[0]">} . escape_html( $_->[1] ) . '</a></li>' } @links ),
      '        </ul>';
}

sub _updates ($page) {
    return _two_thirds(
        _heading($page),
        _body( escape_html( $page->{context}{body} ) ),
        component( 'pagination', $page->{context}{pagination} ),
    );
}

sub _cookies ($page) {
    my $form = _question_form(
        $page,
        component( 'radios', $page->{context}{radios} ),
        component( 'button', new_params( text => 'Save cookie settings' ) ),
    );
    my $notice = $page->{context}{notice} or return $form;
    return _two_thirds( component( 'notification-banner', $notice ) ) . "\n    $form";
}

sub _components ($page) {
    my @items = map {
        join "\n",
          '<li>',
          '            <a class="govuk-link" href="/components/' . escape_html( $_->{name} ) . '">' . escape_html( $_->{title} ) . '</a>',
          '            ' . _body( escape_html( $_->{description} ) ),
          '          </li>'
    } @{ $page->{context}{components} };
    return _two_thirds(
        _heading($page),
        _body( 'Every GOV.UK Frontend component in version '
              . escape_html( $page->{frontend_version} )
              . '. This is the preview homepage: each link opens that component’s own page. Markup is rendered by this service’s Perl component library, not by Nunjucks at request time.' ),
        _body('This page lists links only — each component page shows versions (fixtures) and a live preview.'),
        join( "\n", '<ul class="govuk-list">', ( map {"          $_"} @items ), '        </ul>' ),
    );
}

sub _component ($page) {
    my $context = $page->{context};
    my $title   = escape_html( $context->{componentTitle} );
    my @parts   = (
        qq{<h1 class="govuk-heading-l">$title</h1>},
        _body( 'Preview of the Perl renderer for this component. Choose a version below to compare the Perl HTML with the official fixture from GOV.UK Frontend '
              . escape_html( $page->{frontend_version} ) . '.' ),
        _body( '<a class="govuk-link" href="' . escape_html( $context->{designSystemUrl} ) . qq{">$title on the GOV.UK Design System</a>} ),
        '<h2 class="govuk-heading-m">Current version: ' . escape_html( $context->{fixtureName} ) . '</h2>',
        component( 'notification-banner', $context->{parity} ),
    );
    push @parts, component( 'inset-text', new_params( text => $context->{description} ) )
      if length( $context->{description} // '' );

    push @parts, join "\n",
      '<div class="app-component-preview">',
      '          <h3 class="govuk-heading-s">Component preview</h3>',
      '          <div class="app-component-preview__frame">',
      "            $context->{rendered}",
      '          </div>',
      '        </div>';

    my $name  = escape_html( $context->{componentName} );
    my @links = map {
        my $label = escape_html( $_->{name} );
        $_->{current}
          ? join( "\n",
            '<li>',
            qq{              <strong aria-current="true">$label</strong>},
            '              ' . component( 'tag', new_params( text => 'Current' ) ),
            '            </li>' )
          : join( "\n",
            '<li>',
            qq{              <a class="govuk-link" href="/components/$name?fixture=} . escape_html( _query_escape( $_->{name} ) ) . qq{">$label</a>},
            '            </li>' )
    } @{ $context->{fixtures} };
    push @parts, '<h2 class="govuk-heading-m">Versions (Fixtures)</h2>', join "\n",
      '<nav aria-label="Versions">',
      '          <ul class="govuk-list">',
      ( map {"            $_"} @links ),
      '          </ul>',
      '        </nav>';
    return _full_width(@parts);
}

sub _query_escape ($text) {
    ( my $escaped = $text ) =~ s/([^A-Za-z0-9\-._~])/sprintf '%%%02X', ord $1/ge;
    return $escaped;
}

sub _examples ($page) {
    return _two_thirds(
        _heading($page),
        _body('These pages show GOV.UK patterns that are not steps in the rod licence application.'),
        _link_list(
            'govuk-list',
            [ '/examples/exit-this-page',           'Exit this page' ],
            [ '/examples/problem-with-the-service', 'There is a problem with the service' ],
            [ '/examples/service-unavailable',      'Service unavailable' ],
            [ '/this-page-does-not-exist',          'Page not found' ],
        ),
    );
}

sub _exit_this_page ($page) {
    return _two_thirds(
        _heading($page),
        component( 'warning-text',
            new_params( text => 'Use this component only on services where someone may be in danger.', iconFallbackText => 'Warning' ) ),
        component( 'inset-text',
            new_params( text => 'This page is an example of the component. It is not part of the rod licence application. Choosing the button leaves this example and opens the BBC weather forecast.' ) ),
        _body('The button is the first thing on the page, which matches the component guidance.'),
    );
}

sub _unavailable ($page) {
    return _two_thirds(
        _heading($page),
        _body('You will be able to use the service later.'),
        _body('We have not saved your answers. When the service is available, you will have to start again.'),
    );
}

sub _problem ($page) {
    return _two_thirds(
        _heading($page),
        _body('Try again later.'),
        _body('We have not saved your answers. When the service is available, you will have to start again.'),
    );
}

sub _not_found ($page) {
    return _two_thirds(
        _heading($page),
        _body('If you typed the web address, check it is correct.'),
        _body('If you pasted the web address, check you copied the entire address.'),
        _body('<a class="govuk-link" href="/">Go to the start page</a>'),
    );
}

sub _session_expired ($page) {
    return _two_thirds(
        _heading($page),
        _body('Your answer was not saved. Start again.'),
        component( 'button', new_params( text => 'Start again', href => '/new-application' ) ),
    );
}

1;
