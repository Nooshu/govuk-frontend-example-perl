package Govuk::Components::Text;

# Ports for text components (inset-text, warning-text, tag, ...).
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/components_text.py.

use v5.34;
use warnings;
use experimental 'signatures';

use Exporter 'import';

use Govuk::Attributes qw(
  Attributes
  attribute_if
  classes_if
  content
  content_indent
  flag_if
);
use Govuk::Components::Button qw(render_button);
use Govuk::Nunjucks qw(
  concat_if
  contains
  def_
  def_truthy
  escape
  get
  heading
  indent
  items
  out
  str_value
  trim
  truthy
);
use Govuk::Params qw(new_params);

our $VERSION = '0.01';

our @EXPORT_OK = qw(
  render_back_link
  render_skip_link
  render_hint
  render_inset_text
  render_tag
  render_warning_text
  render_error_message
  render_details
  render_label
  render_panel
  render_phase_banner
  render_feedback
  render_fieldset
);
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

sub render_back_link ($p) {
    my $text = out( def_truthy( $p->get('text'), 'Back' ) );
    my $html = $p->get('html');
    $text = str_value($html) if truthy($html);
    return
        '<a href="'
      . out( def_truthy( $p->get('href'), '#' ) )
      . '" class="govuk-back-link'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . '>'
      . $text . '</a>';
}

sub render_skip_link ($p) {
    return
        '<a href="'
      . out( def_truthy( $p->get('href'), '#content' ) )
      . '" class="govuk-skip-link'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ' data-module="govuk-skip-link">'
      . content( $p, 'html', 'text' ) . '</a>';
}

sub render_hint ($p) {
    return
        '<div'
      . attribute_if( 'id', $p->get('id') )
      . ' class="govuk-hint'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ">\n  "
      . content_indent( $p, 'html', 'text', 2 )
      . "\n</div>";
}

sub render_inset_text ($p) {
    return
        '<div'
      . attribute_if( 'id', $p->get('id') )
      . ' class="govuk-inset-text'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ">\n  "
      . content_indent( $p, 'html', 'text', 2 )
      . "\n</div>";
}

sub render_tag ( $p = undef ) {
    $p = Govuk::Params->new unless defined $p;
    return
        '<strong class="govuk-tag'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ">\n  "
      . content_indent( $p, 'html', 'text', 2 )
      . "\n</strong>";
}

sub render_warning_text ($p) {
    return
        '<div class="govuk-warning-text'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n"
      . '  <span class="govuk-warning-text__icon" aria-hidden="true">!</span>' . "\n"
      . '  <strong class="govuk-warning-text__text">' . "\n"
      . '    <span class="govuk-visually-hidden">'
      . out( def_truthy( $p->get('iconFallbackText'), 'Warning' ) )
      . "</span>\n"
      . '    '
      . content( $p, 'html', 'text' ) . "\n"
      . "  </strong>\n</div>";
}

sub render_error_message ($p) {
    my $visually_hidden = def_( $p->get('visuallyHiddenText'), 'Error' );
    my $message         = content_indent( $p, 'html', 'text', 2 );

    my @parts;
    push @parts,
        '<p'
      . attribute_if( 'id', $p->get('id') )
      . ' class="govuk-error-message'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ">\n";
    if ( truthy($visually_hidden) ) {
        push @parts,
            '  <span class="govuk-visually-hidden">'
          . out($visually_hidden)
          . ':</span> '
          . $message . "\n";
    }
    else {
        push @parts, '  ' . $message . "\n";
    }
    push @parts, '</p>';
    return join '', @parts;
}

sub render_details ($p) {
    return
        '<details'
      . attribute_if( 'id', $p->get('id') )
      . ' class="govuk-details'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . flag_if( ' open', $p->get('open') ) . ">\n"
      . '  <summary class="govuk-details__summary">' . "\n"
      . '    <span class="govuk-details__summary-text">' . "\n"
      . '      '
      . content_indent( $p, 'summaryHtml', 'summaryText', 6 ) . "\n"
      . "    </span>\n  </summary>\n"
      . '  <div class="govuk-details__text">' . "\n"
      . '    '
      . content( $p, 'html', 'text' ) . "\n"
      . "  </div>\n</details>";
}

sub render_label ($p) {
    return '' if !truthy( $p->get('html') ) && !truthy( $p->get('text') );
    my $label =
        '<label class="govuk-label'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . attribute_if( 'for', $p->get('for') )
      . ">\n  "
      . content_indent( $p, 'html', 'text', 2 )
      . "\n</label>\n";

    if ( truthy( $p->get('isPageHeading') ) ) {
        return
            '<h1 class="govuk-label-wrapper">' . "\n  "
          . indent( trim($label), 2, 0 )
          . "\n</h1>\n";
    }
    return trim($label) . "\n";
}

sub _panel_action ($action) {
    my $href = get( $action, 'href' );
    if ( !truthy($href) || str_value( get( $action, 'type' ) ) eq 'button' ) {
        return render_button(
            new_params(
                'text',
                get( $action, 'text' ),
                'type',
                def_truthy( get( $action, 'type' ), 'button' ),
                'classes',
                'govuk-button--inverse' . concat_if( ' ', get( $action, 'classes' ) ),
                'href',
                $href,
                'attributes',
                get( $action, 'attributes' ),
            )
        );
    }
    return
        '<a class="govuk-link govuk-link--inverse'
      . classes_if( get( $action, 'classes' ) )
      . '" href="'
      . out($href) . '"'
      . Attributes( get( $action, 'attributes' ) ) . '>'
      . out( get( $action, 'text' ) ) . '</a>';
}

