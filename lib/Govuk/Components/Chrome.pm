package Govuk::Components::Chrome;

# Ports for chrome components (header, footer, skip link, ...).
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/components_chrome.py -- do not pretty-print
# the HTML: every whitespace character and attribute order is significant.

use v5.34;
use warnings;

use Exporter 'import';

# Pull helper functions into this package at compile time.
BEGIN {
    require Govuk::Params;
    require Govuk::Nunjucks;
    require Govuk::Attributes;
    require Govuk::Components::Button;

    my %import = (
        'Govuk::Params'   => [qw(new_params)],
        'Govuk::Nunjucks' => [
            qw(def_ def_truthy escape get indent items loose_eq out str_value
              trim truthy)
        ],
        'Govuk::Attributes' => [
            qw(Attributes attribute_if classes_if content content_indent flag_if)
        ],
        'Govuk::Components::Button' => [qw(render_button)],
    );
    no strict 'refs';
    for my $package (keys %import) {
        for my $name (@{ $import{$package} }) {
            *{ __PACKAGE__ . "::$name" } = \&{"${package}::$name"};
        }
    }

    # ``length`` is a Perl builtin, so alias the Nunjucks filter under another name.
    *{ __PACKAGE__ . '::nj_length' } = \&Govuk::Nunjucks::njk_length;
}

our @EXPORT_OK = qw(
  render_logo render_generic_header render_header render_footer
  render_breadcrumbs render_language_navigation render_service_navigation
  render_pagination render_cookie_banner
);

my $TRUE  = Govuk::Params::true();
my $FALSE = Govuk::Params::false();

# Safe(...) -- trusted HTML that must not be escaped.
sub _safe {
    my ($text) = @_;
    return Govuk::Params::safe($text);
}

# isinstance(value, str): plain strings plus the Safe / Number string subclasses.
sub _is_str {
    my ($value) = @_;
    return 0 unless defined $value;
    return 1 unless ref $value;
    return ( Govuk::Params::is_safe($value) || Govuk::Params::is_number($value) )
      ? 1
      : 0;
}

# isinstance(value, Params)
sub _is_params {
    my ($value) = @_;
    return Govuk::Params::is_params($value);
}

chomp( my $LOGO_CROWN = <<'EOT' );
    <g>
      <circle cx="20" cy="17.6" r="3.7"/>
      <circle cx="10.2" cy="23.5" r="3.7"/>
      <circle cx="3.7" cy="33.2" r="3.7"/>
      <circle cx="31.7" cy="30.6" r="3.7"/>
      <circle cx="43.3" cy="17.6" r="3.7"/>
      <circle cx="53.2" cy="23.5" r="3.7"/>
      <circle cx="59.7" cy="33.2" r="3.7"/>
      <circle cx="31.7" cy="30.6" r="3.7"/>
      <path d="M33.1,9.8c.2-.1.3-.3.5-.5l4.6,2.4v-6.8l-4.6,1.5c-.1-.2-.3-.3-.5-.5l1.9-5.9h-6.7l1.9,5.9c-.2.1-.3.3-.5.5l-4.6-1.5v6.8l4.6-2.4c.1.2.3.3.5.5l-2.6,8c-.9,2.8,1.2,5.7,4.1,5.7h0c3,0,5.1-2.9,4.1-5.7l-2.6-8ZM37,37.9s-3.4,3.8-4.1,6.1c2.2,0,4.2-.5,6.4-2.8l-.7,8.5c-2-2.8-4.4-4.1-5.7-3.8.1,3.1.5,6.7,5.8,7.2,3.7.3,6.7-1.5,7-3.8.4-2.6-2-4.3-3.7-1.6-1.4-4.5,2.4-6.1,4.9-3.2-1.9-4.5-1.8-7.7,2.4-10.9,3,4,2.6,7.3-1.2,11.1,2.4-1.3,6.2,0,4,4.6-1.2-2.8-3.7-2.2-4.2.2-.3,1.7.7,3.7,3,4.2,1.9.3,4.7-.9,7-5.9-1.3,0-2.4.7-3.9,1.7l2.4-8c.6,2.3,1.4,3.7,2.2,4.5.6-1.6.5-2.8,0-5.3l5,1.8c-2.6,3.6-5.2,8.7-7.3,17.5-7.4-1.1-15.7-1.7-24.5-1.7h0c-8.8,0-17.1.6-24.5,1.7-2.1-8.9-4.7-13.9-7.3-17.5l5-1.8c-.5,2.5-.6,3.7,0,5.3.8-.8,1.6-2.3,2.2-4.5l2.4,8c-1.5-1-2.6-1.7-3.9-1.7,2.3,5,5.2,6.2,7,5.9,2.3-.4,3.3-2.4,3-4.2-.5-2.4-3-3.1-4.2-.2-2.2-4.6,1.6-6,4-4.6-3.7-3.7-4.2-7.1-1.2-11.1,4.2,3.2,4.3,6.4,2.4,10.9,2.5-2.8,6.3-1.3,4.9,3.2-1.8-2.7-4.1-1-3.7,1.6.3,2.3,3.3,4.1,7,3.8,5.4-.5,5.7-4.2,5.8-7.2-1.3-.2-3.7,1-5.7,3.8l-.7-8.5c2.2,2.3,4.2,2.7,6.4,2.8-.7-2.3-4.1-6.1-4.1-6.1h10.6,0Z"/>
    </g>
