package GovukExample::Catalogue;

# Component catalogue copy, the installed component list, fixture lookup, and the parity banner
# shown on each component preview.

use v5.34;
use warnings;
use experimental 'signatures';

use Exporter 'import';
use Mojo::File qw(path);

use Govuk::Fixtures qw(load_fixtures);
use Govuk::Params qw(new_params);

our @EXPORT_OK = qw(describe described_names title_from_kebab is_component_name select_fixture parity_banner);

my $DESIGN_SYSTEM = 'https://design-system.service.gov.uk/components';
my $LABELS_GUIDE  = 'https://design-system.service.gov.uk/get-started/labels-legends-headings/';

# Hand-written copy for each component in the pinned release: the package ships fixtures and
# macros, not descriptions. Each entry is [title, description, optional Design System URL]; the
# URL defaults to "$DESIGN_SYSTEM/<name>/".
my %DETAILS = (
    'accordion'       => [ 'Accordion',       'Lets users show and hide sections of related content.' ],
    'back-link'       => [ 'Back link',       'Link to the previous page in a journey.' ],
    'breadcrumbs'     => [ 'Breadcrumbs',     'Helps users move between levels of a section.' ],
    'button'          => [ 'Button',          'Starts or continues an action.' ],
    'character-count' => [ 'Character count', 'Shows how many characters are left in a textarea.' ],
    'checkboxes'      => [ 'Checkboxes',      'Lets users select one or more options.' ],
    'cookie-banner'   => [ 'Cookie banner',   'Asks users to accept or reject analytics cookies.' ],
    'date-input'      => [ 'Date input',      'Asks users for a date they already know.' ],
    'details'         => [ 'Details',         'Hides content that only some users need.' ],
    'error-message'   => [ 'Error message',   'Tells users how to fix a field that failed validation.' ],
    'error-summary'   => [ 'Error summary',   'Summarises form errors at the top of the page.' ],
    'exit-this-page'  =>
      [ 'Exit this page', 'Lets users leave a page quickly. For services where someone may be in danger.' ],
    'feedback' => [ 'Feedback', 'Asks users what they think of a page. Trial component in Frontend 6.5.' ],
    'fieldset' => [ 'Fieldset', 'Groups related form fields, such as an address.' ],
    'file-upload'    => [ 'File upload', 'Lets users select a file to upload.' ],
    'footer'         => [ 'Footer',      'Page footer with Open Government Licence and Crown copyright.' ],
    'generic-header' => [
        'Generic header',
        'Header for services that are not branded as GOV.UK. Shown in the catalogue only.',
        'https://design-system.service.gov.uk/styles/page-template/',
    ],
    'header' => [ 'Header', 'The GOV.UK masthead.' ],
    'hint'   => [
        'Hint', 'Extra help for a form field. Form controls include it; the catalogue shows it on its own.',
        $LABELS_GUIDE,
    ],
    'input'      => [ 'Text input', 'Lets users enter a single line of text.', "$DESIGN_SYSTEM/text-input/" ],
    'inset-text' => [ 'Inset text', 'Draws attention to important content on the page.' ],
    'label'      => [
        'Label', 'Labels a form field. Form controls include it; the catalogue shows it on its own.',
        $LABELS_GUIDE,
    ],
    'language-navigation' =>
      [ 'Language navigation', 'Lets users switch between languages. Trial component in Frontend 6.5.' ],
    'notification-banner' => [ 'Notification banner', 'Tells users about something that affects the whole service.' ],
    'pagination'          => [ 'Pagination',          'Splits a long list across pages.' ],
    'panel'               => [ 'Panel',               'Confirms a transaction is complete.' ],
    'password-input' => [ 'Password input', 'Lets users enter a password, with a control to show or hide it.' ],
    'phase-banner'   => [ 'Phase banner',   'Shows users that the service is still being tried out.' ],
    'radios'         => [ 'Radios',         'Lets users select one option from a list.' ],
    'select'         => [ 'Select',         'Lets users choose one option from a long list.' ],
    'service-navigation' => [ 'Service navigation', 'Shows the service name under the GOV.UK masthead.' ],
    'skip-link'          => [ 'Skip link',          'Lets keyboard users skip to the main content.' ],
    'summary-list'       => [ 'Summary list',       'Summarises answers so users can check them.' ],
    'table'              => [ 'Table',              'Shows information in rows and columns.' ],
    'tabs' =>
      [ 'Tabs', 'Lets users switch between related views. Content stays in the page without JavaScript.' ],
    'tag'       => [ 'Tag',       'Shows a short status, such as on a task list.' ],
    'task-list' => [ 'Task list', 'Shows the tasks in an application and whether they are done.' ],
    'textarea'  => [
        'Textarea',
        'Lets users enter more than one line of text. This service uses character count, which includes a textarea.',
    ],
    'warning-text' => [ 'Warning text', 'Tells users about something important before they continue.' ],
);

