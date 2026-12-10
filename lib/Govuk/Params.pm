package Govuk::Params;

# Ordered Params and JSON decoding for GOV.UK Frontend macro options.
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/params.py.
#
# Value model (mirrors the Python port):
#
#   JSON / Nunjucks      Perl representation
#   -----------------    ---------------------------------------------------
#   missing option       Undefined()  -- blessed singleton, class Govuk::Undefined
#   null                 undef
#   string               plain non-reference scalar
#   trusted HTML         Govuk::Safe   (blessed scalar ref, see safe())
#   number               Govuk::Number (blessed scalar ref keeping spelling)
#   true / false         Govuk::Bool   singletons, see true() / false()
#   array                ARRAY reference
#   object               Govuk::Params (insertion-ordered)

use v5.34;
use warnings;
use experimental 'signatures';

use Carp qw(croak);
use Exporter 'import';
use Scalar::Util qw(blessed refaddr);

our $VERSION = '0.01';

our @EXPORT_OK = qw(
  Undefined
  true
  false
  safe
  number
  new_params
  parse_json
  parse_json_value
  params_from_mapping
  is_undefined
  is_safe
  is_number
  is_bool
  is_params
  bool_value
);
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

# ---------------------------------------------------------------------------
# Undefined sentinel (distinct from JSON null / Perl undef)
# ---------------------------------------------------------------------------

{

    package Govuk::Undefined;
    use overload
      'bool'   => sub { 0 },
      '""'     => sub { '' },
      fallback => 1;
}

my $UNDEF = bless( \( my $undef_slot = 'undefined' ), 'Govuk::Undefined' );

sub Undefined :prototype() { return $UNDEF }

sub is_undefined ($value) {
    return ( blessed($value) && refaddr($value) == refaddr($UNDEF) ) ? 1 : 0;
}

# ---------------------------------------------------------------------------
# Safe: trusted HTML emitted without escaping (Nunjucks SafeString)
# ---------------------------------------------------------------------------

{

    package Govuk::Safe;
    use overload
      '""'     => sub { ${ $_[0] } },
      'bool'   => sub { 1 },
      fallback => 1;
}

sub safe ($value = '') {
    my $text = defined $value ? "$value" : '';
    return bless \$text, 'Govuk::Safe';
}

sub is_safe ($value) {
    return ( blessed($value) && $value->isa('Govuk::Safe') ) ? 1 : 0;
}

# ---------------------------------------------------------------------------
# Number: JSON number preserving original spelling
# ---------------------------------------------------------------------------

{

    package Govuk::Number;
    use overload
      '""'     => sub { ${ $_[0] } },
      'bool'   => sub { 1 },
      fallback => 1;

    sub as_int ($self) {
        my $text = $$self;
        return $text =~ /\A[+-]?[0-9]+\z/ ? 0 + $text : undef;
    }

    sub as_float ($self) {
        no warnings 'numeric';
        return 0 + $$self;
    }
}

sub number ($value) {
    croak 'number() needs a defined value' unless defined $value;
    my $text = "$value";
    return bless \$text, 'Govuk::Number';
}

sub is_number ($value) {
    return ( blessed($value) && $value->isa('Govuk::Number') ) ? 1 : 0;
}

# ---------------------------------------------------------------------------
# Bool: JSON true / false (kept distinct from strings and numbers)
# ---------------------------------------------------------------------------

{

    package Govuk::Bool;
    use overload
      'bool'   => sub { ${ $_[0] } ? 1 : 0 },
      '""'     => sub { ${ $_[0] } ? 'true' : 'false' },
      fallback => 1;
}

my $TRUE  = bless( \( my $true_slot  = 1 ), 'Govuk::Bool' );
my $FALSE = bless( \( my $false_slot = 0 ), 'Govuk::Bool' );

sub true :prototype()  { return $TRUE }
sub false :prototype() { return $FALSE }

sub is_bool ($value) {
    return 0 unless blessed($value);
    return 1 if $value->isa('Govuk::Bool');
    return 1 if $value->isa('JSON::PP::Boolean');
    return 0;
}

# Perl truth (1/0) of a Bool value; 0 for anything that is not a Bool.
sub bool_value ($value) {
    return 0 unless is_bool($value);
    return $$value ? 1 : 0;
}

# ---------------------------------------------------------------------------
# Params: ordered set of component options (Nunjucks object literal)
# ---------------------------------------------------------------------------

sub new ($class) {
    return bless { _keys => [], _values => {} }, $class;
}

