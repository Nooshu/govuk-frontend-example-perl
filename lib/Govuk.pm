package Govuk;

# Thin re-export of the GOV.UK Frontend Perl rendering core.

use v5.34;
use warnings;

use Govuk::Params ();
use Govuk::Nunjucks ();
use Govuk::Attributes ();
use Govuk::Fixtures ();
use Govuk::Components::Button ();
use Govuk::Components::Text ();

our $VERSION = '0.01';

our @EXPORT_OK = (
    @Govuk::Params::EXPORT_OK,
    @Govuk::Nunjucks::EXPORT_OK,
    @Govuk::Attributes::EXPORT_OK,
    @Govuk::Fixtures::EXPORT_OK,
    @Govuk::Components::Button::EXPORT_OK,
    @Govuk::Components::Text::EXPORT_OK,
);

# Several helpers are exported by more than one module (is_undefined, ...).
{
    my %seen;
    @EXPORT_OK = grep { !$seen{$_}++ } @EXPORT_OK;
}

our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

# Re-export by pulling each name from whichever module defines it.
sub import {
    my ( $class, @names ) = @_;
    my $caller = caller;
    @names = @EXPORT_OK if grep { $_ eq ':all' } @names;

    my @modules = qw(
      Govuk::Params Govuk::Nunjucks Govuk::Attributes Govuk::Fixtures
      Govuk::Components::Button Govuk::Components::Text
    );
    NAME: for my $name (@names) {
        for my $module (@modules) {
            my $code = $module->can($name) or next;
            no strict 'refs';
            *{"${caller}::$name"} = $code;
            next NAME;
        }
        require Carp;
        Carp::croak(qq{"$name" is not exported by the Govuk module});
    }
    return;
}

1;

__END__

=head1 NAME

Govuk - convenience re-export of the Govuk::* rendering modules.

=head1 SYNOPSIS

    use Govuk qw(:all);

=cut
