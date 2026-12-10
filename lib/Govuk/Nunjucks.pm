package Govuk::Nunjucks;

# Nunjucks-parity filters: escape, indent, length, and related helpers.
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/nunjucks.py.
#
# Naming notes for callers porting from Python:
#   * length()  is exported as njk_length() (avoids shadowing CORE::length).
#   * str_()    is an alias of str_value().
#   * indent()'s third argument is a Perl boolean (1/0).
#   * get() / items() / at() return Perl scalars; items() and the lists that
#     JSON arrays decode to are ARRAY references.

use v5.34;
use warnings;
use experimental 'signatures';

use Exporter 'import';
use Scalar::Util qw(blessed refaddr);

use Govuk::Params qw(
  Undefined
  is_undefined
  is_safe
  is_number
  is_bool
  is_params
  bool_value
  number
);

our $VERSION = '0.01';

our @EXPORT_OK = qw(
  escape
  get
  items
  at
  truthy
  is_undefined
  str_value
  str_
  format_number
  out
  trim
  indent
  def_
  def_truthy
  njk_length
  loose_eq
  strict_eq
  contains
  concat_if
  heading
);
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

# Python str.strip() whitespace (str.isspace): ASCII whitespace, the
# information-separator controls, NEL, NBSP and the Unicode space separators.
my $PY_SPACE = qr/[\t\n\x0b\x0c\r\x1c-\x1f \x85\xa0\x{1680}\x{2000}-\x{200a}\x{2028}\x{2029}\x{202f}\x{205f}\x{3000}]/;

# ---------------------------------------------------------------------------
# escape
# ---------------------------------------------------------------------------

# Nunjucks' escape filter for a plain string. Order matters: & " ' < > \
sub escape ($text) {
    my $result = $text;
    $result =~ s/&/&amp;/g;
    $result =~ s/"/&quot;/g;
    $result =~ s/'/&#39;/g;
    $result =~ s/</&lt;/g;
    $result =~ s/>/&gt;/g;
    $result =~ s/\\/&#92;/g;
    return $result;
}

# ---------------------------------------------------------------------------
# Option access
# ---------------------------------------------------------------------------

# Walk a chain of option names; Undefined when the chain leaves an object.
sub get ( $value, @names ) {
    for my $name (@names) {
        return Undefined unless is_params($value);
        $value = $value->get($name);
    }
    return $value;
}

# The value as an ARRAY reference, or [] when it is not an array.
sub items ($value) {
    return ref($value) eq 'ARRAY' ? $value : [];
}

# The index'th element of an array option, or Undefined when out of range.
sub at ( $value, $index ) {
    my $list = items($value);
    return Undefined if $index < 0 || $index >= @$list;
    return $list->[$index];
}

# ---------------------------------------------------------------------------
# truthiness / stringification
# ---------------------------------------------------------------------------

sub _is_nil ($value) {
    return !defined($value) || is_undefined($value);
}

# JavaScript truthiness (empty array / Params are truthy).
sub truthy ($value) {
    return 0 if _is_nil($value);
    return bool_value($value) if is_bool($value);
    if ( is_number($value) ) {
        my $n = _py_float($$value);
        return ( defined $n && $n != 0 ) ? 1 : 0;
    }
    return length( is_safe($value) ? $$value : $value ) > 0 ? 1 : 0
      if is_safe($value) || !ref($value);

    # Empty arrays and objects are truthy in JS / Nunjucks.
    return 1;
}

# Convert a value to the string JavaScript would produce, before escaping.
sub str_value ($value) {
    return '' if _is_nil($value);
    return $$value if is_safe($value);
    return format_number($value) if is_number($value);
    return $value unless ref $value;
    return bool_value($value) ? 'true' : 'false' if is_bool($value);
    return join( ',', map { str_value($_) } @$value ) if ref($value) eq 'ARRAY';
    return '[object Object]';
}

# Alias for call sites that expect a short name.
sub str_ ($value) { return str_value($value) }