EOT

chomp( my $LOGO_LOGOTYPE = <<'EOT' );
    <circle class="govuk-logo-dot" cx="226" cy="36" r="7.3"/>
    <path d="M93.94 41.25c.4 1.81 1.2 3.21 2.21 4.62 1 1.4 2.21 2.41 3.61 3.21s3.21 1.2 5.22 1.2 3.61-.4 4.82-1c1.4-.6 2.41-1.4 3.21-2.41.8-1 1.4-2.01 1.61-3.01s.4-2.01.4-3.01v.14h-10.86v-7.02h20.07v24.08h-8.03v-5.56c-.6.8-1.38 1.61-2.19 2.41-.8.8-1.81 1.2-2.81 1.81-1 .4-2.21.8-3.41 1.2s-2.41.4-3.81.4a18.56 18.56 0 0 1-14.65-6.63c-1.6-2.01-3.01-4.41-3.81-7.02s-1.4-5.62-1.4-8.83.4-6.02 1.4-8.83a20.45 20.45 0 0 1 19.46-13.65c3.21 0 4.01.2 5.82.8 1.81.4 3.61 1.2 5.02 2.01 1.61.8 2.81 2.01 4.01 3.21s2.21 2.61 2.81 4.21l-7.63 4.41c-.4-1-1-1.81-1.61-2.61-.6-.8-1.4-1.4-2.21-2.01-.8-.6-1.81-1-2.81-1.4-1-.4-2.21-.4-3.61-.4-2.01 0-3.81.4-5.22 1.2-1.4.8-2.61 1.81-3.61 3.21s-1.61 2.81-2.21 4.62c-.4 1.81-.6 3.71-.6 5.42s.8 5.22.8 5.22Zm57.8-27.9c3.21 0 6.22.6 8.63 1.81 2.41 1.2 4.82 2.81 6.62 4.82S170.2 24.39 171 27s1.4 5.62 1.4 8.83-.4 6.02-1.4 8.83-2.41 5.02-4.01 7.02-4.01 3.61-6.62 4.82-5.42 1.81-8.63 1.81-6.22-.6-8.63-1.81-4.82-2.81-6.42-4.82-3.21-4.41-4.01-7.02-1.4-5.62-1.4-8.83.4-6.02 1.4-8.83 2.41-5.02 4.01-7.02 4.01-3.61 6.42-4.82 5.42-1.81 8.63-1.81Zm0 36.73c1.81 0 3.61-.4 5.02-1s2.61-1.81 3.61-3.01 1.81-2.81 2.21-4.41c.4-1.81.8-3.61.8-5.62 0-2.21-.2-4.21-.8-6.02s-1.2-3.21-2.21-4.62c-1-1.2-2.21-2.21-3.61-3.01s-3.21-1-5.02-1-3.61.4-5.02 1c-1.4.8-2.61 1.81-3.61 3.01s-1.81 2.81-2.21 4.62c-.4 1.81-.8 3.61-.8 5.62 0 2.41.2 4.21.8 6.02.4 1.81 1.2 3.21 2.21 4.41s2.21 2.21 3.61 3.01c1.4.8 3.21 1 5.02 1Zm36.32 7.96-12.24-44.15h9.83l8.43 32.77h.4l8.23-32.77h9.83L200.3 58.04h-12.24Zm74.14-7.96c2.18 0 3.51-.6 3.51-.6 1.2-.6 2.01-1 2.81-1.81s1.4-1.81 1.81-2.81a13 13 0 0 0 .8-4.01V13.9h8.63v28.15c0 2.41-.4 4.62-1.4 6.62-.8 2.01-2.21 3.61-3.61 5.02s-3.41 2.41-5.62 3.21-4.62 1.2-7.02 1.2-5.02-.4-7.02-1.2c-2.21-.8-4.01-1.81-5.62-3.21s-2.81-3.01-3.61-5.02-1.4-4.21-1.4-6.62V13.9h8.63v26.95c0 1.61.2 3.01.8 4.01.4 1.2 1.2 2.21 2.01 2.81.8.8 1.81 1.4 2.81 1.81 0 0 1.34.6 3.51.6Zm34.22-36.18v18.92l15.65-18.92h10.82l-15.03 17.32 16.03 26.83h-10.21l-11.44-20.21-5.62 6.22v13.99h-8.83V13.9"/>
EOT

