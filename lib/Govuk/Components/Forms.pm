package Govuk::Components::Forms;

# Ports for form components (input, radios, date-input, ...).
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/components_forms.py -- do not pretty-print
# the HTML: every whitespace character and attribute order is significant.

use v5.34;
use warnings;

use Exporter 'import';
use Scalar::Util qw(refaddr);

# Pull helper functions into this package at compile time (see the helper
# modules for the Python-equivalent implementations).
BEGIN {
    require Govuk::Params;
    require Govuk::Nunjucks;
    require Govuk::Attributes;
    require Govuk::Components::Button;
    require Govuk::Components::Text;

    my %import = (
        'Govuk::Params'            => [qw(new_params Undefined)],
        'Govuk::Nunjucks'          => [
            qw(concat_if contains def_ def_truthy escape get indent
              is_undefined items loose_eq out str_value trim truthy)
        ],
        'Govuk::Attributes'        => [
            qw(Attributes attribute_if classes_if content_indent flag_if
              i18n_attributes)
        ],
        'Govuk::Components::Button' => [qw(render_button)],
        'Govuk::Components::Text'   => [
            qw(render_error_message render_fieldset render_hint render_label)
        ],
    );
    no strict 'refs';
    for my $package (keys %import) {
        for my $name (@{ $import{$package} }) {
            *{ __PACKAGE__ . "::$name" } = \&{"${package}::$name"};
        }
    }
}

our @EXPORT_OK = qw(
  render_input render_textarea render_select render_file_upload
  render_character_count render_password_input render_checkboxes
  render_radios render_date_input
  form_group_open described_by_append hint_block error_block label_block
  slot_content component_id input_element appended_attributes fieldset_wrapper
);

my $TRUE  = Govuk::Params::true();
my $FALSE = Govuk::Params::false();

# Safe(...) -- trusted HTML that must not be escaped.
sub _safe {
    my ($text) = @_;
    return Govuk::Params::safe($text);
}

# isinstance(value, bool)
sub _is_bool {
    my ($value) = @_;
    return Govuk::Params::is_bool($value);
}

# Python identity (``a is b``) for the value kinds used here.
sub _same {
    my ( $left, $right ) = @_;
    return refaddr($left) == refaddr($right) if ref($left) && ref($right);
    return !defined($left) && !defined($right) ? 1 : 0;
}

sub form_group_open {
    my ($p) = @_;
    my $form_group = $p->get('formGroup');
    return
        '<div class="govuk-form-group'
      . flag_if( ' govuk-form-group--error', $p->get('errorMessage') )
      . classes_if( get( $form_group, 'classes' ) ) . '"'
      . Attributes( get( $form_group, 'attributes' ) ) . ">\n";
}

sub described_by_append {
    my ( $described_by, $id_ ) = @_;
    if ( $described_by ne '' ) {
        return $described_by . ' ' . $id_;
    }
    return $id_;
}

sub hint_block {
    my ( $p, $id_, $described_by, $width ) = @_;
    my $hint = $p->get('hint');
    if ( !truthy($hint) ) {
        return ( '', $described_by );
    }
    my $hint_id = $id_ . '-hint';
    $described_by = described_by_append( $described_by, $hint_id );
    my $html = render_hint(
        new_params(
            'id',         $hint_id,
            'classes',    get( $hint, 'classes' ),
            'attributes', get( $hint, 'attributes' ),
            'html',       get( $hint, 'html' ),
            'text',       get( $hint, 'text' ),
        )
    );
    return ( ( ' ' x $width ) . indent( trim($html), $width, 0 ) . "\n",
        $described_by );
}

sub error_block {
    my ( $p, $id_, $described_by, $width ) = @_;
    my $message = $p->get('errorMessage');
    if ( !truthy($message) ) {
        return ( '', $described_by );
    }
    my $error_id = $id_ . '-error';
    $described_by = described_by_append( $described_by, $error_id );
    my $html = render_error_message(
        new_params(
            'id',                $error_id,
            'classes',           get( $message, 'classes' ),
            'attributes',        get( $message, 'attributes' ),
            'html',              get( $message, 'html' ),
            'text',              get( $message, 'text' ),
            'visuallyHiddenText', get( $message, 'visuallyHiddenText' ),
        )
    );
    return ( ( ' ' x $width ) . indent( trim($html), $width, 0 ) . "\n",
        $described_by );
}

sub label_block {
    my ( $p, $id_, $width ) = @_;
    my $label = $p->get('label');
    my $html  = render_label(
        new_params(
            'html',          get( $label, 'html' ),
            'text',          get( $label, 'text' ),
            'classes',       get( $label, 'classes' ),
            'isPageHeading', get( $label, 'isPageHeading' ),
            'attributes',    get( $label, 'attributes' ),
            'for',           $id_,
        )
    );
    return ( ' ' x $width ) . indent( trim($html), $width, 0 ) . "\n";
}

sub slot_content {
    my ( $slot, $width, $indent_first ) = @_;
    my $html = get( $slot, 'html' );
    if ( truthy($html) ) {
        return indent( trim( str_value($html) ), $width, $indent_first );
    }
    return out( get( $slot, 'text' ) );
}

sub component_id {
    my ($p) = @_;
    my $id_ = $p->get('id');
    if ( truthy($id_) ) {
        return $id_;
    }
    return $p->get('name');
}

