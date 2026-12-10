package Govuk::Fixtures;

# Fixture loading helpers used by the parity suite.
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/fixtures.py.

use v5.34;
use warnings;
use experimental 'signatures';

use Carp qw(croak);
use Exporter 'import';

use Govuk::Nunjucks qw(is_undefined items str_value);
use Govuk::Params qw(is_bool is_number is_params bool_value parse_json_value);

our $VERSION = '0.01';

our @EXPORT_OK = qw(fixture_components load_fixtures);
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

# One entry from a component's fixtures.json.
{

    package Govuk::Fixtures::Fixture;

    sub new ( $class, %args ) {
        return bless {
            name        => $args{name}        // '',
            options     => $args{options},
            hidden      => $args{hidden}      // 0,
            description => $args{description} // '',
            html        => $args{html}        // '',
        }, $class;
    }

    sub name        ($self) { return $self->{name} }
    sub options     ($self) { return $self->{options} }
    sub hidden      ($self) { return $self->{hidden} }
    sub description ($self) { return $self->{description} }
    sub html        ($self) { return $self->{html} }
}

# A component's whole fixtures.json file.
{

    package Govuk::Fixtures::FixtureSet;

    sub new ( $class, %args ) {
        return bless {
            component => $args{component},
            fixtures  => $args{fixtures} // [],
        }, $class;
    }

    sub component ($self) { return $self->{component} }
    sub fixtures  ($self) { return $self->{fixtures} }
}

# Python str() of a decoded scalar: null / missing -> '', numbers keep spelling.
sub _text ($value) {
    return '' if !defined($value) || is_undefined($value);
    return $$value if is_number($value);
    return str_value($value);
}

# Sorted component names under $components_dir that ship a fixtures.json.
sub fixture_components ($components_dir) {
    my $root = "$components_dir";
    opendir( my $dh, $root ) or croak "govuk: reading $root: $!";
    my @entries = sort grep { $_ ne '.' && $_ ne '..' } readdir $dh;
    closedir $dh;

    my @names;
    for my $entry (@entries) {
        next unless -d "$root/$entry";
        push @names, $entry if -f "$root/$entry/fixtures.json";
    }
    return @names;
}

# Read one component's fixtures.json; options stay as Params.
sub load_fixtures ( $components_dir, $component ) {
    my $path = "$components_dir/$component/fixtures.json";
    open( my $fh, '<:encoding(UTF-8)', $path )
      or croak "govuk: reading $path: $!";
    my $raw = do { local $/; <$fh> };
    close $fh;

    my $data = parse_json_value( $raw // '' );
    croak "govuk: parsing $path: expected a JSON object" unless is_params($data);

    my $component_name = $data->get('component');
    if ( !defined($component_name) || is_undefined($component_name) ) {
        $component_name = $component;
    }
    else {
        $component_name = _text($component_name);
    }

    my @fixtures;
    for my $item ( @{ items( $data->get('fixtures') ) } ) {
        next unless is_params($item);
        my $options = $item->get('options');
        $options = Govuk::Params->new unless is_params($options);

        my $hidden = $item->get('hidden');
        $hidden = ( is_bool($hidden) && bool_value($hidden) ) ? 1 : 0;

        push @fixtures,
          Govuk::Fixtures::Fixture->new(
            name        => _text( $item->get('name') ),
            options     => $options,
            hidden      => $hidden,
            description => _text( $item->get('description') ),
            html        => _text( $item->get('html') ),
          );
    }

    return Govuk::Fixtures::FixtureSet->new(
        component => $component_name,
        fixtures  => \@fixtures,
    );
}

1;

__END__

=head1 NAME

Govuk::Fixtures - load GOV.UK Frontend component fixtures.json files.

=cut