chomp( my $FOOTER_LICENCE_LOGO = <<'EOT' );
<svg
            aria-hidden="true"
            focusable="false"
            class="govuk-footer__licence-logo"
            xmlns="http://www.w3.org/2000/svg"
            viewBox="0 0 483.2 195.7"
            height="17"
            width="41"
          >
            <path
              fill="currentColor"
              d="M421.5 142.8V.1l-50.7 32.3v161.1h112.4v-50.7zm-122.3-9.6A47.12 47.12 0 0 1 221 97.8c0-26 21.1-47.1 47.1-47.1 16.7 0 31.4 8.7 39.7 21.8l42.7-27.2A97.63 97.63 0 0 0 268.1 0c-36.5 0-68.3 20.1-85.1 49.7A98 98 0 0 0 97.8 0C43.9 0 0 43.9 0 97.8s43.9 97.8 97.8 97.8c36.5 0 68.3-20.1 85.1-49.7a97.76 97.76 0 0 0 149.6 25.4l19.4 22.2h3v-87.8h-80l24.3 27.5zM97.8 145c-26 0-47.1-21.1-47.1-47.1s21.1-47.1 47.1-47.1 47.2 21 47.2 47S123.8 145 97.8 145"
            />
          </svg>
EOT

my $FOOTER_COPYRIGHT_HREF = 'https://www.nationalarchives.gov.uk/information-management/re-using-public-sector-information/uk-government-licensing-framework/crown-copyright/';

chomp( my $PAGINATION_ARROW_PREVIOUS = <<'EOT' );
  <svg class="govuk-pagination__icon govuk-pagination__icon--prev" xmlns="http://www.w3.org/2000/svg" height="13" width="15" aria-hidden="true" focusable="false" viewBox="0 0 15 13">
    <path d="m6.5938-0.0078125-6.7266 6.7266 6.7441 6.4062 1.377-1.449-4.1856-3.9768h12.896v-2h-12.984l4.2931-4.293-1.414-1.414z"></path>
  </svg>
EOT

chomp( my $PAGINATION_ARROW_NEXT = <<'EOT' );
  <svg class="govuk-pagination__icon govuk-pagination__icon--next" xmlns="http://www.w3.org/2000/svg" height="13" width="15" aria-hidden="true" focusable="false" viewBox="0 0 15 13">
    <path d="m8.107-0.0078125-1.4136 1.414 4.2926 4.293h-12.986v2h12.896l-4.1855 3.9766 1.377 1.4492 6.7441-6.4062-6.7246-6.7266z"></path>
  </svg>
EOT


sub render_logo {
    my ($p) = @_;
    my $use_logotype = !!truthy( def_( $p->get('useLogotype'), $TRUE ) );
    my $width        = '32';
    my $view_box     = '64';
    if ($use_logotype) {
        $width    = '162';
        $view_box = '324';
    }
    my $role       = 'presentation';
    my $aria_label = $p->get('ariaLabelText');
    if ( truthy($aria_label) ) {
        $role = 'img';
    }

    my @parts;
    push @parts,
        "\n  <svg\n    focusable=\"false\"\n    role=\""
      . $role
      . "\"\n"
      . "    xmlns=\"http://www.w3.org/2000/svg\"\n"
      . '    viewBox="0 0 '
      . $view_box
      . " 60\"\n    height=\"30\"\n    width=\""
      . $width
      . "\"\n"
      . '    fill="currentcolor"'
      . attribute_if( 'class',      $p->get('classes') )
      . attribute_if( 'aria-label', $aria_label )
      . Attributes( $p->get('attributes') )
      . "\n  >";
    if ( truthy($aria_label) ) {
        push @parts, '<title>' . out($aria_label) . '</title>';
    }
    push @parts, '    ' . indent( trim($LOGO_CROWN), 2, 0 ) . "\n";
    if ($use_logotype) {
        push @parts, '      ' . indent( trim($LOGO_LOGOTYPE), 2, 0 ) . "\n";
    }
    push @parts, "  </svg>\n";
    return join( '', @parts );
}

sub render_generic_header {
    my ($p) = @_;
    my $namespace = out( def_( $p->get('_namespace'), 'govuk-generic' ) );
    return
        '<div class="'
      . $namespace
      . '-header'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n"
      . '  <div class="'
      . $namespace
      . '-header__container '
      . out( def_truthy( $p->get('containerClasses'), 'govuk-width-container' ) )
      . "\">\n"
      . '    <div class="'
      . $namespace
      . "-header__logo\">\n"
      . '      <a href="'
      . out( def_truthy( $p->get('url'), '/' ) )
      . '" class="'
      . $namespace
      . "-header__homepage-link\">\n"
      . '        '
      . content( $p, 'logoHtml', 'logoText' ) . "\n"
      . "      </a>\n    </div>\n  </div>\n</div>";
}