sub render_input {
    my ($p) = @_;
    my $class_names = 'govuk-input';
    my $classes     = $p->get('classes');
    if ( truthy($classes) ) {
        $class_names .= ' ' . str_value($classes);
    }
    if ( truthy( $p->get('errorMessage') ) ) {
        $class_names .= ' govuk-input--error';
    }

    my $id_          = component_id($p);
    my $described_by = '';
    my $supplied     = $p->get('describedBy');
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }

    my $form_group = $p->get('formGroup');
    my ( $prefix, $suffix ) = ( $p->get('prefix'), $p->get('suffix') );
    my ( $before_input, $after_input ) =
      ( get( $form_group, 'beforeInput' ), get( $form_group, 'afterInput' ) );
    my $has_prefix = !!(
        truthy($prefix)
          && ( truthy( get( $prefix, 'text' ) ) || truthy( get( $prefix, 'html' ) ) )
    );
    my $has_suffix = !!(
        truthy($suffix)
          && ( truthy( get( $suffix, 'text' ) ) || truthy( get( $suffix, 'html' ) ) )
    );
    my $has_before = !!(
        truthy($before_input)
          && (   truthy( get( $before_input, 'text' ) )
              || truthy( get( $before_input, 'html' ) ) )
    );
    my $has_after = !!(
        truthy($after_input)
          && (   truthy( get( $after_input, 'text' ) )
              || truthy( get( $after_input, 'html' ) ) )
    );

    my @parts;
    push @parts, form_group_open($p);
    push @parts, label_block( $p, $id_, 2 );

    my ( $hint, $error_message );
    ( $hint, $described_by ) = hint_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $hint;
    ( $error_message, $described_by ) =
      error_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $error_message;

    my $element = input_element( $p, $class_names, $id_, $described_by );
    if ( $has_prefix || $has_suffix || $has_before || $has_after ) {
        my $wrapper = $p->get('inputWrapper');
        push @parts,
            '  <div class="govuk-input__wrapper'
          . classes_if( get( $wrapper, 'classes' ) ) . '"'
          . Attributes( get( $wrapper, 'attributes' ) ) . ">\n";
        if ($has_before) {
            push @parts, slot_content( $before_input, 4, 1 ) . "\n";
        }
        if ($has_prefix) {
            push @parts, indent( _affix_item( $prefix, 'prefix' ), 2, 1 ) . "\n";
        }
        push @parts, '    ' . $element . "\n";
        if ($has_suffix) {
            push @parts, indent( _affix_item( $suffix, 'suffix' ), 2, 1 ) . "\n";
        }
        if ($has_after) {
            push @parts, slot_content( $after_input, 4, 1 ) . "\n";
        }
        push @parts, "  </div>\n";
    }
    else {
        push @parts, '  ' . $element . "\n";
    }

    push @parts, '</div>';
    return join( '', @parts );
}

sub input_element {
    my ( $p, $class_names, $id_, $described_by ) = @_;
    my $spellcheck = $FALSE;
    my $flag       = $p->get('spellcheck');
    if ( _is_bool($flag) ) {
        $spellcheck = Govuk::Params::bool_value($flag) ? 'true' : 'false';
    }
    my $aria_described_by = Undefined();
    if ( $described_by ne '' ) {
        $aria_described_by = $described_by;
    }

    my $attributes = new_params(
        'class',      $class_names,
        'id',         $id_,
        'name',       $p->get('name'),
        'type',       def_truthy( $p->get('type'), 'text' ),
        'spellcheck', new_params( 'value', $spellcheck, 'optional', $TRUE ),
        'value',      new_params( 'value', $p->get('value'), 'optional', $TRUE ),
        'disabled',   new_params( 'value', $p->get('disabled'), 'optional', $TRUE ),
        'aria-describedby',
        new_params( 'value', $aria_described_by, 'optional', $TRUE ),
        'autocomplete',
        new_params( 'value', $p->get('autocomplete'), 'optional', $TRUE ),
        'autocapitalize',
        new_params( 'value', $p->get('autocapitalize'), 'optional', $TRUE ),
        'pattern',
        new_params( 'value', $p->get('pattern'), 'optional', $TRUE ),
        'inputmode',
        new_params( 'value', $p->get('inputmode'), 'optional', $TRUE ),
    );
    return '<input' . Attributes($attributes) . Attributes( $p->get('attributes') ) . '>';
}

sub _affix_item {
    my ( $affix, $kind ) = @_;
    return
        '  <div class="govuk-input__'
      . $kind
      . classes_if( get( $affix, 'classes' ) )
      . '" aria-hidden="true"'
      . Attributes( get( $affix, 'attributes' ) ) . '>'
      . content_indent( $affix, 'html', 'text', 4 )
      . '</div>';
}