sub set ( $self, $key, $value ) {
    push @{ $self->{_keys} }, $key unless exists $self->{_values}{$key};
    $self->{_values}{$key} = $value;
    return;
}

sub get ( $self, $key ) {
    return $UNDEF unless exists $self->{_values}{$key};
    return $self->{_values}{$key};
}

sub has ( $self, $key ) {
    return exists $self->{_values}{$key} ? 1 : 0;
}

# Keys in insertion order.
sub keys ($self) {
    return @{ $self->{_keys} };
}

sub len ($self) {
    return scalar @{ $self->{_keys} };
}

# List of [key, value] pairs in insertion order.
sub items ($self) {
    return map { [ $_, $self->{_values}{$_} ] } @{ $self->{_keys} };
}

sub is_params ($value) {
    return ( blessed($value) && $value->isa('Govuk::Params') ) ? 1 : 0;
}

# Build Params from alternating key/value arguments.
sub new_params (@pairs) {
    croak 'new_params needs an even number of arguments' if @pairs % 2;
    my $params = Govuk::Params->new;
    for ( my $i = 0 ; $i < @pairs ; $i += 2 ) {
        my $key = $pairs[$i];
        croak "new_params key $i is not a string"
          if !defined $key || ref $key;
        $params->set( $key, $pairs[ $i + 1 ] );
    }
    return $params;
}

# ---------------------------------------------------------------------------
# JSON decoding preserving object key order and number spelling.
#
# The cursor is pos($$t); the text is passed by reference so large fixture
# files are never copied while scanning.
# ---------------------------------------------------------------------------

# Decode a JSON value from a character string.
sub parse_json_value ($data) {
    croak 'parse_json_value needs a defined value' unless defined $data;
    my $text = $data;
    pos($text) = 0;
    return _scan( \$text );
}

sub parse_json ($data) {
    return parse_json_value($data);
}

sub _fail ( $t, $message, $at = undef ) {
    $at //= pos($$t) // 0;
    croak sprintf( 'govuk: JSON decode error: %s: char %d', $message, $at );
}

sub _skip_ws ($t) {
    $$t =~ /\G[ \t\r\n]+/gc;
    return;
}

# Character under the cursor ('' at end of input).
sub _peek ($t) {
    return substr( $$t, pos($$t) // 0, 1 );
}

sub _scan ($t) {
    _skip_ws($t);
    my $idx = pos($$t) // 0;
    _fail( $t, 'Expecting value', $idx ) if $idx >= length $$t;

    my $ch = substr( $$t, $idx, 1 );
    return _scan_object($t) if $ch eq '{';
    return _scan_array($t)  if $ch eq '[';
    return _scan_string($t) if $ch eq '"';
    return $TRUE            if $ch eq 't' && $$t =~ /\Gtrue/gc;
    return $FALSE           if $ch eq 'f' && $$t =~ /\Gfalse/gc;
    return undef            if $ch eq 'n' && $$t =~ /\Gnull/gc;        ## no critic
    return _scan_number($t) if $ch =~ /\A[-0-9]\z/;

    _fail( $t, "Unexpected character '$ch'", $idx );
}

sub _scan_object ($t) {
    $$t =~ /\G\{/gc or _fail($t, 'Expecting object');
    my $obj = Govuk::Params->new;
    _skip_ws($t);
    return $obj if $$t =~ /\G\}/gc;
    while (1) {
        _skip_ws($t);
        _fail( $t, 'Expecting property name' ) unless _peek($t) eq '"';
        my $key = _scan_string($t);
        _skip_ws($t);
        _fail( $t, "Expecting ':'" ) unless $$t =~ /\G:/gc;
        my $value = _scan($t);
        $obj->set( $key, $value );
        _skip_ws($t);
        return $obj if $$t =~ /\G\}/gc;
        _fail( $t, "Expecting ',' or '}'" ) unless $$t =~ /\G,/gc;
    }
}

sub _scan_array ($t) {
    $$t =~ /\G\[/gc or _fail($t, 'Expecting array');
    my @items;
    _skip_ws($t);
    return [] if $$t =~ /\G\]/gc;
    while (1) {
        my $value = _scan($t);
        push @items, $value;
        _skip_ws($t);
        return \@items if $$t =~ /\G\]/gc;
        _fail( $t, "Expecting ',' or ']'" ) unless $$t =~ /\G,/gc;
    }
}

my %SIMPLE_ESCAPES = (
    '"'  => '"',
    '\\' => '\\',
    '/'  => '/',
    'b'  => "\x08",
    'f'  => "\x0c",
    'n'  => "\n",
    'r'  => "\r",
    't'  => "\t",
);