sub render_header {
    my ($p) = @_;
    my $logo = render_logo(
        new_params(
            'classes',       'govuk-header__logotype',
            'ariaLabelText', 'GOV.UK',
        )
    );
    my $logo_content = '  ' . trim($logo) . "\n";
    my $product_name = $p->get('productName');
    if ( truthy($product_name) ) {
        $logo_content .=
          '<span class="govuk-header__product-name">' . out($product_name) . '</span>';
    }

    return render_generic_header(
        new_params(
            '_namespace',       'govuk',
            'logoHtml',         _safe( indent( $logo_content, 8, 0 ) ),
            'url',              def_truthy( $p->get('homepageUrl'), '//gov.uk' ),
            'containerClasses', $p->get('containerClasses'),
            'classes',          $p->get('classes'),
            'attributes',       $p->get('attributes'),
        )
    );
}

sub render_footer {
    my ($p) = @_;
    my @parts;
    push @parts,
        '<div class="govuk-footer'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n";
    push @parts,
        '  <div class="govuk-width-container'
      . classes_if( $p->get('containerClasses') ) . '">';
    push @parts,
      render_logo(
        new_params( 'classes', 'govuk-footer__crown', 'useLogotype', $FALSE ) );
    push @parts, "\n";

    my @navigation = @{ items( $p->get('navigation') ) };
    if ( @navigation > 0 ) {
        push @parts, qq{      <div class="govuk-footer__navigation">\n};
        for my $nav (@navigation) {
            push @parts,
                '          <div class="govuk-footer__section govuk-grid-column-'
              . out( def_truthy( get( $nav, 'width' ), 'full' ) )
              . "\">\n";
            push @parts,
                '            <h2 class="govuk-footer__heading govuk-heading-m">'
              . out( get( $nav, 'title' ) )
              . "</h2>\n";
            my @links = @{ items( get( $nav, 'items' ) ) };
            if ( @links > 0 ) {
                my $list_classes = '';
                my $columns      = get( $nav, 'columns' );
                if ( truthy($columns) ) {
                    $list_classes =
                      ' govuk-footer__list--columns-' . escape( str_value($columns) );
                }
                push @parts,
                    '              <ul class="govuk-footer__list'
                  . $list_classes
                  . "\">\n";
                for my $link (@links) {
                    if ( !truthy( get( $link, 'href' ) ) || !truthy( get( $link, 'text' ) ) ) {
                        next;
                    }
                    push @parts,
                      qq{                    <li class="govuk-footer__list-item">\n};
                    push @parts,
                        '                      <a class="govuk-footer__link" href="'
                      . out( get( $link, 'href' ) ) . '"'
                      . Attributes( get( $link, 'attributes' ) ) . ">\n";
                    push @parts,
                      '                        ' . out( get( $link, 'text' ) ) . "\n";
                    push @parts,
                      "                      </a>\n                    </li>\n";
                }
                push @parts, "              </ul>\n";
            }
            push @parts, "          </div>\n";
        }
        push @parts, "      </div>\n";
        push @parts, qq{      <hr class="govuk-footer__section-break">\n};
    }

    push @parts, qq{    <div class="govuk-footer__meta">\n};
    push @parts,
      qq{      <div class="govuk-footer__meta-item govuk-footer__meta-item--grow">\n};

    my $meta = $p->get('meta');
    if ( truthy($meta) ) {
        push @parts,
            '        <h2 class="govuk-visually-hidden">'
          . out( def_truthy( get( $meta, 'visuallyHiddenTitle' ), 'Support links' ) )
          . "</h2>\n";
        my @links = @{ items( get( $meta, 'items' ) ) };
        if ( @links > 0 ) {
            push @parts, qq{        <ul class="govuk-footer__inline-list">\n};
            for my $link (@links) {
                push @parts, qq{          <li class="govuk-footer__inline-list-item">\n};
                push @parts,
                    '            <a class="govuk-footer__link" href="'
                  . out( get( $link, 'href' ) ) . '"'
                  . Attributes( get( $link, 'attributes' ) ) . ">\n";
                push @parts, '              ' . out( get( $link, 'text' ) ) . "\n";
                push @parts, "            </a>\n          </li>\n";
            }
            push @parts, "        </ul>\n";
        }
        if ( truthy( get( $meta, 'text' ) ) || truthy( get( $meta, 'html' ) ) ) {
            push @parts, qq{        <div class="govuk-footer__meta-custom">\n};
            push @parts,
              '          ' . content_indent( $meta, 'html', 'text', 10 ) . "\n";
            push @parts, "        </div>\n";
        }
    }

    # contentLicence: Undefined is not None; JSON null is None (undef).
    my $licence = $p->get('contentLicence');
    if ( defined $licence ) {
        push @parts, '          ' . $FOOTER_LICENCE_LOGO . "\n";
        push @parts, qq{          <span class="govuk-footer__licence-description">\n};
        if ( truthy( get( $licence, 'html' ) ) || truthy( get( $licence, 'text' ) ) ) {
            push @parts,
              '            ' . content_indent( $licence, 'html', 'text', 12 ) . "\n";
        }
        else {
            push @parts,
                "            All content is available under the\n"
              . "            <a\n"
              . "              class=\"govuk-footer__link\"\n"
              . "              href=\"https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/\"\n"
              . "              rel=\"license\"\n"
              . "            >Open Government Licence v3.0</a>, except where otherwise stated\n";
        }
        push @parts, "          </span>\n";
    }

    push @parts, "      </div>\n";
    push @parts, qq{      <div class="govuk-footer__meta-item">\n};
    push @parts,
        "        <a\n"
      . "          class=\"govuk-footer__link govuk-footer__copyright-logo\"\n"
      . '          href="'
      . $FOOTER_COPYRIGHT_HREF
      . "\"\n        >\n";
    my $copyright_ = $p->get('copyright');
    if ( truthy( get( $copyright_, 'html' ) ) || truthy( get( $copyright_, 'text' ) ) ) {
        push @parts,
          '          ' . content_indent( $copyright_, 'html', 'text', 10 ) . "\n";
    }
    else {
        push @parts, "          \x{00a9} Crown copyright\n";
    }
    push @parts, "        </a>\n      </div>\n";
    push @parts, "    </div>\n  </div>\n</div>";
    return join( '', @parts );
}