sub render_textarea {
    my ($p) = @_;
    my $id_          = component_id($p);
    my $described_by = '';
    my $supplied     = $p->get('describedBy');
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }
    my $form_group = $p->get('formGroup');

    my @parts;
    push @parts, form_group_open($p);
    push @parts, label_block( $p, $id_, 2 );

    my ( $hint, $error_message );
    ( $hint, $described_by ) = hint_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $hint;
    ( $error_message, $described_by ) =
      error_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $error_message;

    my $before = get( $form_group, 'beforeInput' );
    if ( truthy($before) ) {
        push @parts, '  ' . slot_content( $before, 2, 0 ) . "\n";
    }

    my $spellcheck = '';
    my $flag       = $p->get('spellcheck');
    if ( _is_bool($flag) ) {
        $spellcheck =
          ' spellcheck="' . ( Govuk::Params::bool_value($flag) ? 'true' : 'false' ) . '"';
    }
    push @parts,
        '  <textarea class="govuk-textarea'
      . flag_if( ' govuk-textarea--error', $p->get('errorMessage') )
      . classes_if( $p->get('classes') )
      . '" id="'
      . out($id_)
      . '" name="'
      . out( $p->get('name') )
      . '" rows="'
      . out( def_truthy( $p->get('rows'), '5' ) ) . '"'
      . $spellcheck
      . flag_if( ' disabled', $p->get('disabled') )
      . attribute_if( 'aria-describedby', $described_by )
      . attribute_if( 'autocomplete', $p->get('autocomplete') )
      . Attributes( $p->get('attributes') ) . '>'
      . out( $p->get('value') )
      . "</textarea>\n";

    my $after = get( $form_group, 'afterInput' );
    if ( truthy($after) ) {
        push @parts, '  ' . slot_content( $after, 2, 0 ) . "\n";
    }

    push @parts, '</div>';
    return join( '', @parts );
}

sub render_select {
    my ($p) = @_;
    my $id_          = component_id($p);
    my $described_by = '';
    my $supplied     = $p->get('describedBy');
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }
    my $form_group = $p->get('formGroup');

    my @parts;
    push @parts, form_group_open($p);
    push @parts, label_block( $p, $id_, 2 );

    my ( $hint, $error_message );
    ( $hint, $described_by ) = hint_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $hint;
    ( $error_message, $described_by ) =
      error_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $error_message;

    my $before = get( $form_group, 'beforeInput' );
    if ( truthy($before) ) {
        push @parts, '  ' . slot_content( $before, 2, 0 ) . "\n";
    }

    push @parts,
        '  <select class="govuk-select'
      . classes_if( $p->get('classes') )
      . flag_if( ' govuk-select--error', $p->get('errorMessage') )
      . '" id="'
      . out($id_)
      . '" name="'
      . out( $p->get('name') ) . '"'
      . flag_if( ' disabled', $p->get('disabled') )
      . attribute_if( 'aria-describedby', $described_by )
      . Attributes( $p->get('attributes') ) . ">\n";

    my $selected = $p->get('value');
    for my $item ( @{ items( $p->get('items') ) } ) {
        if ( !truthy($item) ) {
            next;
        }
        my $value       = get( $item, 'value' );
        my $effective   = def_( $value, get( $item, 'text' ) );
        my $is_selected = !!truthy( get( $item, 'selected' ) );
        if ( !$is_selected && truthy($selected) ) {
            $is_selected = !!(
                loose_eq( $effective, $selected )
                  && !loose_eq( get( $item, 'selected' ), $FALSE )
            );
        }

        push @parts, '    <option';
        if ( !is_undefined($value) ) {
            push @parts, ' value="' . out($value) . '"';
        }
        push @parts,
            flag_if( ' selected', $is_selected )
          . flag_if( ' disabled', get( $item, 'disabled' ) )
          . Attributes( get( $item, 'attributes' ) ) . '>'
          . out( get( $item, 'text' ) )
          . "</option>\n";
    }
    push @parts, "  </select>\n";

    my $after = get( $form_group, 'afterInput' );
    if ( truthy($after) ) {
        push @parts, '  ' . slot_content( $after, 2, 0 ) . "\n";
    }

    push @parts, '</div>';
    return join( '', @parts );
}

sub render_file_upload {
    my ($p) = @_;
    my $id_          = component_id($p);
    my $described_by = '';
    my $supplied     = $p->get('describedBy');
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }
    my $form_group = $p->get('formGroup');

    my @parts;
    push @parts, form_group_open($p);
    push @parts, label_block( $p, $id_, 2 );

    my ( $hint, $error_message );
    ( $hint, $described_by ) = hint_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $hint;
    ( $error_message, $described_by ) =
      error_block( $p, str_value($id_), $described_by, 2 );
    push @parts, $error_message;

    my $before = get( $form_group, 'beforeInput' );
    if ( truthy($before) ) {
        push @parts, '  ' . slot_content( $before, 2, 0 ) . "\n";
    }

    my $javascript = !!truthy( $p->get('javascript') );
    if ($javascript) {
        push @parts,
            "  <div\n    class=\"govuk-file-upload-wrapper"
          . classes_if( $p->get('wrapperClasses') )
          . "\"\n    data-module=\"govuk-file-upload\""
          . i18n_attributes( 'choose-files-button', $p->get('chooseFilesButtonText'),
            Undefined() )
          . i18n_attributes( 'no-file-chosen', $p->get('noFileChosenText'),
            Undefined() )
          . i18n_attributes( 'multiple-files-chosen', Undefined(),
            $p->get('multipleFilesChosenText') )
          . i18n_attributes( 'drop-instruction', $p->get('dropInstructionText'),
            Undefined() )
          . i18n_attributes( 'entered-drop-zone', $p->get('enteredDropZoneText'),
            Undefined() )
          . i18n_attributes( 'left-drop-zone', $p->get('leftDropZoneText'),
            Undefined() )
          . Attributes( $p->get('wrapperAttributes') )
          . "\n  >\n";
    }

    push @parts,
        '  <input class="govuk-file-upload'
      . classes_if( $p->get('classes') )
      . flag_if( ' govuk-file-upload--error', $p->get('errorMessage') )
      . '" id="'
      . out($id_)
      . '" name="'
      . out( $p->get('name') )
      . '" type="file"'
      . flag_if( ' disabled', $p->get('disabled') )
      . flag_if( ' multiple', $p->get('multiple') )
      . attribute_if( 'aria-describedby', $described_by )
      . Attributes( $p->get('attributes') ) . ">\n";

    if ($javascript) {
        push @parts, "  </div>\n";
    }
    my $after = get( $form_group, 'afterInput' );
    if ( truthy($after) ) {
        push @parts, '  ' . slot_content( $after, 2, 0 ) . "\n";
    }

    push @parts, '</div>';
    return join( '', @parts );
}