# Render a JSON number the way JavaScript prints it (fixture parity).
sub format_number ($value) {
    my $text = is_number($value) ? $$value : "$value";

    if ( $text =~ /\A\s*([+-]?)([0-9]+)\s*\z/ ) {
        my ( $sign, $digits ) = ( $1, $2 );
        $digits =~ s/\A0+(?=[0-9])//;
        return '0' if $digits eq '0';
        return ( $sign eq '-' ? '-' : '' ) . $digits;
    }

    my $f = _py_float($text);
    return $text unless defined $f;

    # Match strconv.FormatFloat(f, 'f', -1, 64).
    my $formatted = sprintf( '%.16f', $f );
    return lc $formatted if $formatted =~ /\A-?(?:inf|nan)/i;
    $formatted = "-$formatted" if $text =~ /\A\s*-/ && $formatted !~ /\A-/;
    $formatted =~ s/0+\z//;
    $formatted =~ s/\.\z//;
    return length $formatted ? $formatted : '0';
}

# {{ }} expression: Safe passes through, everything else is escaped.
sub out ($value) {
    return $$value if is_safe($value);
    return escape( str_value($value) );
}

# Nunjucks' trim filter (Python str.strip semantics).
sub trim ($text) {
    my $result = $text;
    $result =~ s/\A$PY_SPACE+//;
    $result =~ s/$PY_SPACE+\z//;
    return $result;
}

# Prefix every line with $width spaces, skipping the first unless $first.
sub indent ( $text, $width, $first = 0 ) {
    return '' if $text eq '';
    my $padding = ' ' x $width;
    my @lines   = split /\n/, $text, -1;
    for my $i ( 0 .. $#lines ) {
        next if $i == 0 && !$first;
        $lines[$i] = $padding . $lines[$i];
    }
    return join "\n", @lines;
}

# ---------------------------------------------------------------------------
# default / length
# ---------------------------------------------------------------------------

# Nunjucks' default(fallback): only when the option is undefined.
sub def_ ( $value, $fallback ) {
    return is_undefined($value) ? $fallback : $value;
}

# Nunjucks' default(fallback, true): also replaces falsy values.
sub def_truthy ( $value, $fallback ) {
    return truthy($value) ? $value : $fallback;
}

# Nunjucks' length filter.
sub njk_length ($value) {
    return 0 if _is_nil($value);
    return 0 if is_bool($value);
    return scalar @$value if ref($value) eq 'ARRAY';
    return $value->len if is_params($value);
    return length $$value if is_safe($value) || is_number($value);
    return length $value unless ref $value;
    return 0;
}

# ---------------------------------------------------------------------------
# equality / membership
# ---------------------------------------------------------------------------