sub render_breadcrumbs {
    my ($p) = @_;
    my $class_names = 'govuk-breadcrumbs';
    my $classes     = $p->get('classes');
    if ( truthy($classes) ) {
        $class_names .= ' ' . str_value($classes);
    }
    if ( truthy( $p->get('collapseOnMobile') ) ) {
        $class_names .= ' govuk-breadcrumbs--collapse-on-mobile';
    }

    my @parts;
    push @parts,
        '<nav class="'
      . escape($class_names) . '"'
      . Attributes( $p->get('attributes') )
      . ' aria-label="'
      . out( def_( $p->get('labelText'), 'Breadcrumb' ) )
      . "\">\n";
    push @parts, qq{  <ol class="govuk-breadcrumbs__list">\n};
    for my $item ( @{ items( $p->get('items') ) } ) {
        my $href = get( $item, 'href' );
        if ( truthy($href) ) {
            push @parts, qq{    <li class="govuk-breadcrumbs__list-item">\n};
            push @parts,
                '      <a class="govuk-breadcrumbs__link" href="'
              . out($href) . '"'
              . Attributes( get( $item, 'attributes' ) ) . '>'
              . content( $item, 'html', 'text' )
              . "</a>\n";
            push @parts, "    </li>\n";
        }
        else {
            push @parts,
                '    <li class="govuk-breadcrumbs__list-item" aria-current="page">'
              . content( $item, 'html', 'text' )
              . "</li>\n";
        }
    }
    push @parts, "  </ol>\n</nav>";
    return join( '', @parts );
}

sub render_language_navigation {
    my ($p) = @_;
    my @parts;
    push @parts,
        '<nav class="govuk-language-navigation'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ' aria-label="'
      . out( def_( $p->get('ariaLabel'), 'Language' ) )
      . "\">\n";
    push @parts, qq{  <ul class="govuk-language-navigation__list">\n};

    for my $item ( @{ items( $p->get('items') ) } ) {
        my $href = get( $item, 'href' );
        push @parts, qq{    <li class="govuk-language-navigation__list-item">\n};
        if ( truthy( get( $item, 'current' ) ) || !truthy($href) ) {
            push @parts,
                '      <span class="govuk-language-navigation__text'
              . classes_if( get( $item, 'classes' ) )
              . "\"\n        aria-current=\"true\""
              . attribute_if( 'lang', get( $item, 'lang' ) )
              . attribute_if( 'dir',  get( $item, 'dir' ) )
              . Attributes( get( $item, 'attributes' ) ) . '>'
              . content( $item, 'html', 'text' )
              . "</span>\n";
        }
        else {
            my $href_lang = get( $item, 'hrefLang' );
            if ( !truthy($href_lang) ) {
                $href_lang = get( $item, 'lang' );
            }
            push @parts,
                '      <a class="govuk-language-navigation__link'
              . classes_if( get( $item, 'classes' ) )
              . '" href="'
              . out($href)
              . '" rel="alternate"'
              . attribute_if( 'lang',     get( $item, 'lang' ) )
              . attribute_if( 'hreflang', $href_lang )
              . attribute_if( 'dir',      get( $item, 'dir' ) )
              . Attributes( get( $item, 'attributes' ) ) . '>'
              . content( $item, 'html', 'text' );
            my $description = get( $item, 'languageDescriptionText' );
            if ( truthy($description) ) {
                push @parts,
                    '<span class="govuk-visually-hidden"> '
                  . out($description)
                  . '</span>';
            }
            push @parts, "      </a>\n";
        }
        push @parts, "    </li>\n";
    }

    push @parts, "  </ul>\n</nav>";
    return join( '', @parts );
}