sub render_character_count {
    my ($p) = @_;
    my ( $maxwords, $maxlength ) = ( $p->get('maxwords'), $p->get('maxlength') );
    my $has_no_limit = !!( !truthy($maxwords) && !truthy($maxlength) );
    my $id_ = component_id($p);

    my $description_no_limit = Undefined();
    if ( !$has_no_limit ) {
        my $limit = $maxlength;
        if ( truthy($maxwords) ) {
            $limit = $maxwords;
        }
        my $unit = 'characters';
        if ( truthy($maxwords) ) {
            $unit = 'words';
        }
        my $description = 'You can enter up to %{count} ' . $unit;
        my $supplied    = $p->get('textareaDescriptionText');
        if ( truthy($supplied) ) {
            $description = str_value($supplied);
        }
        my $needle      = '%{count}';
        my $replacement = str_value($limit);
        $description =~ s/\Q$needle\E/$replacement/g;
        $description_no_limit = $description;
    }

    my $count_message = $p->get('countMessage');
    my $count_message_html = trim(
        render_hint(
            new_params(
                'text', $description_no_limit,
                'id',   str_value($id_) . '-info',
                'classes',
                'govuk-character-count__message'
                  . concat_if( ' ', get( $count_message, 'classes' ) ),
            )
        )
    ) . "\n";

    my $form_group = $p->get('formGroup');
    my $after      = get( $form_group, 'afterInput' );
    if ( truthy($after) ) {
        my $html = get( $after, 'html' );
        if ( truthy($html) ) {
            $count_message_html .= trim( str_value($html) ) . "\n";
        }
        else {
            $count_message_html .= out( get( $after, 'text' ) ) . "\n";
        }
    }

    my $attributes_html = Attributes(
        new_params(
            'data-module',    'govuk-character-count',
            'data-maxlength', new_params( 'value', $maxlength, 'optional', $TRUE ),
            'data-threshold',
            new_params( 'value', $p->get('threshold'), 'optional', $TRUE ),
            'data-maxwords', new_params( 'value', $maxwords, 'optional', $TRUE ),
        )
    );
    my $description = $p->get('textareaDescriptionText');
    if ( $has_no_limit && truthy($description) ) {
        $attributes_html .= i18n_attributes( 'textarea-description', Undefined(),
            new_params( 'other', $description ) );
    }
    $attributes_html .=
        i18n_attributes( 'characters-under-limit', Undefined(),
        $p->get('charactersUnderLimitText') )
      . i18n_attributes( 'characters-at-limit', $p->get('charactersAtLimitText'),
        Undefined() )
      . i18n_attributes( 'characters-over-limit', Undefined(),
        $p->get('charactersOverLimitText') )
      . i18n_attributes( 'words-under-limit', Undefined(),
        $p->get('wordsUnderLimitText') )
      . i18n_attributes( 'words-at-limit', $p->get('wordsAtLimitText'), Undefined() )
      . i18n_attributes( 'words-over-limit', Undefined(),
        $p->get('wordsOverLimitText') );
    $attributes_html .= appended_attributes( get( $form_group, 'attributes' ) );

    my $label = $p->get('label');
    return trim(
        render_textarea(
            new_params(
                'id',          $id_,
                'name',        $p->get('name'),
                'describedBy', str_value($id_) . '-info',
                'rows',        $p->get('rows'),
                'spellcheck',  $p->get('spellcheck'),
                'value',       $p->get('value'),
                'formGroup',
                new_params(
                    'classes',
                    'govuk-character-count'
                      . concat_if( ' ', get( $form_group, 'classes' ) ),
                    'attributes',  $attributes_html,
                    'beforeInput', get( $form_group, 'beforeInput' ),
                    'afterInput',
                    new_params( 'html', _safe($count_message_html) ),
                ),
                'classes',
                'govuk-js-character-count' . concat_if( ' ', $p->get('classes') ),
                'label',
                new_params(
                    'html',          get( $label, 'html' ),
                    'text',          get( $label, 'text' ),
                    'classes',       get( $label, 'classes' ),
                    'isPageHeading', get( $label, 'isPageHeading' ),
                    'attributes',    get( $label, 'attributes' ),
                    'for',           $id_,
                ),
                'hint',         $p->get('hint'),
                'errorMessage', $p->get('errorMessage'),
                'attributes',   $p->get('attributes'),
            )
        )
    );
}

# isinstance(attributes, Params)
sub _is_params {
    my ($value) = @_;
    return Govuk::Params::is_params($value);
}

# Params key iteration (``->keys`` returns the keys in insertion order).
sub _keys_of {
    my ($params) = @_;
    return $params->keys;
}