my $COMPONENT_NAME = qr/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/;

sub is_component_name ($name) { return ( defined $name && $name =~ $COMPONENT_NAME ) ? 1 : 0 }

# "date-input" -> "Date Input", for components a Frontend upgrade adds before this copy does.
sub title_from_kebab ($name) {
    return join ' ', map { ucfirst } split /-/, $name;
}

sub described_names () { return sort keys %DETAILS }

# Catalogue copy for one component; unknown components get an entry derived from the name so a
# Frontend upgrade never leaves a gap.
sub describe ($name) {
    if ( my $known = $DETAILS{$name} ) {
        my ( $title, $description, $url ) = @$known;
        return { name => $name, title => $title, description => $description, url => $url // "$DESIGN_SYSTEM/$name/" };
    }
    return {
        name        => $name,
        title       => title_from_kebab($name),
        description => 'GOV.UK Frontend component.',
        url         => "$DESIGN_SYSTEM/$name/",
    };
}

# Notification banner options reporting whether rendered HTML matched the fixture.
sub parity_banner ($matches) {
    return new_params(
        type      => 'success',
        titleText => 'HTML matches the fixture',
        text      => 'The macro output is the same as the official fixture HTML.',
    ) if $matches;
    return new_params(
        titleText => 'HTML does not match the fixture',
        text      => 'The macro output is different from the official fixture HTML.',
    );
}

# A named fixture when it exists; otherwise the first visible one, falling back to the first
# fixture of all when every one is hidden. Undef when nothing matches.
sub select_fixture ( $fixtures, $requested ) {
    if ( defined $requested && $requested ne '' ) {
        my ($match) = grep { $_->name eq $requested } @$fixtures;
        return $match;
    }
    my ($visible) = grep { !$_->hidden } @$fixtures;
    return $visible // $fixtures->[0];
}

# ---------------------------------------------------------------------------
# Library: the installed components directory, with fixtures cached after first read.
# ---------------------------------------------------------------------------

sub new ( $class, $components_root ) {
    return bless { root => path($components_root), cache => {} }, $class;
}

# Component directory names in the installed package, sorted; empty when not installed.
sub names ($self) {
    return () unless -d $self->{root};
    return sort map { $_->basename } grep { -d $_ && is_component_name( $_->basename ) }
      $self->{root}->list( { dir => 1 } )->each;
}

sub has ( $self, $name ) {
    return 0 unless is_component_name($name);
    return -f $self->{root}->child( $name, 'fixtures.json' ) ? 1 : 0;
}

# Govuk::Fixtures::FixtureSet for one component (options stay ordered Params), or undef.
sub fixture_set ( $self, $name ) {
    return undef unless $self->has($name);
    return $self->{cache}{$name} //= load_fixtures( "$self->{root}", $name );
}

sub fixture ( $self, $name, $fixture_name ) {
    my $set = $self->fixture_set($name) // return undef;
    my ($match) = grep { $_->name eq ( $fixture_name // '' ) } @{ $set->fixtures };
    return $match;
}

sub catalogue ($self) {
    return [ map { describe($_) } $self->names ];
}

1;