sub render_service_navigation {
    my ($p) = @_;
    my $slots            = $p->get('slots');
    my $menu_button_text = def_truthy( $p->get('menuButtonText'), 'Menu' );
    my $navigation_id    = out( def_truthy( $p->get('navigationId'), 'navigation' ) );

    my $end_slot      = get( $slots, 'end' );
    my $end_slot_html = get( $end_slot, 'html' );
    if ( _is_str($end_slot) ) {
        $end_slot_html = $end_slot;
    }
    my $end_slot_is_object = _is_params($end_slot);
    my $end_slot_inline =
      !!( $end_slot_is_object && loose_eq( $end_slot->get('align'), 'inline' ) );

    my $common_attributes =
        'class="govuk-service-navigation'
      . classes_if( $p->get('classes') ) . "\"\n"
      . 'data-module="govuk-service-navigation"'
      . Attributes( $p->get('attributes') ) . "\n";

    my @inner;
    push @inner,
        '  <div class="govuk-width-container'
      . flag_if( ' govuk-service-navigation__inlining-container', $end_slot_inline )
      . "\">\n\n    ";
    my $start = get( $slots, 'start' );
    if ( truthy($start) ) {
        push @inner, str_value($start);
    }
    push @inner, qq{<div class="govuk-service-navigation__container">\n      \n};

    my $service_name = $p->get('serviceName');
    if ( truthy($service_name) ) {
        push @inner, qq{        <span class="govuk-service-navigation__service-name">\n};
        my $service_url = $p->get('serviceUrl');
        if ( truthy($service_url) ) {
            push @inner,
                '            <a href="'
              . out($service_url)
              . "\" class=\"govuk-service-navigation__link\">\n";
            push @inner,
              '              ' . out($service_name) . "\n            </a>\n";
        }
        else {
            push @inner,
                '            <span class="govuk-service-navigation__text">'
              . out($service_name)
              . "</span>\n";
        }
        push @inner, "        </span>\n";
    }
    push @inner, "\n      \n";

    my @navigation_items;
    for my $item ( @{ items( $p->get('navigation') ) } ) {
        if ( truthy($item) ) {
            push @navigation_items, $item;
        }
    }
    my $collapse = !!truthy(
        def_(
            $p->get('collapseNavigationOnMobile'),
            ( @navigation_items > 1 ) ? $TRUE : $FALSE
        )
    );

    my $navigation_start = get( $slots, 'navigationStart' );
    my $navigation_end   = get( $slots, 'navigationEnd' );
    if (   @navigation_items > 0
        || truthy($navigation_start)
        || truthy($navigation_end) )
    {
        push @inner,
            '        <nav aria-label="'
          . out( def_truthy( $p->get('navigationLabel'), $menu_button_text ) )
          . '" class="govuk-service-navigation__wrapper'
          . classes_if( $p->get('navigationClasses') )
          . "\">\n";
        if ($collapse) {
            my $menu_button_label = $p->get('menuButtonLabel');
            my $aria_label        = '';
            if ( truthy($menu_button_label)
                && !loose_eq( $menu_button_label, $menu_button_text ) )
            {
                $aria_label = ' aria-label="' . out($menu_button_label) . '"';
            }
            push @inner,
                '          <button type="button" class="govuk-service-navigation__toggle '
              . 'govuk-js-service-navigation-toggle" aria-controls="'
              . $navigation_id . '"'
              . $aria_label
              . " hidden aria-hidden=\"true\">\n";
            push @inner,
              '            ' . out($menu_button_text) . "\n          </button>\n";
        }
        push @inner,
            "\n          <ul class=\"govuk-service-navigation__list\" id=\""
          . $navigation_id
          . "\" >\n\n            ";
        if ( truthy($navigation_start) ) {
            push @inner, str_value($navigation_start);
        }
        push @inner, "\n";

        for my $item (@navigation_items) {
            my $active =
              !!( truthy( get( $item, 'active' ) ) || truthy( get( $item, 'current' ) ) );
            my $link_inner;
            if ($active) {
                $link_inner =
                    "\n                                    \n"
                  . '                  <strong class="govuk-service-navigation__active-fallback">'
                  . content( $item, 'html', 'text' )
                  . "</strong>\n";
            }
            else {
                $link_inner =
                    "\n                                    \n"
                  . content( $item, 'html', 'text' );
            }

            my $aria_current = '';
            if ($active) {
                my $value = 'true';
                if ( truthy( get( $item, 'current' ) ) ) {
                    $value = 'page';
                }
                $aria_current = ' aria-current="' . $value . '"';
            }

            push @inner, "              \n";
            push @inner,
                '              <li class="govuk-service-navigation__item'
              . flag_if( ' govuk-service-navigation__item--active', $active )
              . "\">\n";
            my $href = get( $item, 'href' );
            if ( truthy($href) ) {
                push @inner,
                    '                  <a class="govuk-service-navigation__link" href="'
                  . out($href) . '"'
                  . $aria_current
                  . Attributes( get( $item, 'attributes' ) ) . '>'
                  . $link_inner
                  . "\n                  </a>\n";
            }
            elsif ( truthy( get( $item, 'html' ) ) || truthy( get( $item, 'text' ) ) ) {
                push @inner,
                    '                  <span class="govuk-service-navigation__text"'
                  . $aria_current . '>'
                  . $link_inner
                  . "\n                  </span>\n";
            }
            push @inner, "              </li>\n\n";
        }

        push @inner, '            ';
        if ( truthy($navigation_end) ) {
            push @inner, str_value($navigation_end);
        }
        push @inner, "</ul>\n        </nav>\n";
    }

    push @inner, "    </div>\n\n    ";
    if ( truthy($end_slot_html) ) {
        push @inner, str_value($end_slot_html);
    }
    push @inner, "</div>\n";

    if (   truthy( $p->get('serviceName') )
        || truthy( get( $slots, 'start' ) )
        || truthy($end_slot_html) )
    {
        return
            '  <section aria-label="'
          . out( def_( $p->get('ariaLabel'), 'Service information' ) ) . '" '
          . $common_attributes
          . ">\n    "
          . join( '', @inner )
          . "\n  </section>\n";
    }
    return '  <div ' . $common_attributes . ">\n    " . join( '', @inner ) . "\n  </div>\n";
}