sub render_panel ($p) {
    my $classes      = $p->get('classes');
    my $interruption = ( truthy($classes) && contains( 'govuk-panel--interruption', $classes ) ) ? 1 : 0;
    my $level        = heading( $p->get('headingLevel'), '1' );

    my @parts;
    push @parts, '<div class="govuk-panel';
    push @parts, ' govuk-panel--confirmation' unless $interruption;
    push @parts,
      classes_if($classes) . '"' . Attributes( $p->get('attributes') ) . ">\n";
    push @parts,
        '  <h'
      . $level
      . ' class="govuk-panel__title">'
      . "\n    "
      . content( $p, 'titleHtml', 'titleText' )
      . "\n  </h"
      . $level . ">\n";

    if ( truthy( $p->get('html') ) || truthy( $p->get('text') ) ) {
        push @parts,
            '  <div class="govuk-panel__body">' . "\n    "
          . content_indent( $p, 'html', 'text', 4 )
          . "\n  </div>\n";
    }

    my $actions = $p->get('actions');
    if ( $interruption && truthy($actions) ) {
        push @parts,
            '  <div class="govuk-panel__actions'
          . classes_if( get( $actions, 'classes' ) ) . '"'
          . Attributes( get( $actions, 'attributes' ) ) . '>';
        my $entries = items( get( $actions, 'items' ) );
        if ( @$entries > 0 ) {
            push @parts, '<div class="govuk-button-group">' . "\n";
            for my $action (@$entries) {
                push @parts,
                  '      ' . indent( trim( _panel_action($action) ), 6, 0 ) . "\n";
            }
            push @parts, '    </div>';
        }
        push @parts, "</div>\n";
    }

    push @parts, '</div>';
    return join '', @parts;
}

sub render_phase_banner ($p) {
    my $tag      = $p->get('tag');
    my $tag_html = render_tag(
        new_params(
            'text',
            get( $tag, 'text' ),
            'html',
            get( $tag, 'html' ),
            'classes',
            'govuk-phase-banner__content__tag' . concat_if( ' ', get( $tag, 'classes' ) ),
        )
    );
    return
        '<div class="govuk-phase-banner govuk-width-container'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n"
      . '  <p class="govuk-phase-banner__content">' . "\n"
      . '    '
      . indent( trim($tag_html), 4, 0 ) . "\n"
      . '    <span class="govuk-phase-banner__text">' . "\n"
      . '      '
      . content_indent( $p, 'html', 'text', 6 ) . "\n"
      . "    </span>\n  </p>\n</div>";
}

sub render_feedback ($p) {
    my $level = heading( $p->get('headingLevel'), '2' );

    my @parts;
    push @parts,
        '<div class="govuk-feedback govuk-width-container'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n";
    push @parts, '  <div class="govuk-grid-row">' . "\n";
    push @parts, '    <div class="govuk-grid-column-two-thirds">' . "\n";
    push @parts,
        '      <h'
      . $level
      . ' class="govuk-feedback__title">'
      . "\n        "
      . content( $p, 'titleHtml', 'titleText' )
      . "\n      </h"
      . $level . ">\n";

    my ( $html, $text ) = ( $p->get('html'), $p->get('text') );
    if ( truthy($html) || truthy($text) ) {
        push @parts, '        <div class="govuk-feedback__body">' . "\n";
        if ( truthy($html) ) {
            push @parts,
              '            ' . indent( trim( str_value($html) ), 4, 0 ) . "\n";
        }
        elsif ( truthy($text) ) {
            push @parts, '            <p class="govuk-body">' . "\n";
            push @parts,
                '              '
              . escape( indent( trim( str_value($text) ), 6, 0 ) )
              . "\n";
            push @parts, "            </p>\n";
        }
        push @parts, "        </div>\n";
    }

    push @parts, "    </div>\n  </div>\n</div>";
    return join '', @parts;
}

sub render_fieldset ($p) {
    my @parts;
    push @parts,
        '<fieldset class="govuk-fieldset'
      . classes_if( $p->get('classes') ) . '"'
      . attribute_if( 'role',             $p->get('role') )
      . attribute_if( 'aria-describedby', $p->get('describedBy') )
      . Attributes( $p->get('attributes') ) . ">\n";

    my $legend = $p->get('legend');
    if ( truthy( get( $legend, 'html' ) ) || truthy( get( $legend, 'text' ) ) ) {
        push @parts,
            '  <legend class="govuk-fieldset__legend'
          . classes_if( get( $legend, 'classes' ) )
          . '">' . "\n";
        if ( truthy( get( $legend, 'isPageHeading' ) ) ) {
            push @parts, '    <h1 class="govuk-fieldset__heading">' . "\n";
            push @parts,
              '      ' . content_indent( $legend, 'html', 'text', 6 ) . "\n";
            push @parts, "    </h1>\n";
        }
        else {
            push @parts,
              '    ' . content_indent( $legend, 'html', 'text', 4 ) . "\n";
        }
        push @parts, "  </legend>\n";
    }

    my $html = $p->get('html');
    push @parts, '  ' . str_value($html) . "\n" if truthy($html);

    push @parts, '</fieldset>';
    return join '', @parts;
}

1;

__END__

=head1 NAME

Govuk::Components::Text - text-oriented GOV.UK Frontend component renderers.

=cut