sub appended_attributes {
    my ($attributes) = @_;
    if ( !_is_params($attributes) ) {
        return '';
    }
    my @parts;
    for my $name ( _keys_of($attributes) ) {
        push @parts,
            ' '
          . escape($name) . '="'
          . escape( str_value( $attributes->get($name) ) ) . '"';
    }
    return join( '', @parts );
}

sub render_password_input {
    my ($p) = @_;
    my $id_        = component_id($p);
    my $form_group = $p->get('formGroup');

    my $attributes_html =
        ' data-module="govuk-password-input"'
      . i18n_attributes( 'show-password', $p->get('showPasswordText'), Undefined() )
      . i18n_attributes( 'hide-password', $p->get('hidePasswordText'), Undefined() )
      . i18n_attributes( 'show-password-aria-label',
        $p->get('showPasswordAriaLabelText'), Undefined() )
      . i18n_attributes( 'hide-password-aria-label',
        $p->get('hidePasswordAriaLabelText'), Undefined() )
      . i18n_attributes( 'password-shown-announcement',
        $p->get('passwordShownAnnouncementText'), Undefined() )
      . i18n_attributes( 'password-hidden-announcement',
        $p->get('passwordHiddenAnnouncementText'), Undefined() )
      . appended_attributes( get( $form_group, 'attributes' ) );

    my $button      = $p->get('button');
    my $button_html = trim(
        render_button(
            new_params(
                'type', 'button',
                'classes',
                'govuk-button--secondary govuk-password-input__toggle '
                  . 'govuk-js-password-input-toggle'
                  . concat_if( ' ', get( $button, 'classes' ) ),
                'text', def_( $p->get('showPasswordText'), 'Show' ),
                'attributes',
                new_params(
                    'aria-controls', $id_,
                    'aria-label',
                    def_( $p->get('showPasswordAriaLabelText'), 'Show password' ),
                    'hidden', new_params( 'value', $TRUE, 'optional', $TRUE ),
                ),
            )
        )
    ) . "\n";
    my $after = get( $form_group, 'afterInput' );
    if ( truthy($after) ) {
        my $html = get( $after, 'html' );
        if ( truthy($html) ) {
            $button_html .= trim( str_value($html) ) . "\n";
        }
        else {
            $button_html .= out( get( $after, 'text' ) ) . "\n";
        }
    }

    return trim(
        render_input(
            new_params(
                'formGroup',
                new_params(
                    'classes',
                    'govuk-password-input'
                      . concat_if( ' ', get( $form_group, 'classes' ) ),
                    'attributes',  $attributes_html,
                    'beforeInput', get( $form_group, 'beforeInput' ),
                    'afterInput',  new_params( 'html', _safe($button_html) ),
                ),
                'inputWrapper',
                new_params( 'classes', 'govuk-password-input__wrapper' ),
                'label', $p->get('label'),
                'hint',  $p->get('hint'),
                'classes',
                'govuk-password-input__input govuk-js-password-input-input'
                  . concat_if( ' ', $p->get('classes') ),
                'errorMessage',   $p->get('errorMessage'),
                'id',             $id_,
                'name',           $p->get('name'),
                'type',           'password',
                'spellcheck',     $FALSE,
                'autocapitalize', 'none',
                'autocomplete',
                def_truthy( $p->get('autocomplete'), 'current-password' ),
                'value',       $p->get('value'),
                'disabled',    $p->get('disabled'),
                'describedBy', $p->get('describedBy'),
                'attributes',  $p->get('attributes'),
            )
        )
    );
}

sub render_checkboxes {
    my ($p) = @_;
    my $id_prefix = $p->get('idPrefix');
    if ( !truthy($id_prefix) ) {
        $id_prefix = $p->get('name');
    }
    my $fieldset     = $p->get('fieldset');
    my $described_by = '';
    my $supplied     = $p->get('describedBy');
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }
    $supplied = get( $fieldset, 'describedBy' );
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }
    my $has_fieldset = !!truthy($fieldset);

    my @inner;
    my ( $hint, $error_message );
    ( $hint, $described_by ) =
      hint_block( $p, str_value($id_prefix), $described_by, 2 );
    push @inner, $hint;
    ( $error_message, $described_by ) =
      error_block( $p, str_value($id_prefix), $described_by, 2 );
    push @inner, $error_message;

    my $form_group = $p->get('formGroup');
    push @inner,
        '  <div class="govuk-checkboxes'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ' data-module="govuk-checkboxes">' . "\n";
    my $before = get( $form_group, 'beforeInputs' );
    if ( truthy($before) ) {
        push @inner, '    ' . slot_content( $before, 4, 0 ) . "\n";
    }
    my $list = items( $p->get('items') );
    for my $index ( 0 .. $#{$list} ) {
        my $item = $list->[$index];
        if ( !truthy($item) ) {
            next;
        }
        push @inner,
          _checkbox_item( $p, $item, $index + 1, str_value($id_prefix),
            $described_by, $has_fieldset );
    }
    my $after = get( $form_group, 'afterInputs' );
    if ( truthy($after) ) {
        push @inner, '    ' . slot_content( $after, 4, 0 ) . "\n";
    }
    push @inner, "  </div>\n";

    return fieldset_wrapper( $p, join( '', @inner ), $described_by, Undefined(), 0 );
}