# Cursor must sit on the opening quote; returns the decoded string.
sub _scan_string ($t) {
    no warnings qw(surrogate nonchar non_unicode);
    my $start = pos($$t) // 0;
    $$t =~ /\G"/gc or _fail( $t, 'Expecting string', $start );
    my $out = '';
    while (1) {
        $out .= $1 if $$t =~ /\G([^"\\\x00-\x1f]+)/gc;
        return $out if $$t =~ /\G"/gc;
        if ( $$t =~ /\G\\u([0-9a-fA-F]{4})/gc ) {
            my $cp = hex $1;
            if (   $cp >= 0xD800
                && $cp <= 0xDBFF
                && $$t =~ /\G\\u([dD][c-fC-F][0-9a-fA-F]{2})/gc )
            {
                $cp = 0x10000 + ( ( $cp - 0xD800 ) << 10 ) + ( hex($1) - 0xDC00 );
            }
            $out .= chr $cp;
        }
        elsif ( $$t =~ /\G\\(["\\\/bfnrt])/gc ) {
            $out .= $SIMPLE_ESCAPES{$1};
        }
        elsif ( $$t =~ /\G\\/gc ) {
            _fail( $t, 'Invalid \\escape', ( pos($$t) // 1 ) - 1 );
        }
        elsif ( pos($$t) >= length $$t ) {
            _fail( $t, 'Unterminated string starting at', $start );
        }
        else {
            _fail( $t, 'Invalid control character at' );
        }
    }
}

sub _scan_number ($t) {
    my $start = pos($$t) // 0;
    $$t =~ /\G-/gc;
    $$t =~ /\G(?:0|[0-9]+)/gc or _fail( $t, 'Invalid number', $start );
    if ( $$t =~ /\G\./gc ) {
        $$t =~ /\G[0-9]+/gc or _fail( $t, 'Invalid number', $start );
    }
    if ( $$t =~ /\G[eE]/gc ) {
        $$t =~ /\G[+-]/gc;
        $$t =~ /\G[0-9]+/gc or _fail( $t, 'Invalid number', $start );
    }
    my $end = pos($$t);
    return number( substr( $$t, $start, $end - $start ) );
}

# ---------------------------------------------------------------------------
# Conversion from plain Perl data
# ---------------------------------------------------------------------------

# Convert a plain hashref into Params recursively. Perl hashes carry no
# insertion order, so keys are taken in sorted order; pass a Params (or build
# one with new_params) when order matters.
sub params_from_mapping ($data) {
    return Govuk::Params->new unless defined $data;
    return $data if is_params($data);
    croak 'params_from_mapping expects a hash reference'
      unless ref($data) eq 'HASH';
    my $result = Govuk::Params->new;
    for my $key ( sort CORE::keys %$data ) {
        $result->set( $key, _coerce( $data->{$key} ) );
    }
    return $result;
}

sub _is_perl_number ($value) {
    require B;
    my $flags = B::svref_2object( \$value )->FLAGS;
    return ( $flags & ( B::SVp_IOK() | B::SVp_NOK() ) )
      && !( $flags & B::SVp_POK() ) ? 1 : 0;
}

sub _coerce ($value) {
    return undef unless defined $value;    ## no critic
    my $ref = ref $value;
    if ($ref) {
        return params_from_mapping($value) if $ref eq 'HASH';
        return [ map { _coerce($_) } @$value ] if $ref eq 'ARRAY';
        return $TRUE  if is_bool($value) && $$value;
        return $FALSE if is_bool($value);
        return $value;
    }
    return $value unless _is_perl_number($value);
    return number( int($value) ) if $value == int($value);

    # Mirrors the Python port: six decimal places, trailing zeros trimmed.
    my $text = sprintf( '%f', $value );
    $text =~ s/0+\z//;
    $text =~ s/\.\z//;
    return number( length $text ? $text : '0' );
}

1;

__END__

=head1 NAME

Govuk::Params - ordered component options, value wrappers and order/spelling
preserving JSON decoding for the GOV.UK Frontend Perl renderers.

=head1 SYNOPSIS

    use Govuk::Params qw(new_params parse_json Undefined safe is_undefined);

    my $p = parse_json('{"text":"Save","count":1.50}');
    $p->get('text');               # "Save"
    is_undefined($p->get('nope')); # 1
    "${\ $p->get('count')}";       # "1.50" (spelling preserved)

=cut
