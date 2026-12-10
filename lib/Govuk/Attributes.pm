package Govuk::Attributes;

# Attribute and i18n helpers matching Nunjucks macros.
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/attributes.py.

use v5.34;
use warnings;
use experimental 'signatures';

use Exporter 'import';

use Govuk::Nunjucks qw(
  escape
  get
  indent
  is_undefined
  out
  str_value
  trim
  truthy
);
use Govuk::Params qw(is_bool is_params is_safe is_number bool_value);

our $VERSION = '0.01';

our @EXPORT_OK = qw(
  Attributes
  attribute
  i18n_attributes
  attribute_if
  classes_if
  flag_if
  content
  content_indent
);
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

# Render the `attributes` option like Frontend's private govukAttributes macro.
sub Attributes ($value) {
    return $$value if is_safe($value) || is_number($value);
    return $value  if defined($value) && !ref($value);
    if ( is_params($value) ) {
        return join '', map { attribute( $_, $value->get($_) ) } $value->keys;
    }
    return '';
}

# Render a single entry of the `attributes` option.
sub attribute ( $name, $item ) {
    my $value    = $item;
    my $optional = 0;
    if ( is_params($item) ) {
        $value = $item->get('value');
        my $flag = $item->get('optional');
        $optional = ( is_bool($flag) && bool_value($flag) ) ? 1 : 0;
    }

    my $empty = ( !defined($value) || is_undefined($value) ) ? 1 : 0;
    my $escaped = '';
    if ( !$empty ) {
        $escaped = is_safe($value) ? $$value : escape( str_value($value) );
    }

    if ($optional) {
        my $is_bool = is_bool($value) ? 1 : 0;
        return ' ' . escape($name) if $is_bool && bool_value($value);
        return '' if $empty || ( $is_bool && !bool_value($value) );
    }
    return ' ' . escape($name) . '="' . $escaped . '"';
}

# Render translated text into data-i18n.* attributes.
sub i18n_attributes ( $key, $message, $messages ) {
    if ( truthy($messages) ) {
        return '' unless is_params($messages);
        return join '', map {
                ' data-i18n.'
              . $key . '.'
              . $_ . '="'
              . escape( str_value( $messages->get($_) ) ) . '"'
        } $messages->keys;
    }
    if ( truthy($message) ) {
        return ' data-i18n.' . $key . '="' . escape( str_value($message) ) . '"';
    }
    return '';
}

# ` name="value"` when the option is truthy.
sub attribute_if ( $name, $value ) {
    return '' unless truthy($value);
    return ' ' . $name . '="' . out($value) . '"';
}

# ` some-class` when the option is truthy.
sub classes_if ($value) {
    return '' unless truthy($value);
    return ' ' . out($value);
}

# A literal suffix when the option is truthy.
sub flag_if ( $suffix, $value ) {
    return '' unless truthy($value);
    return $suffix;
}

# `x.html | safe if x.html else x.text`
sub content ( $params, $html_key, $text_key ) {
    my $html = get( $params, $html_key );
    return str_value($html) if truthy($html);
    return out( get( $params, $text_key ) );
}

# `x.html | safe | trim | indent(width) if x.html else x.text`
sub content_indent ( $params, $html_key, $text_key, $width ) {
    my $html = get( $params, $html_key );
    return indent( trim( str_value($html) ), $width, 0 ) if truthy($html);
    return out( get( $params, $text_key ) );
}

1;

__END__

=head1 NAME

Govuk::Attributes - attribute and i18n rendering helpers for GOV.UK Frontend macros.

=cut