sub fieldset_wrapper {
    my ( $p, $inner, $described_by, $role, $indent_fieldset ) = @_;
    my $fieldset = $p->get('fieldset');
    my $body     = trim($inner);
    if ( truthy($fieldset) ) {
        my $html = render_fieldset(
            new_params(
                'describedBy', $described_by,
                'classes',     get( $fieldset, 'classes' ),
                'role',        $role,
                'attributes',  get( $fieldset, 'attributes' ),
                'legend',      get( $fieldset, 'legend' ),
                'html',        _safe($body),
            )
        );
        $body = trim($html);
        if ($indent_fieldset) {
            $body = indent( $body, 2, 0 );
        }
    }
    return form_group_open($p) . '  ' . $body . "\n</div>";
}

sub _checkbox_item {
    my ( $p, $item, $index, $id_prefix, $described_by, $has_fieldset ) = @_;
    my $item_id = $id_prefix;
    if ( $index > 1 ) {
        $item_id .= '-' . $index;
    }
    my $supplied = get( $item, 'id' );
    if ( truthy($supplied) ) {
        $item_id = str_value($supplied);
    }
    my $item_name = $p->get('name');
    $supplied = get( $item, 'name' );
    if ( truthy($supplied) ) {
        $item_name = $supplied;
    }
    my $conditional_id = 'conditional-' . $item_id;

    my $divider = get( $item, 'divider' );
    if ( truthy($divider) ) {
        return '    <div class="govuk-checkboxes__divider">' . out($divider) . "</div>\n";
    }

    my $checked = !!truthy( get( $item, 'checked' ) );
    if ( !$checked && truthy( $p->get('values') ) ) {
        $checked = !!(
            contains( get( $item, 'value' ), $p->get('values') )
              && !loose_eq( get( $item, 'checked' ), $FALSE )
        );
    }
    my $hint = get( $item, 'hint' );
    my $has_hint =
      !!( truthy( get( $hint, 'text' ) ) || truthy( get( $hint, 'html' ) ) );
    my $item_hint_id = '';
    if ($has_hint) {
        $item_hint_id = $item_id . '-item-hint';
    }
    my $item_described_by = '';
    if ( !$has_fieldset ) {
        $item_described_by = $described_by;
    }
    $item_described_by = trim( $item_described_by . ' ' . $item_hint_id );

    my $conditional = get( $item, 'conditional' );
    my $label       = get( $item, 'label' );

    my @parts;
    push @parts, qq{    <div class="govuk-checkboxes__item">\n};
    push @parts,
        '      <input class="govuk-checkboxes__input" id="'
      . escape($item_id)
      . '" name="'
      . out($item_name)
      . '" type="checkbox" value="'
      . out( get( $item, 'value' ) ) . '"'
      . flag_if( ' checked',  $checked )
      . flag_if( ' disabled', get( $item, 'disabled' ) )
      . attribute_if( 'data-aria-controls',
        _if_truthy( get( $conditional, 'html' ), $conditional_id ) )
      . attribute_if( 'data-behaviour', get( $item, 'behaviour' ) )
      . attribute_if( 'aria-describedby', $item_described_by )
      . Attributes( get( $item, 'attributes' ) ) . ">\n";
    push @parts,
        '      '
      . indent(
        trim(
            render_label(
                new_params(
                    'html',    get( $item, 'html' ),
                    'text',    get( $item, 'text' ),
                    'classes', 'govuk-checkboxes__label'
                      . concat_if( ' ', get( $label, 'classes' ) ),
                    'attributes', get( $label, 'attributes' ),
                    'for',        $item_id,
                )
            )
        ),
        6,
        0
      ) . "\n";
    if ($has_hint) {
        push @parts,
            '      '
          . indent(
            trim(
                render_hint(
                    new_params(
                        'id',      $item_hint_id,
                        'classes', 'govuk-checkboxes__hint'
                          . concat_if( ' ', get( $hint, 'classes' ) ),
                        'attributes', get( $hint, 'attributes' ),
                        'html',       get( $hint, 'html' ),
                        'text',       get( $hint, 'text' ),
                    )
                )
            ),
            6,
            0
          ) . "\n";
    }
    push @parts, "    </div>\n";
    my $html = get( $conditional, 'html' );
    if ( truthy($html) ) {
        push @parts,
            '    <div class="govuk-checkboxes__conditional'
          . flag_if( ' govuk-checkboxes__conditional--hidden', !$checked )
          . '" id="'
          . escape($conditional_id)
          . qq{">\n      }
          . trim( str_value($html) )
          . "\n    </div>\n";
    }
    return join( '', @parts );
}

sub _if_truthy {
    my ( $condition, $value ) = @_;
    if ( truthy($condition) ) {
        return $value;
    }
    return Undefined();
}

sub render_radios {
    my ($p) = @_;
    my $id_prefix = $p->get('idPrefix');
    if ( !truthy($id_prefix) ) {
        $id_prefix = $p->get('name');
    }
    my $fieldset     = $p->get('fieldset');
    my $described_by = '';
    my $supplied     = get( $fieldset, 'describedBy' );
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }

    my @inner;
    my ( $hint, $error_message );
    ( $hint, $described_by ) =
      hint_block( $p, str_value($id_prefix), $described_by, 2 );
    push @inner, $hint;
    ( $error_message, $described_by ) =
      error_block( $p, str_value($id_prefix), $described_by, 2 );
    push @inner, $error_message;

    my $form_group = $p->get('formGroup');
    push @inner,
        '  <div class="govuk-radios'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . ' data-module="govuk-radios">' . "\n";
    my $before = get( $form_group, 'beforeInputs' );
    if ( truthy($before) ) {
        push @inner, '    ' . slot_content( $before, 4, 0 ) . "\n";
    }
    my $list = items( $p->get('items') );
    for my $index ( 0 .. $#{$list} ) {
        my $item = $list->[$index];
        if ( !truthy($item) ) {
            next;
        }
        push @inner, _radio_item( $p, $item, $index + 1, str_value($id_prefix) );
    }
    my $after = get( $form_group, 'afterInputs' );
    if ( truthy($after) ) {
        push @inner, '    ' . slot_content( $after, 4, 0 ) . "\n";
    }
    push @inner, "  </div>\n";

    return fieldset_wrapper( $p, join( '', @inner ), $described_by, Undefined(), 0 );
}