# Python float() for the spellings the macros see; undef when it would raise.
sub _py_float ($text) {
    my $s = $text;
    $s =~ s/\A$PY_SPACE+//;
    $s =~ s/$PY_SPACE+\z//;
    return undef
      unless $s =~ /\A[+-]?(?:(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?|inf(?:inity)?|nan)\z/i;
    no warnings 'numeric';
    return 0 + $s;
}

sub _numeric ($text) {
    return _py_float($text) // 0.0;
}

sub _bool_to_number ($value) {
    return number( $value ? '1' : '0' );
}

sub _same_number ( $left, $right ) {
    my $trimmed = trim($right);
    $trimmed = '0' if $trimmed eq '';
    my $value = _py_float($trimmed);
    return 0 unless defined $value;
    return _numeric($left) == $value ? 1 : 0;
}

# JavaScript == for the value kinds the macros compare.
sub loose_eq ( $left, $right ) {
    my $left_nil  = _is_nil($left);
    my $right_nil = _is_nil($right);
    return ( $left_nil && $right_nil ) ? 1 : 0 if $left_nil || $right_nil;

    my $left_is_bool  = is_bool($left);
    my $right_is_bool = is_bool($right);
    return ( bool_value($left) == bool_value($right) ) ? 1 : 0
      if $left_is_bool && $right_is_bool;
    return loose_eq( _bool_to_number( bool_value($left) ), $right )
      if $left_is_bool;
    return loose_eq( $left, _bool_to_number( bool_value($right) ) )
      if $right_is_bool;

    my $left_is_number  = is_number($left);
    my $right_is_number = is_number($right);
    return ( _numeric($$left) == _numeric($$right) ) ? 1 : 0
      if $left_is_number && $right_is_number;
    return _same_number( $$left, str_value($right) ) if $left_is_number;
    return _same_number( str_value($left), $$right ) if $right_is_number;

    return str_value($left) eq str_value($right) ? 1 : 0;
}

# Python == on the remaining kinds (arrays element-wise, objects by identity).
sub _py_eq ( $left, $right ) {
    return ( !defined($left) && !defined($right) ) ? 1 : 0
      if !defined($left) || !defined($right);
    return ( is_undefined($left) && is_undefined($right) ) ? 1 : 0
      if is_undefined($left) || is_undefined($right);
    if ( is_bool($left) || is_bool($right) ) {
        return ( is_bool($left) && is_bool($right) && bool_value($left) == bool_value($right) ) ? 1 : 0;
    }
    my $left_str  = !ref($left)  || is_safe($left)  || is_number($left);
    my $right_str = !ref($right) || is_safe($right) || is_number($right);
    if ( $left_str || $right_str ) {
        return 0 unless $left_str && $right_str;
        return str_value_raw($left) eq str_value_raw($right) ? 1 : 0;
    }
    if ( ref($left) eq 'ARRAY' && ref($right) eq 'ARRAY' ) {
        return 0 unless @$left == @$right;
        for my $i ( 0 .. $#$left ) {
            return 0 unless _py_eq( $left->[$i], $right->[$i] );
        }
        return 1;
    }
    return ( refaddr($left) == refaddr($right) ) ? 1 : 0;
}

sub str_value_raw ($value) {
    return ref($value) ? $$value : $value;
}

# JavaScript ===
sub strict_eq ( $left, $right ) {
    return ( is_undefined($left) && is_undefined($right) ) ? 1 : 0
      if is_undefined($left) || is_undefined($right);
    return ( !defined($left) && !defined($right) ) ? 1 : 0
      if !defined($left) || !defined($right);

    my $left_is_number  = is_number($left);
    my $right_is_number = is_number($right);
    return 0 if ( $left_is_number ? 1 : 0 ) != ( $right_is_number ? 1 : 0 );
    return ( _numeric($$left) == _numeric($$right) ) ? 1 : 0 if $left_is_number;

    if ( is_bool($left) ) {
        return ( is_bool($right) && bool_value($left) == bool_value($right) ) ? 1 : 0;
    }
    if ( !ref($left) || is_safe($left) ) {
        return 0 if ref($right) && !is_safe($right);
        return str_value_raw($left) eq str_value_raw($right) ? 1 : 0;
    }
    return _py_eq( $left, $right );
}

# Nunjucks `in` operator.
sub contains ( $needle, $haystack ) {
    return index( $$haystack, str_value($needle) ) >= 0 ? 1 : 0
      if is_safe($haystack);
    return index( $haystack, str_value($needle) ) >= 0 ? 1 : 0
      if defined($haystack) && !ref($haystack);
    if ( ref($haystack) eq 'ARRAY' ) {
        for my $item (@$haystack) {
            return 1 if strict_eq( $needle, $item );
        }
        return 0;
    }
    return $haystack->has( str_value($needle) ) ? 1 : 0 if is_params($haystack);
    return 0;
}

# (" " + option if option): a missing option contributes nothing.
sub concat_if ( $prefix, $value ) {
    return '' unless truthy($value);
    return $prefix . str_value($value);
}

# Render a heading level option, falling back when not set.
sub heading ( $level, $fallback ) {
    return truthy($level) ? str_value($level) : $fallback;
}

1;

__END__

=head1 NAME

Govuk::Nunjucks - Nunjucks-compatible filters used by the GOV.UK Frontend renderers.

=cut