sub render_pagination {
    my ($p) = @_;
    my ( $previous, $next_ ) = ( $p->get('previous'), $p->get('next') );
    my $block_level =
      !!( !truthy( $p->get('items') ) && ( truthy($next_) || truthy($previous) ) );

    my @parts;
    push @parts,
        '<nav class="govuk-pagination'
      . flag_if( ' govuk-pagination--block', $block_level )
      . classes_if( $p->get('classes') )
      . '" aria-label="'
      . out( def_truthy( $p->get('landmarkLabel'), 'Pagination' ) ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n";

    if ( truthy($previous) && truthy( get( $previous, 'href' ) ) ) {
        push @parts,
          _pagination_arrow_link( $previous, 'prev', $block_level,
            _pagination_link_label( $previous, 'Previous' ) );
    }

    my $entries = $p->get('items');
    if ( truthy($entries) ) {
        push @parts, qq{  <ul class="govuk-pagination__list">\n};
        for my $item ( @{ items($entries) } ) {
            if ( !defined($item) || nj_length($item) == 0 ) {
                next;
            }
            push @parts,
              '      ' . indent( _pagination_page_item($item), 2, 0 ) . "\n";
        }
        push @parts, "  </ul>\n";
    }

    if ( truthy($next_) && truthy( get( $next_, 'href' ) ) ) {
        push @parts,
          _pagination_arrow_link( $next_, 'next', $block_level,
            _pagination_link_label( $next_, 'Next' ) );
    }

    push @parts, '</nav>';
    return join( '', @parts );
}

sub _pagination_link_label {
    my ( $link, $fallback ) = @_;
    my ( $html, $text ) = ( get( $link, 'html' ), get( $link, 'text' ) );
    if ( truthy($html) ) {
        return trim( indent( trim( str_value($html) ), 8, 0 ) );
    }
    if ( truthy($text) ) {
        return out($text);
    }
    return $fallback . '<span class="govuk-visually-hidden"> page</span>';
}

sub _pagination_arrow_link {
    my ( $link, $kind, $block_level, $label ) = @_;
    my $arrow = $PAGINATION_ARROW_NEXT;
    if ( $kind eq 'prev' ) {
        $arrow = $PAGINATION_ARROW_PREVIOUS;
    }

    my @parts;
    push @parts, '  <div class="govuk-pagination__' . $kind . "\">\n";
    push @parts,
        '    <a class="govuk-link govuk-pagination__link" href="'
      . out( get( $link, 'href' ) )
      . '" rel="'
      . $kind . '"'
      . Attributes( get( $link, 'attributes' ) ) . ">\n";
    if ( $block_level || $kind eq 'prev' ) {
        push @parts, indent( $arrow, 4, 1 ) . "\n";
    }
    my $label_text = get( $link, 'labelText' );
    push @parts,
        '      <span class="govuk-pagination__link-title'
      . flag_if( ' govuk-pagination__link-title--decorated',
        ( $block_level && !truthy($label_text) ) )
      . "\">\n        "
      . $label
      . "\n      </span>\n";
    if ( truthy($label_text) && $block_level ) {
        push @parts, qq{      <span class="govuk-visually-hidden">:</span>\n};
        push @parts,
            '      <span class="govuk-pagination__link-label">'
          . out($label_text)
          . "</span>\n";
    }
    if ( !$block_level && $kind eq 'next' ) {
        push @parts, indent( $arrow, 4, 1 ) . "\n";
    }
    push @parts, "    </a>\n  </div>\n";
    return join( '', @parts );
}

sub _pagination_page_item {
    my ($item) = @_;
    my @parts;
    push @parts,
        '<li class="govuk-pagination__item'
      . flag_if( ' govuk-pagination__item--current',  get( $item, 'current' ) )
      . flag_if( ' govuk-pagination__item--ellipsis', get( $item, 'ellipsis' ) )
      . "\">\n";
    if ( truthy( get( $item, 'ellipsis' ) ) ) {
        push @parts, "    &ctdot;\n";
    }
    else {
        push @parts,
            '    <a class="govuk-link govuk-pagination__link" href="'
          . out( get( $item, 'href' ) )
          . '" aria-label="'
          . out(
            def_(
                get( $item, 'visuallyHiddenText' ),
                'Page ' . str_value( get( $item, 'number' ) )
            )
          ) . '"'
          . flag_if( ' aria-current="page"', get( $item, 'current' ) )
          . Attributes( get( $item, 'attributes' ) ) . ">\n";
        push @parts, '      ' . out( get( $item, 'number' ) ) . "\n    </a>\n";
    }
    push @parts, '  </li>';
    return join( '', @parts );
}

sub render_cookie_banner {
    my ($p) = @_;
    my @parts;
    push @parts,
        '<div class="govuk-cookie-banner'
      . classes_if( $p->get('classes') )
      . '" data-nosnippet role="region" aria-label="'
      . out( def_truthy( $p->get('ariaLabel'), 'Cookie banner' ) ) . '"'
      . flag_if( ' hidden', $p->get('hidden') )
      . Attributes( $p->get('attributes') ) . ">\n";

    for my $message ( @{ items( $p->get('messages') ) } ) {
        push @parts,
            '  <div class="govuk-cookie-banner__message'
          . classes_if( get( $message, 'classes' ) )
          . ' govuk-width-container"'
          . attribute_if( 'role', get( $message, 'role' ) )
          . Attributes( get( $message, 'attributes' ) )
          . flag_if( ' hidden', get( $message, 'hidden' ) )
          . ">\n\n";
        push @parts, qq{    <div class="govuk-grid-row">\n};
        push @parts, qq{      <div class="govuk-grid-column-two-thirds">\n};
        if ( truthy( get( $message, 'headingHtml' ) ) || truthy( get( $message, 'headingText' ) ) ) {
            push @parts,
              qq{        <h2 class="govuk-cookie-banner__heading govuk-heading-m">\n};
            push @parts,
                '          '
              . content_indent( $message, 'headingHtml', 'headingText', 10 )
              . "\n";
            push @parts, "        </h2>\n";
        }
        push @parts, qq{        <div class="govuk-cookie-banner__content">\n};
        my ( $html, $text ) = ( get( $message, 'html' ), get( $message, 'text' ) );
        if ( truthy($html) ) {
            push @parts,
              '          ' . indent( trim( str_value($html) ), 10, 0 ) . "\n";
        }
        elsif ( truthy($text) ) {
            push @parts, '          <p class="govuk-body">' . out($text) . "</p>\n";
        }
        push @parts, "        </div>\n      </div>\n    </div>\n\n";

        my $actions = items( get( $message, 'actions' ) );
        # Only render the button group when ``actions`` was supplied as an array
        # (including empty). Missing actions must not emit an empty group.
        my $raw_actions = get( $message, 'actions' );
        if ( ref($raw_actions) eq 'ARRAY' ) {
            push @parts, qq{    <div class="govuk-button-group">\n};
            for my $action ( @{$actions} ) {
                push @parts,
                    '      '
                  . indent( trim( _cookie_banner_action($action) ), 6, 0 )
                  . "\n";
            }
            push @parts, "    </div>\n";
        }

        push @parts, "\n  </div>\n";
    }

    push @parts, '</div>';
    return join( '', @parts );
}

sub _cookie_banner_action {
    my ($action) = @_;
    my $href = get( $action, 'href' );
    if ( !truthy($href) || str_value( get( $action, 'type' ) ) eq 'button' ) {
        return render_button(
            new_params(
                'text',       get( $action, 'text' ),
                'type',       def_truthy( get( $action, 'type' ), 'button' ),
                'name',       get( $action, 'name' ),
                'value',      get( $action, 'value' ),
                'classes',    get( $action, 'classes' ),
                'href',       $href,
                'attributes', get( $action, 'attributes' ),
            )
        );
    }
    return
        '<a class="govuk-link'
      . classes_if( get( $action, 'classes' ) )
      . '" href="'
      . out($href) . '"'
      . Attributes( get( $action, 'attributes' ) ) . '>'
      . out( get( $action, 'text' ) ) . '</a>';
}

1;
