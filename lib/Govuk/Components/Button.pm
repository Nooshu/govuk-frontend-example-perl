package Govuk::Components::Button;

# Ports for button-related Frontend components.
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/components_button.py.

use v5.34;
use warnings;
use experimental 'signatures';

use Exporter 'import';

use Govuk::Attributes qw(Attributes attribute_if classes_if flag_if);
use Govuk::Nunjucks qw(
  def_truthy
  escape
  indent
  is_undefined
  out
  str_value
  trim
  truthy
);
use Govuk::Params qw(new_params safe);

our $VERSION = '0.01';

our @EXPORT_OK = qw(
  render_button
  render_exit_this_page
  START_ICON
  EXIT_THIS_PAGE_DEFAULT_HTML
);
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

# The leading newline is part of the upstream macro's output.
use constant START_ICON => "\n"
  . '  <svg class="govuk-button__start-icon" xmlns="http://www.w3.org/2000/svg" '
  . 'width="17.5" height="19" viewBox="0 0 33 40" aria-hidden="true" focusable="false">' . "\n"
  . '    <path fill="currentColor" d="M0 0h13l20 20-20 20H0l20-20z"/>' . "\n"
  . '  </svg>';

# Trailing newline matches the captured `{% set %}` block upstream.
use constant EXIT_THIS_PAGE_DEFAULT_HTML =>
  '  <span class="govuk-visually-hidden">Emergency</span> Exit this page' . "\n";

sub render_button ($p) {
    my $class_names = 'govuk-button';
    my $classes     = $p->get('classes');
    $class_names .= ' ' . str_value($classes) if truthy($classes);
    my $start_button = truthy( $p->get('isStartButton') );
    $class_names .= ' govuk-button--start' if $start_button;

    my $common_attributes =
        ' class="'
      . escape($class_names)
      . '" data-module="govuk-button"'
      . Attributes( $p->get('attributes') )
      . attribute_if( 'id', $p->get('id') );

    my $html = $p->get('html');
    my $text = out( $p->get('text') );
    if ( truthy($html) && $start_button ) {
        $text = '<span>' . trim( str_value($html) ) . '</span>';
    }
    elsif ( truthy($html) ) {
        $text = trim( str_value($html) );
    }

    my @parts;
    if ( truthy( $p->get('href') ) ) {
        push @parts,
            '<a href="'
          . out( $p->get('href') )
          . '" role="button" draggable="false"'
          . $common_attributes
          . ">\n  "
          . indent( $text, 2, 0 );
    }
    else {
        push @parts,
            '<button type="'
          . out( def_truthy( $p->get('type'), 'submit' ) ) . '"'
          . attribute_if( 'value', $p->get('value') )
          . attribute_if( 'name',  $p->get('name') )
          . flag_if( ' disabled aria-disabled="true"', $p->get('disabled') );
        my $prevent_double_click = $p->get('preventDoubleClick');
        if ( !is_undefined($prevent_double_click) ) {
            push @parts,
              ' data-prevent-double-click="' . out($prevent_double_click) . '"';
        }
        push @parts, $common_attributes . ">\n  " . indent( $text, 2, 0 );
    }

    push @parts, START_ICON if $start_button;
    if ( truthy( $p->get('href') ) ) {
        push @parts, "\n</a>";
    }
    else {
        push @parts, "\n</button>";
    }
    return join '', @parts;
}

sub render_exit_this_page ($p) {
    my $html = $p->get('html');
    if ( !truthy($html) && !truthy( $p->get('text') ) ) {
        $html = safe(EXIT_THIS_PAGE_DEFAULT_HTML);
    }

    my $button = render_button(
        new_params(
            'html',
            $html,
            'text',
            $p->get('text'),
            'classes',
            'govuk-button--warning govuk-exit-this-page__button govuk-js-exit-this-page-button',
            'href',
            def_truthy( $p->get('redirectUrl'), 'https://www.bbc.co.uk/weather' ),
            'attributes',
            new_params( 'rel', 'nofollow noreferrer' ),
        )
    );

    return
        '<div'
      . attribute_if( 'id', $p->get('id') )
      . ' class="govuk-exit-this-page'
      . classes_if( $p->get('classes') )
      . '" data-module="govuk-exit-this-page"'
      . Attributes( $p->get('attributes') )
      . attribute_if( 'data-i18n.activated',           $p->get('activatedText') )
      . attribute_if( 'data-i18n.timed-out',           $p->get('timedOutText') )
      . attribute_if( 'data-i18n.press-two-more-times', $p->get('pressTwoMoreTimesText') )
      . attribute_if( 'data-i18n.press-one-more-time', $p->get('pressOneMoreTimeText') )
      . ">\n  "
      . indent( trim($button), 2, 0 )
      . "\n</div>";
}

1;

__END__

=head1 NAME

Govuk::Components::Button - button and exit-this-page renderers.

=cut