sub _radio_item {
    my ( $p, $item, $index, $id_prefix ) = @_;
    my $item_id = $id_prefix;
    if ( $index > 1 ) {
        $item_id .= '-' . $index;
    }
    my $supplied = get( $item, 'id' );
    if ( truthy($supplied) ) {
        $item_id = str_value($supplied);
    }
    my $conditional_id = 'conditional-' . $item_id;

    my $divider = get( $item, 'divider' );
    if ( truthy($divider) ) {
        return '    <div class="govuk-radios__divider">' . out($divider) . "</div>\n";
    }

    my $checked = !!truthy( get( $item, 'checked' ) );
    if ( !$checked && truthy( $p->get('value') ) ) {
        $checked = !!(
            loose_eq( get( $item, 'value' ), $p->get('value') )
              && !loose_eq( get( $item, 'checked' ), $FALSE )
        );
    }
    my $hint = get( $item, 'hint' );
    my $has_hint =
      !!( truthy( get( $hint, 'text' ) ) || truthy( get( $hint, 'html' ) ) );
    my $item_hint_id = $item_id . '-item-hint';
    my $conditional  = get( $item, 'conditional' );
    my $label        = get( $item, 'label' );

    my @parts;
    push @parts, qq{    <div class="govuk-radios__item">\n};
    push @parts,
        '      <input class="govuk-radios__input" id="'
      . escape($item_id)
      . '" name="'
      . out( $p->get('name') )
      . '" type="radio" value="'
      . out( get( $item, 'value' ) ) . '"'
      . flag_if( ' checked',  $checked )
      . flag_if( ' disabled', get( $item, 'disabled' ) )
      . attribute_if( 'data-aria-controls',
        _if_truthy( get( $conditional, 'html' ), $conditional_id ) )
      . attribute_if( 'aria-describedby', _if_truthy( $has_hint, $item_hint_id ) )
      . Attributes( get( $item, 'attributes' ) ) . ">\n";
    push @parts,
        '      '
      . indent(
        trim(
            render_label(
                new_params(
                    'html',    get( $item, 'html' ),
                    'text',    get( $item, 'text' ),
                    'classes', 'govuk-radios__label'
                      . concat_if( ' ', get( $label, 'classes' ) ),
                    'attributes', get( $label, 'attributes' ),
                    'for',        $item_id,
                )
            )
        ),
        6,
        0
      ) . "\n";
    if ($has_hint) {
        push @parts,
            '      '
          . indent(
            trim(
                render_hint(
                    new_params(
                        'id',      $item_hint_id,
                        'classes', 'govuk-radios__hint'
                          . concat_if( ' ', get( $hint, 'classes' ) ),
                        'attributes', get( $hint, 'attributes' ),
                        'html',       get( $hint, 'html' ),
                        'text',       get( $hint, 'text' ),
                    )
                )
            ),
            6,
            0
          ) . "\n";
    }
    push @parts, "    </div>\n";
    my $html = get( $conditional, 'html' );
    if ( truthy($html) ) {
        push @parts,
            '    <div class="govuk-radios__conditional'
          . flag_if( ' govuk-radios__conditional--hidden', !$checked )
          . '" id="'
          . escape($conditional_id)
          . qq{">\n      }
          . trim( str_value($html) )
          . "\n    </div>\n";
    }
    return join( '', @parts );
}

sub render_date_input {
    my ($p) = @_;
    my $fieldset     = $p->get('fieldset');
    my $described_by = '';
    my $supplied     = get( $fieldset, 'describedBy' );
    if ( truthy($supplied) ) {
        $described_by = str_value($supplied);
    }
    my $values = $p->get('values');

    my $day = def_(
        $p->get('day'),
        new_params(
            'name', 'day', 'value', get( $values, 'day' ),
            'classes', 'govuk-input--width-2'
        )
    );
    my $month = def_(
        $p->get('month'),
        new_params(
            'name', 'month', 'value', get( $values, 'month' ),
            'classes', 'govuk-input--width-2'
        )
    );
    my $year = def_(
        $p->get('year'),
        new_params(
            'name', 'year', 'value', get( $values, 'year' ),
            'classes', 'govuk-input--width-4'
        )
    );

    my @date_items = @{ items( $p->get('items') ) };
    if ( @date_items == 0 ) {
        @date_items = ( $day, $month, $year );
    }

    my $any_item_has_error = 0;
    for my $item (@date_items) {
        if ( _date_item_has_error($item) ) {
            $any_item_has_error = 1;
        }
    }

    my @inner;
    my ( $hint, $error_message );
    ( $hint, $described_by ) =
      hint_block( $p, str_value( $p->get('id') ), $described_by, 2 );
    push @inner, $hint;
    ( $error_message, $described_by ) =
      error_block( $p, str_value( $p->get('id') ), $described_by, 2 );
    push @inner, $error_message;

    my $form_group = $p->get('formGroup');
    push @inner,
        '  <div class="govuk-date-input'
      . classes_if( $p->get('classes') ) . '"'
      . Attributes( $p->get('attributes') )
      . attribute_if( 'id', $p->get('id') ) . ">\n";
    my $before = get( $form_group, 'beforeInputs' );
    if ( truthy($before) ) {
        push @inner, '    ' . slot_content( $before, 4, 0 ) . "\n";
    }
    for my $item (@date_items) {
        if ( !truthy($item) ) {
            next;
        }
        push @inner,
          indent(
            trim(
                _date_input_item(
                    $p, $item, $any_item_has_error, $day, $month, $year
                )
            ),
            4,
            1
          ) . "\n";
    }
    my $after = get( $form_group, 'afterInputs' );
    if ( truthy($after) ) {
        push @inner, '    ' . slot_content( $after, 4, 0 ) . "\n";
    }
    push @inner, "  </div>\n";

    return fieldset_wrapper( $p, join( '', @inner ), $described_by, 'group', 1 );
}

sub _date_item_has_error {
    my ($item) = @_;
    if ( truthy( get( $item, 'error' ) ) ) {
        return 1;
    }
    my $classes = get( $item, 'classes' );
    return !!( truthy($classes) && contains( 'govuk-input--error', $classes ) );
}

sub _date_input_item {
    my ( $p, $item, $any_item_has_error, $day, $month, $year ) = @_;
    my $item_name       = get( $item, 'name' );
    my $item_value      = get( $item, 'value' );
    my $item_width      = '2';
    my $item_classes    = '';
    my $item_has_error  = _date_item_has_error($item);

    my $name = get( $item, 'name' );
    if (   _same( $item, $day )
        || ( truthy($name) && contains( $name, [ 'day', get( $day, 'name' ) ] ) ) )
    {
        $item_name  = def_( $name,       'day' );
        $item_value = def_( $item_value, get( $day, 'value' ) );
    }
    elsif (
        _same( $item, $month )
        || ( truthy($name)
            && contains( $name, [ 'month', get( $month, 'name' ) ] ) )
      )
    {
        $item_name  = def_( $name,       'month' );
        $item_value = def_( $item_value, get( $month, 'value' ) );
    }
    elsif (
        _same( $item, $year )
        || ( truthy($name)
            && contains( $name, [ 'year', get( $year, 'name' ) ] ) )
      )
    {
        $item_name  = def_( $name,       'year' );
        $item_value = def_( $item_value, get( $year, 'value' ) );
        $item_width = '4';
    }

    my $classes = get( $item, 'classes' );
    my $has_error_class =
      !!( truthy($classes) && contains( 'govuk-input--error', $classes ) );
    if (
        !$has_error_class
        && (
            $item_has_error
            || (   !loose_eq( get( $item, 'error' ), $FALSE )
                && truthy( $p->get('errorMessage') )
                && !$any_item_has_error )
        )
      )
    {
        $item_classes = trim( $item_classes . ' govuk-input--error' );
    }
    if ( !truthy($classes) || !contains( 'govuk-input--width-', $classes ) ) {
        $item_classes = trim( $item_classes . ' govuk-input--width-' . $item_width );
    }
    if ( truthy($classes) ) {
        $item_classes = trim( $item_classes . ' ' . str_value($classes) );
    }

    my $name_prefix = '';
    my $prefix      = $p->get('namePrefix');
    if ( truthy($prefix) ) {
        $name_prefix = str_value($prefix) . '-';
    }

    my $label = get( $item, 'label' );
    if ( !truthy($label) ) {
        $label = _capitalise( str_value($item_name) );
    }
    my $id_ = get( $item, 'id' );
    if ( !truthy($id_) ) {
        $id_ = str_value( $p->get('id') ) . '-' . str_value($item_name);
    }
    my $value = $item_value;
    if ( is_undefined($value) ) {
        $value = get( $p->get('values'), $name_prefix . str_value($item_name) );
    }

    my $input_html = render_input(
        new_params(
            'label', new_params( 'text', $label, 'classes', 'govuk-date-input__label' ),
            'id',    $id_,
            'classes', 'govuk-date-input__input' . concat_if( ' ', $item_classes ),
            'name',  $name_prefix . str_value($item_name),
            'value', $value,
            'type',  'text',
            'inputmode',    def_truthy( get( $item, 'inputmode' ), 'numeric' ),
            'autocomplete', get( $item, 'autocomplete' ),
            'pattern',      get( $item, 'pattern' ),
            'attributes',   get( $item, 'attributes' ),
        )
    );

    return
        qq{<div class="govuk-date-input__item">\n  }
      . indent( trim($input_html), 2, 0 )
      . "\n</div>";
}

sub _capitalise {
    my ($text) = @_;
    if ( $text eq '' ) {
        return '';
    }
    my $lowered = lc $text;
    return uc( substr( $lowered, 0, 1 ) ) . substr( $lowered, 1 );
}

1;
