use v5.34;
use warnings;

use FindBin qw($Bin);
use lib "$Bin/../lib";

use Test::More;

use Govuk::Nunjucks qw(escape truthy contains indent strict_eq loose_eq out str_value njk_length);
use Govuk::Params qw(new_params parse_json Undefined safe number is_undefined true false);

# escape: '&', '"', "'", '<', '>', '\'
is( escape('a\'b'), 'a&#39;b', "escape: single quote -> &#39;" );
like( escape('a\\b'), qr/&#92;/, 'escape: backslash -> &#92;' );
is( escape('a\\b'), 'a&#92;b', 'escape: backslash result' );
is( escape(q{&"'<>\\}), '&amp;&quot;&#39;&lt;&gt;&#92;', 'escape: full order' );
is( escape('&amp;'), '&amp;amp;', 'escape: ampersand escaped first only once' );

# truthiness (JavaScript semantics)
ok( truthy( [] ),                  'empty array is truthy' );
ok( truthy( new_params() ),        'empty object is truthy' );
ok( !truthy(undef),                'null is falsy' );
ok( !truthy( Undefined() ),        'undefined is falsy' );
ok( !truthy(''),                   'empty string is falsy' );
ok( truthy('0'),                   'string "0" is truthy' );
ok( !truthy( number('0.0') ),      'number 0.0 is falsy' );
ok( truthy( number('1') ),         'number 1 is truthy' );
ok( !truthy( false() ),            'false is falsy' );

# JSON: key order and number spelling preserved
my $p = parse_json('{"z":1.50,"a":[],"m":{},"n":null,"big":1E5}');
is( join( ',', $p->keys ), 'z,a,m,n,big', 'Params preserve insertion order' );
is( str_value( $p->get('z') ), '1.5', 'number formats like JavaScript' );
is( "${\ $p->get('z')}", '1.50', 'number keeps original spelling' );
is( "${\ $p->get('big')}", '1E5', 'exponent spelling preserved' );
ok( is_undefined( $p->get('nope') ), 'missing key is Undefined' );
ok( !is_undefined( $p->get('n') ), 'null is not Undefined' );
is( ref( Undefined() ), 'Govuk::Undefined', 'Undefined is a blessed singleton' );
is( Undefined(), Undefined(), 'Undefined is the same object every time' );

# out / Safe
is( out('<b>'),       '&lt;b&gt;', 'out escapes plain strings' );
is( out( safe('<b>') ), '<b>',     'out passes Safe through' );

# indent / contains / equality / length
is( indent( "a\nb", 2, 0 ), "a\n  b",   'indent skips first line' );
is( indent( "a\nb", 2, 1 ), "  a\n  b", 'indent can include first line' );
is( indent( '', 2, 1 ),     '',         'indent of empty string' );
ok( contains( 'x', 'abxc' ), 'contains substring' );
ok( contains( 'a', parse_json('["a","b"]') ), 'contains array member' );
ok( !contains( number('1'), parse_json('["1"]') ), 'contains uses strict equality' );
ok( contains( 'k', parse_json('{"k":1}') ), 'contains object key' );
ok( strict_eq( number('1.0'), number('1') ), 'strict_eq numeric' );
ok( !strict_eq( number('1'), '1' ), 'strict_eq number vs string' );
ok( loose_eq( number('1'), '1' ), 'loose_eq number vs string' );
ok( loose_eq( true(), number('1') ), 'loose_eq true == 1' );
ok( loose_eq( undef, Undefined() ), 'loose_eq null == undefined' );
is( njk_length( [ 1, 2, 3 ] ), 3, 'length of array' );
is( njk_length( new_params( 'a', 1 ) ), 1, 'length of object' );

done_testing;
