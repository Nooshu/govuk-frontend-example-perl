package Govuk::Components::Lists;

# Ports for list-like components (table, task-list, summary-list, ...).
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/components_lists.py -- do not pretty-print
# the HTML: every whitespace character and attribute order is significant.

use v5.34;
use warnings;

use Exporter 'import';

# Pull helper functions into this package at compile time.
BEGIN {
    require Govuk::Params;
    require Govuk::Nunjucks;
    require Govuk::Attributes;
    require Govuk::Components::Text;

    my %import = (
        'Govuk::Params'   => [qw(Undefined)],
        'Govuk::Nunjucks' => [
            qw(def_ def_truthy escape get heading indent is_undefined items
              out str_value trim truthy)
        ],
        'Govuk::Attributes' => [
            qw(Attributes attribute_if classes_if content content_indent flag_if
              i18n_attributes)
        ],
        'Govuk::Components::Text' => [qw(render_tag)],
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
  render_accordion render_error_summary render_notification_banner
  render_summary_list render_table render_tabs render_task_list
);

# isinstance(value, Params)
sub _is_params {
    my ($value) = @_;
    return Govuk::Params::is_params($value);
}

sub render_accordion {
    my ($p) = @_;
    my @parts;
    push @parts,
        '<div class="govuk-accordion'
      . classes_if( $p->get('classes') )
      . '" data-module="govuk-accordion" id="'
      . out( $p->get('id') ) . '"'
      . i18n_attributes( 'hide-all-sections', $p->get('hideAllSectionsText'), Undefined() )
      . i18n_attributes( 'hide-section',      $p->get('hideSectionText'),     Undefined() )
      . i18n_attributes( 'hide-section-aria-label',
        $p->get('hideSectionAriaLabelText'), Undefined() )
      . i18n_attributes( 'show-all-sections', $p->get('showAllSectionsText'), Undefined() )
      . i18n_attributes( 'show-section',      $p->get('showSectionText'),     Undefined() )
      . i18n_attributes( 'show-section-aria-label',
        $p->get('showSectionAriaLabelText'), Undefined() );
    my $remember = $p->get('rememberExpanded');
    if ( !is_undefined($remember) ) {
        push @parts, ' data-remember-expanded="' . escape( str_value($remember) ) . '"';
    }
    push @parts, Attributes( $p->get('attributes') ) . ">\n";

    my $list = items( $p->get('items') );
    for my $index ( 0 .. $#{$list} ) {
        my $item = $list->[$index];
        if ( !truthy($item) ) {
            next;
        }
        push @parts, _accordion_item( $p, $item, $index + 1 );
    }

    push @parts, '</div>';
    return join( '', @parts );
}

sub _accordion_item {
    my ( $p, $item, $index ) = @_;
    my $level        = heading( $p->get('headingLevel'), '2' );
    my $id_          = out( $p->get('id') );
    my $position     = '' . $index;
    my $item_heading = get( $item, 'heading' );
    my $summary      = get( $item, 'summary' );
    my $item_content = get( $item, 'content' );

    my @parts;
    push @parts,
        '  <div class="govuk-accordion__section'
      . flag_if( ' govuk-accordion__section--expanded', get( $item, 'expanded' ) )
      . "\">\n";
    push @parts, qq{    <div class="govuk-accordion__section-header">\n};
    push @parts, '      <h' . $level . " class=\"govuk-accordion__section-heading\">\n";
    push @parts,
        '        <span class="govuk-accordion__section-button" id="'
      . $id_
      . '-heading-'
      . $position
      . "\">\n";
    push @parts,
      '          ' . content_indent( $item_heading, 'html', 'text', 8 ) . "\n";
    push @parts, "        </span>\n      </h" . $level . ">\n";
    if ( truthy( get( $summary, 'html' ) ) || truthy( get( $summary, 'text' ) ) ) {
        push @parts,
            '      <div class="govuk-accordion__section-summary govuk-body" id="'
          . $id_
          . '-summary-'
          . $position
          . "\">\n";
        push @parts,
          '        ' . content_indent( $summary, 'html', 'text', 8 ) . "\n";
        push @parts, "      </div>\n";
    }
    push @parts, "    </div>\n";
    push @parts,
        '    <div id="'
      . $id_
      . '-content-'
      . $position
      . "\" class=\"govuk-accordion__section-content\">\n";
    my ( $html, $text ) = ( get( $item_content, 'html' ), get( $item_content, 'text' ) );
    if ( truthy($html) ) {
        push @parts, '      ' . indent( trim( str_value($html) ), 6, 0 ) . "\n";
    }
    elsif ( truthy($text) ) {
        push @parts, qq{      <p class="govuk-body">\n};
        push @parts,
          '        ' . escape( indent( trim( str_value($text) ), 8, 0 ) ) . "\n";
        push @parts, "      </p>\n";
    }
    push @parts, "    </div>\n  </div>\n";
    return join( '', @parts );
}

sub render_error_summary {
    my ($p) = @_;
    my @parts;
    push @parts, '<div class="govuk-error-summary' . classes_if( $p->get('classes') ) . '"';
    my $auto_focus = $p->get('disableAutoFocus');
    if ( !is_undefined($auto_focus) ) {
        push @parts, ' data-disable-auto-focus="' . out($auto_focus) . '"';
    }
    push @parts,
      Attributes( $p->get('attributes') ) . ' data-module="govuk-error-summary">';

    push @parts, qq{\n  <div role="alert">\n};
    push @parts, qq{    <h2 class="govuk-error-summary__title">\n};
    push @parts,
      '      ' . content_indent( $p, 'titleHtml', 'titleText', 6 ) . "\n";
    push @parts, "    </h2>\n";
    push @parts, qq{    <div class="govuk-error-summary__body">\n};

    if ( truthy( $p->get('descriptionHtml') ) || truthy( $p->get('descriptionText') ) ) {
        push @parts,
            "      <p>\n        "
          . content_indent( $p, 'descriptionHtml', 'descriptionText', 8 )
          . "\n      </p>\n";
    }

    my @error_list = @{ items( $p->get('errorList') ) };
    if ( @error_list > 0 ) {
        push @parts, qq{        <ul class="govuk-list govuk-error-summary__list">\n};
        for my $item (@error_list) {
            push @parts, "          <li>\n";
            my $href = get( $item, 'href' );
            if ( truthy($href) ) {
                push @parts,
                    '            <a href="'
                  . out($href) . '"'
                  . Attributes( get( $item, 'attributes' ) ) . '>'
                  . content_indent( $item, 'html', 'text', 12 )
                  . "</a>\n";
            }
            else {
                push @parts,
                    '            '
                  . content_indent( $item, 'html', 'text', 10 )
                  . "\n";
            }
            push @parts, "          </li>\n";
        }
        push @parts, "        </ul>\n";
    }

    push @parts, "    </div>\n  </div>\n</div>";
    return join( '', @parts );
}

sub render_notification_banner {
    my ($p) = @_;
    my $success    = str_value( $p->get('type') ) eq 'success';
    my $type_class = '';
    if ($success) {
        $type_class = ' govuk-notification-banner--' . escape( str_value( $p->get('type') ) );
    }

    my $role = 'region';
    if ( truthy( $p->get('role') ) ) {
        $role = str_value( $p->get('role') );
    }
    elsif ($success) {
        $role = 'alert';
    }

    my $title;
    if ( truthy( $p->get('titleHtml') ) ) {
        $title = str_value( $p->get('titleHtml') );
    }
    elsif ( truthy( $p->get('titleText') ) ) {
        $title = out( $p->get('titleText') );
    }
    elsif ($success) {
        $title = 'Success';
    }
    else {
        $title = 'Important';
    }

    my $title_id =
      out( def_truthy( $p->get('titleId'), 'govuk-notification-banner-title' ) );
    my $level = out( def_truthy( $p->get('titleHeadingLevel'), '2' ) );

    my @parts;
    push @parts,
        '<div class="govuk-notification-banner'
      . $type_class
      . classes_if( $p->get('classes') )
      . '" role="'
      . escape($role)
      . '" aria-labelledby="'
      . $title_id
      . '" data-module="govuk-notification-banner"';
    my $auto_focus = $p->get('disableAutoFocus');
    if ( !is_undefined($auto_focus) ) {
        push @parts, ' data-disable-auto-focus="' . out($auto_focus) . '"';
    }
    push @parts, Attributes( $p->get('attributes') ) . ">\n";
    push @parts, qq{  <div class="govuk-notification-banner__header">\n};
    push @parts,
        '    <h'
      . $level
      . ' class="govuk-notification-banner__title" id="'
      . $title_id
      . "\">\n";
    push @parts, '      ' . $title . "\n    </h" . $level . ">\n  </div>\n";
    push @parts, qq{  <div class="govuk-notification-banner__content">\n};
    my ( $html, $text ) = ( $p->get('html'), $p->get('text') );
    if ( truthy($html) ) {
        push @parts, '    ' . indent( trim( str_value($html) ), 4, 0 ) . "\n";
    }
    elsif ( truthy($text) ) {
        push @parts, qq{    <p class="govuk-notification-banner__heading">\n};
        push @parts,
          '      ' . escape( indent( trim( str_value($text) ), 6, 0 ) ) . "\n";
        push @parts, "    </p>\n";
    }
    push @parts, "  </div>\n</div>";
    return join( '', @parts );
}

sub render_summary_list {
    my ($p) = @_;
    my $card       = $p->get('card');
    my $card_title = get( $card, 'title' );

    my $any_row_has_actions = '';
    for my $row ( @{ items( $p->get('rows') ) } ) {
        if ( nj_length( get( $row, 'actions', 'items' ) ) > 0 ) {
            $any_row_has_actions = 1;
        }
    }

    my @list_parts;
    push @list_parts,
        '<dl class="govuk-summary-list'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n";
    for my $row ( @{ items( $p->get('rows') ) } ) {
        if ( !truthy($row) ) {
            next;
        }
        my ( $key, $value, $actions ) =
          ( get( $row, 'key' ), get( $row, 'value' ), get( $row, 'actions' ) );
        push @list_parts,
            '  <div class="govuk-summary-list__row'
          . flag_if(
            ' govuk-summary-list__row--no-actions',
            ( $any_row_has_actions && !truthy( get( $actions, 'items' ) ) )
          )
          . classes_if( get( $row, 'classes' ) )
          . "\">\n";
        push @list_parts,
            '    <dt class="govuk-summary-list__key'
          . classes_if( get( $key, 'classes' ) )
          . "\">\n      "
          . content_indent( $key, 'html', 'text', 6 )
          . "\n    </dt>\n";
        push @list_parts,
            '    <dd class="govuk-summary-list__value'
          . classes_if( get( $value, 'classes' ) )
          . "\">\n      "
          . content_indent( $value, 'html', 'text', 6 )
          . "\n    </dd>\n";

        my @entries = @{ items( get( $actions, 'items' ) ) };
        if ( @entries > 0 ) {
            push @list_parts,
                '    <dd class="govuk-summary-list__actions'
              . classes_if( get( $actions, 'classes' ) )
              . "\">\n";
            if ( @entries == 1 ) {
                push @list_parts,
                  indent( trim( _summary_action_link( $entries[0], $card_title ) ), 6, 1 )
                  . "\n";
            }
            else {
                push @list_parts, qq{      <ul class="govuk-summary-list__actions-list">\n};
                for my $action (@entries) {
                    push @list_parts,
                      qq{        <li class="govuk-summary-list__actions-list-item">\n};
                    push @list_parts,
                        '          '
                      . indent( trim( _summary_action_link( $action, $card_title ) ), 8, 0 )
                      . "\n";
                    push @list_parts, "        </li>\n";
                }
                push @list_parts, "      </ul>\n";
            }
            push @list_parts, "    </dd>\n";
        }
        push @list_parts, "  </div>\n";
    }
    push @list_parts, '</dl>';

    if ( truthy($card) ) {
        return _summary_card( $card, indent( trim( join( '', @list_parts ) ), 4, 0 ) );
    }
    return trim( join( '', @list_parts ) );
}

sub _summary_action_link {
    my ( $action, $card_title ) = @_;
    my @parts;
    push @parts,
        '  <a class="govuk-link'
      . classes_if( get( $action, 'classes' ) )
      . '" href="'
      . out( get( $action, 'href' ) ) . '"'
      . Attributes( get( $action, 'attributes' ) ) . '>';
    my $html = get( $action, 'html' );
    if ( truthy($html) ) {
        push @parts, indent( str_value($html), 4, 0 );
    }
    else {
        push @parts, out( get( $action, 'text' ) );
    }
    my $visually_hidden = get( $action, 'visuallyHiddenText' );
    if ( truthy($visually_hidden) || truthy($card_title) ) {
        push @parts, '<span class="govuk-visually-hidden">';
        if ( truthy($visually_hidden) ) {
            push @parts, ' ' . out($visually_hidden);
        }
        if ( truthy($card_title) ) {
            my $title = out( get( $card_title, 'text' ) );
            $html = get( $card_title, 'html' );
            if ( truthy($html) ) {
                $title = indent( str_value($html), 6, 0 );
            }
            push @parts, ' (' . $title . ')';
        }
        push @parts, '</span>';
    }
    push @parts, "</a>\n";
    return join( '', @parts );
}

sub _summary_card {
    my ( $card, $body ) = @_;
    my $title   = get( $card, 'title' );
    my $level   = heading( get( $title, 'headingLevel' ), '2' );
    my $actions = get( $card, 'actions' );

    my @parts;
    push @parts,
        '<div class="govuk-summary-card'
      . classes_if( get( $card, 'classes' ) ) . '"'
      . Attributes( get( $card, 'attributes' ) ) . ">\n";
    push @parts, qq{  <div class="govuk-summary-card__title-wrapper">\n};
    if ( truthy($title) ) {
        push @parts,
            '    <h'
          . $level
          . ' class="govuk-summary-card__title'
          . classes_if( get( $title, 'classes' ) )
          . "\">\n      "
          . content_indent( $title, 'html', 'text', 6 )
          . "\n    </h"
          . $level . ">\n";
    }
    my @entries = @{ items( get( $actions, 'items' ) ) };
    if ( @entries > 0 ) {
        if ( @entries == 1 ) {
            push @parts,
                '    <div class="govuk-summary-card__actions'
              . classes_if( get( $actions, 'classes' ) )
              . "\">\n";
            push @parts,
                '      '
              . indent( trim( _summary_action_link( $entries[0], $title ) ), 4, 0 )
              . "\n";
            push @parts, "    </div>\n";
        }
        else {
            push @parts,
                '    <ul class="govuk-summary-card__actions'
              . classes_if( get( $actions, 'classes' ) )
              . "\">\n";
            for my $action (@entries) {
                push @parts, qq{      <li class="govuk-summary-card__action">\n};
                push @parts,
                    '        '
                  . indent( trim( _summary_action_link( $action, $title ) ), 8, 0 )
                  . "\n";
                push @parts, "      </li>\n";
            }
            push @parts, "    </ul>\n";
        }
    }
    push @parts, "  </div>\n\n";
    push @parts,
        qq{  <div class="govuk-summary-card__content">\n    }
      . $body
      . "\n  </div>\n</div>\n";
    return join( '', @parts );
}

sub render_table {
    my ($p) = @_;
    my @parts;
    push @parts,
        '<table class="govuk-table'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n";

    my $caption = $p->get('caption');
    if ( truthy($caption) ) {
        push @parts,
            '  <caption class="govuk-table__caption'
          . classes_if( $p->get('captionClasses') ) . '">'
          . out($caption)
          . "</caption>\n";
    }

    my @head = @{ items( $p->get('head') ) };
    if ( truthy( $p->get('head') ) ) {
        push @parts, qq{  <thead class="govuk-table__head">\n};
        push @parts, qq{    <tr class="govuk-table__row">\n};
        for my $item (@head) {
            push @parts,
                '      <th scope="col" class="govuk-table__header'
              . _format_class( 'govuk-table__header--', get( $item, 'format' ) )
              . classes_if( get( $item, 'classes' ) ) . '"'
              . attribute_if( 'colspan', get( $item, 'colspan' ) )
              . attribute_if( 'rowspan', get( $item, 'rowspan' ) )
              . Attributes( get( $item, 'attributes' ) ) . '>'
              . content( $item, 'html', 'text' )
              . "</th>\n";
        }
        push @parts, "    </tr>\n  </thead>\n";
    }

    push @parts, qq{  <tbody class="govuk-table__body">\n};
    for my $row ( @{ items( $p->get('rows') ) } ) {
        if ( !truthy($row) ) {
            next;
        }
        push @parts, qq{    <tr class="govuk-table__row">\n};
        my $cells = items($row);
        for my $index ( 0 .. $#{$cells} ) {
            my $cell   = $cells->[$index];
            my $common =
                attribute_if( 'colspan', get( $cell, 'colspan' ) )
              . attribute_if( 'rowspan', get( $cell, 'rowspan' ) )
              . Attributes( get( $cell, 'attributes' ) );
            if ( $index == 0 && truthy( $p->get('firstCellIsHeader') ) ) {
                push @parts,
                    '      <th scope="row" class="govuk-table__header'
                  . classes_if( get( $cell, 'classes' ) ) . '"'
                  . $common . '>'
                  . content( $cell, 'html', 'text' )
                  . "</th>\n";
            }
            else {
                push @parts,
                    '      <td class="govuk-table__cell'
                  . _format_class( 'govuk-table__cell--', get( $cell, 'format' ) )
                  . classes_if( get( $cell, 'classes' ) ) . '"'
                  . $common . '>'
                  . content( $cell, 'html', 'text' )
                  . "</td>\n";
            }
        }
        push @parts, "    </tr>\n";
    }
    push @parts, "  </tbody>\n</table>";
    return join( '', @parts );
}

sub _format_class {
    my ( $prefix, $format_ ) = @_;
    if ( !truthy($format_) ) {
        return '';
    }
    return ' ' . $prefix . out($format_);
}

sub render_tabs {
    my ($p) = @_;
    my $id_prefix = '';
    my $prefix    = $p->get('idPrefix');
    if ( truthy($prefix) ) {
        $id_prefix = str_value($prefix);
    }

    my @parts;
    push @parts,
        '<div'
      . attribute_if( 'id', $p->get('id') )
      . ' class="govuk-tabs'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . " data-module=\"govuk-tabs\">\n";
    push @parts,
        qq{  <h2 class="govuk-tabs__title">\n    }
      . out( def_( $p->get('title'), 'Contents' ) )
      . "\n  </h2>\n";

    my $entries = items( $p->get('items') );
    if ( @{$entries} > 0 ) {
        push @parts, qq{  <ul class="govuk-tabs__list">\n};
        for my $index ( 0 .. $#{$entries} ) {
            my $item = $entries->[$index];
            if ( !truthy($item) ) {
                next;
            }
            push @parts,
              indent( trim( _tab_list_item( $item, $index + 1, $id_prefix ) ), 4, 1 )
              . "\n";
        }
        push @parts, "  </ul>\n";
        for my $index ( 0 .. $#{$entries} ) {
            my $item = $entries->[$index];
            if ( !truthy($item) ) {
                next;
            }
            push @parts,
              indent( trim( _tab_panel( $item, $index + 1, $id_prefix ) ), 2, 1 )
              . "\n";
        }
    }

    push @parts, '</div>';
    return join( '', @parts );
}

sub _tab_panel_id {
    my ( $item, $index, $id_prefix ) = @_;
    my $id_ = get( $item, 'id' );
    if ( truthy($id_) ) {
        return str_value($id_);
    }
    return $id_prefix . '-' . $index;
}

sub _tab_list_item {
    my ( $item, $index, $id_prefix ) = @_;
    return
        '<li class="govuk-tabs__list-item'
      . flag_if( ' govuk-tabs__list-item--selected', ( $index == 1 ) ? 1 : '' )
      . "\">\n"
      . '  <a class="govuk-tabs__tab" href="#'
      . escape( _tab_panel_id( $item, $index, $id_prefix ) ) . '"'
      . Attributes( get( $item, 'attributes' ) )
      . ">\n    "
      . out( get( $item, 'label' ) )
      . "\n  </a>\n</li>\n";
}

sub _tab_panel {
    my ( $item, $index, $id_prefix ) = @_;
    my $panel = get( $item, 'panel' );
    my @parts;
    push @parts,
        '<div class="govuk-tabs__panel'
      . flag_if( ' govuk-tabs__panel--hidden', ( $index > 1 ) ? 1 : '' )
      . '" id="'
      . escape( _tab_panel_id( $item, $index, $id_prefix ) ) . '"'
      . Attributes( get( $panel, 'attributes' ) ) . ">\n";
    my ( $html, $text ) = ( get( $panel, 'html' ), get( $panel, 'text' ) );
    if ( truthy($html) ) {
        push @parts, '  ' . indent( trim( str_value($html) ), 2, 0 ) . "\n";
    }
    elsif ( truthy($text) ) {
        push @parts, '  <p class="govuk-body">' . out($text) . "</p>\n";
    }
    push @parts, "</div>\n";
    return join( '', @parts );
}

sub render_task_list {
    my ($p) = @_;
    my $id_prefix = 'task-list';
    my $prefix    = $p->get('idPrefix');
    if ( truthy($prefix) ) {
        $id_prefix = str_value($prefix);
    }

    my @parts;
    push @parts,
        '<ul class="govuk-task-list'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') ) . ">\n";
    my $list = items( $p->get('items') );
    for my $index ( 0 .. $#{$list} ) {
        my $item = $list->[$index];
        if ( truthy($item) ) {
            push @parts, _task_list_item( $item, $index + 1, $id_prefix ) . "\n";
        }
        else {
            push @parts, "\n";
        }
    }
    push @parts, '</ul>';
    return join( '', @parts );
}

sub _task_list_item {
    my ( $item, $index, $id_prefix ) = @_;
    my $position  = '' . $index;
    my $hint_id   = $id_prefix . '-' . $position . '-hint';
    my $status_id = $id_prefix . '-' . $position . '-status';
    my $title     = get( $item, 'title' );
    my $hint      = get( $item, 'hint' );
    my $status    = get( $item, 'status' );

    my @parts;
    push @parts,
        '  <li class="govuk-task-list__item'
      . flag_if( ' govuk-task-list__item--with-link', get( $item, 'href' ) )
      . classes_if( get( $item, 'classes' ) )
      . "\">\n";
    push @parts, qq{    <div class="govuk-task-list__name-and-hint">\n};

    my $href = get( $item, 'href' );
    if ( truthy($href) ) {
        my $described_by = $status_id;
        if ( truthy($hint) ) {
            $described_by = $hint_id . ' ' . $status_id;
        }
        push @parts,
            '      <a class="govuk-link govuk-task-list__link'
          . classes_if( get( $title, 'classes' ) )
          . '" href="'
          . out($href)
          . '" aria-describedby="'
          . escape($described_by)
          . "\">\n";
        push @parts,
          '        ' . content_indent( $title, 'html', 'text', 8 ) . "\n";
        push @parts, "      </a>\n";
    }
    else {
        push @parts,
          '      <div' . attribute_if( 'class', get( $title, 'classes' ) ) . ">\n";
        push @parts,
          '        ' . content_indent( $title, 'html', 'text', 8 ) . "\n";
        push @parts, "      </div>\n";
    }

    if ( truthy($hint) ) {
        push @parts,
            '      <div id="'
          . escape($hint_id)
          . "\" class=\"govuk-task-list__hint\">\n";
        push @parts,
          '        ' . content_indent( $hint, 'html', 'text', 8 ) . "\n";
        push @parts, "      </div>\n";
    }
    push @parts, "    </div>\n";

    push @parts,
        '    <div class="govuk-task-list__status'
      . classes_if( get( $status, 'classes' ) )
      . '" id="'
      . escape($status_id)
      . "\">\n";
    my $tag = get( $status, 'tag' );
    if ( truthy($tag) ) {
        my $tag_params = _is_params($tag) ? $tag : undef;
        push @parts,
          '      ' . indent( trim( render_tag($tag_params) ), 6, 0 ) . "\n";
    }
    else {
        push @parts,
          '      ' . content_indent( $status, 'html', 'text', 6 ) . "\n";
    }
    push @parts, "    </div>\n  </li>";
    return join( '', @parts );
}

1;
