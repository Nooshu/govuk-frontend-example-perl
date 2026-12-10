package GovukExample::Service;

# The fishing rod licence application: steps, validation, saving answers, and the GOV.UK
# component options each question page needs.
#
# An application is a plain hash (licence_length, full_name, day, month, year, country, email,
# submitted, reference, completed => [step ids]). Every save_* function returns a new hash rather
# than changing the one it was given.

use v5.34;
use warnings;
use utf8;
use experimental 'signatures';

use Exporter 'import';
use List::Util qw(any first);

use Govuk::Params qw(new_params true false);

our @EXPORT_OK = qw(
  STEP_LICENCE_LENGTH STEP_NAME STEP_DATE_OF_BIRTH STEP_WHERE_YOU_WILL_FISH STEP_EMAIL
  steps step_by_id step_by_path next_step previous_step
  new_application is_completed first_incomplete_step required_steps_complete
  clean as_licence_length label_for countries licence_lengths licence_fees
  validate_licence_length validate_name validate_date_of_birth validate_country validate_email
  validate_cookie_choice
  save_licence save_name save_date save_country save_email
  error_summary licence_fields name_field date_field country_fields email_field cookie_fields
  summary_rows fees_table help_accordion guidance_tabs confirmation_panel
);
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

use constant {
    STEP_LICENCE_LENGTH      => 'licence-length',
    STEP_NAME                => 'name',
    STEP_DATE_OF_BIRTH       => 'date-of-birth',
    STEP_WHERE_YOU_WILL_FISH => 'where-you-will-fish',
    STEP_EMAIL               => 'email',
};

# ---------------------------------------------------------------------------
# Options
# ---------------------------------------------------------------------------

my @COUNTRIES = (
    { value => 'England',  text => 'England' },
    { value => 'Wales',    text => 'Wales' },
    { value => 'Scotland', text => 'Scotland' },
);

my @LICENCE_LENGTHS = (
    { value => '1-day',     text => '1 day' },
    { value => '8-days',    text => '8 days' },
    { value => '12-months', text => '12 months' },
);

my @LICENCE_FEES = (
    { text => '1 day',     fee => '£7.10' },
    { text => '8 days',    fee => '£14.20' },
    { text => '12 months', fee => '£36.80' },
);

sub countries       () { return map { +{%$_} } @COUNTRIES }
sub licence_lengths () { return map { +{%$_} } @LICENCE_LENGTHS }
sub licence_fees    () { return map { +{%$_} } @LICENCE_FEES }

# The label for a selected value; an unknown value comes back unchanged.
sub label_for ( $options, $value ) {
    my $match = first { $_->{value} eq $value } @$options;
    return $match ? $match->{text} : $value;
}

# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------

my @STEPS = (
    { id => STEP_LICENCE_LENGTH,      path => '/licence-length',      heading => 'How long do you need the licence for?' },
    { id => STEP_NAME,                path => '/name',                heading => 'What is your full name?' },
    { id => STEP_DATE_OF_BIRTH,       path => '/date-of-birth',       heading => 'What is your date of birth?' },
    { id => STEP_WHERE_YOU_WILL_FISH, path => '/where-you-will-fish', heading => 'Where will you fish?' },
    { id => STEP_EMAIL,               path => '/email',               heading => 'What is your email address?' },
);

# Question pages in journey order (copies, so callers cannot reorder the journey).
sub steps () { return map { +{%$_} } @STEPS }

sub _index_of ($id) {
    for my $index ( 0 .. $#STEPS ) {
        return $index if $STEPS[$index]{id} eq $id;
    }
    return -1;
}

sub step_by_id ($id) {
    my $index = _index_of($id);
    return $index < 0 ? undef : { %{ $STEPS[$index] } };
}

sub step_by_path ($path) {
    my $step = first { $_->{path} eq $path } @STEPS;
    return $step ? {%$step} : undef;
}

# The question after id, or undef after the last one.
sub next_step ($id) {
    my $index = _index_of($id);
    return undef if $index < 0 || $index + 1 > $#STEPS;
    return { %{ $STEPS[ $index + 1 ] } };
}

# The question before id, or undef on the first one.
sub previous_step ($id) {
    my $index = _index_of($id);
    return undef if $index <= 0;
    return { %{ $STEPS[ $index - 1 ] } };
}

# ---------------------------------------------------------------------------
# Application
# ---------------------------------------------------------------------------

sub new_application () {
    return {
        licence_length => '',
        full_name      => '',
        day            => '',
        month          => '',
        year           => '',
        country        => '',
        email          => '',
        submitted      => 0,
        reference      => '',
        completed      => [],
    };
}

sub is_completed ( $application, $id ) {
    return ( any { $_ eq $id } @{ $application->{completed} } ) ? 1 : 0;
}

# The first unanswered question, or undef when the applicant can check their answers.
sub first_incomplete_step ($application) {
    my $step = first { !is_completed( $application, $_->{id} ) } @STEPS;
    return $step ? {%$step} : undef;
}

sub required_steps_complete ($application) {
    return defined first_incomplete_step($application) ? 0 : 1;
}

# ---------------------------------------------------------------------------
# Validation
#
# Each validator returns a list of field errors: { field, href, text }. An empty list means the
# answer can be saved.
# ---------------------------------------------------------------------------

# Trim surrounding whitespace from a posted value.
sub clean ($value) {
    my $text = $value // '';
    $text =~ s/\A\s+//;
    $text =~ s/\s+\z//;
    return $text;
}

sub _error ( $field, $href, $text ) {
    return { field => $field, href => $href, text => $text };
}

sub validate_licence_length ($value) {
    return () if any { $_->{value} eq ( $value // '' ) } @LICENCE_LENGTHS;
    return _error( 'licence-length', '#licence-length', 'Select how long you need the licence for' );
}

sub validate_name ($full_name) {
    my $length = length clean($full_name);
    return _error( 'full-name', '#full-name', 'Enter your full name' ) if $length < 2;
    return _error( 'full-name', '#full-name', 'Full name must be 100 characters or fewer' )
      if $length > 100;
    return ();
}

# The applicant must be 13 or older today, compared in UTC. `now` is epoch seconds.
sub validate_date_of_birth ( $day, $month, $year, $now ) {
    my $fail = sub ($text) { _error( 'date-of-birth', '#date-of-birth-day', $text ) };
    ( $day, $month, $year ) = map { clean($_) } $day, $month, $year;

    return $fail->('Enter your date of birth') if $day eq '' || $month eq '' || $year eq '';
    return $fail->('Enter a real date of birth')
      unless $day =~ /\A[0-9]{1,2}\z/ && $month =~ /\A[0-9]{1,2}\z/ && $year =~ /\A[0-9]{4}\z/;
    return $fail->('Enter a real date of birth')
      unless $month >= 1 && $month <= 12 && $day >= 1 && $day <= _days_in_month( $year, $month );

    my ( undef, undef, undef, $today_day, $today_month, $today_year ) = gmtime $now;
    my @today = ( $today_year + 1900, $today_month + 1, $today_day );
    my @born  = ( 0 + $year, 0 + $month, 0 + $day );

    return $fail->('Date of birth must be in the past') if _compare_dates( \@born, \@today ) > 0;
    return $fail->('You must be at least 13 to use this example') if _age_on( \@born, \@today ) < 13;
    return ();
}

sub validate_country ($country) {
    return () if any { $_->{value} eq ( $country // '' ) } @COUNTRIES;
    return _error( 'country', '#country', 'Select where you will fish' );
}

# Go's \s is ASCII whitespace only, so the pattern spells that set out.
my $EMAIL_PATTERN = qr/\A[^\t\n\f\r @]+@[^\t\n\f\r @]+\.[^\t\n\f\r @]+\z/;

sub validate_email ($email) {
    return () if clean($email) =~ $EMAIL_PATTERN;
    return _error( 'email', '#email', 'Enter an email address in the correct format, like name@example.com' );
}

sub validate_cookie_choice ($value) {
    my $choice = $value // '';
    return () if $choice eq 'yes' || $choice eq 'no';
    return _error( 'analytics', '#analytics', 'Select yes if you want to accept analytics cookies' );
}

sub _is_leap ($year) {
    return ( $year % 4 == 0 && $year % 100 != 0 ) || $year % 400 == 0;
}

sub _days_in_month ( $year, $month ) {
    return 29 if $month == 2 && _is_leap($year);
    return (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[ $month - 1 ];
}

sub _compare_dates ( $left, $right ) {
    return $left->[0] <=> $right->[0] || $left->[1] <=> $right->[1] || $left->[2] <=> $right->[2];
}

sub _age_on ( $born, $today ) {
    my $age = $today->[0] - $born->[0];
    my $month_delta = $today->[1] - $born->[1];
    $age-- if $month_delta < 0 || ( $month_delta == 0 && $today->[2] < $born->[2] );
    return $age;
}

# ---------------------------------------------------------------------------
# Saving answers
#
# Invalid answers are kept so the question can show them back, but the step is only marked
# complete when validation passed.
# ---------------------------------------------------------------------------

sub as_licence_length ($value) {
    my $text = $value // '';
    return ( any { $_->{value} eq $text } @LICENCE_LENGTHS ) ? $text : '';
}

sub _finish ( $completed, $id, $valid ) {
    my @others = grep { $_ ne $id } @$completed;
    return \@others unless $valid;
    return @others == @$completed ? [ @$completed, $id ] : [@$completed];
}

sub _save ( $application, $id, $valid, %answers ) {
    return {
        %$application,
        %answers,
        completed => _finish( $application->{completed}, $id, $valid ),
    };
}

sub save_licence ( $application, $value, $valid ) {
    return _save( $application, STEP_LICENCE_LENGTH, $valid, licence_length => as_licence_length($value) );
}

sub save_name ( $application, $full_name, $valid ) {
    return _save( $application, STEP_NAME, $valid, full_name => clean($full_name) );
}

# The date is stored exactly as typed so a wrong date can be corrected.
sub save_date ( $application, $day, $month, $year, $valid ) {
    return _save(
        $application, STEP_DATE_OF_BIRTH, $valid,
        day   => clean($day),
        month => clean($month),
        year  => clean($year),
    );
}

sub save_country ( $application, $country, $valid ) {
    return _save( $application, STEP_WHERE_YOU_WILL_FISH, $valid, country => clean($country) );
}

sub save_email ( $application, $email, $valid ) {
    return _save( $application, STEP_EMAIL, $valid, email => clean($email) );
}

# ---------------------------------------------------------------------------
# Component options for each question page
# ---------------------------------------------------------------------------

sub _message_for ( $errors, $field ) {
    my $match = first { $_->{field} eq $field } @$errors;
    return $match ? $match->{text} : undef;
}

sub _with_error ( $params, $errors, $field ) {
    my $message = _message_for( $errors, $field );
    $params->set( errorMessage => new_params( text => $message ) ) if defined $message;
    return $params;
}

sub _page_legend ($text) {
    return new_params(
        legend => new_params( text => $text, isPageHeading => true, classes => 'govuk-fieldset__legend--l' ) );
}

sub _page_label ($text) {
    return new_params( text => $text, isPageHeading => true, classes => 'govuk-label--l' );
}

# Radio items with the first item carrying the id the error summary links to.
sub _radio_items ( $options, $id, $selected ) {
    my @items;
    for my $index ( 0 .. $#$options ) {
        my $option = $options->[$index];
        my $item   = new_params(
            value   => $option->{value},
            text    => $option->{text},
            checked => ( $selected eq $option->{value} ? true : false ),
        );
        $item->set( id => $id ) if $index == 0;
        push @items, $item;
    }
    return \@items;
}

# Error summary options, or undef when the page has no errors.
sub error_summary ($errors) {
    return undef unless @$errors;
    return new_params(
        titleText => 'There is a problem',
        errorList => [ map { new_params( text => $_->{text}, href => $_->{href} ) } @$errors ],
    );
}

sub licence_fields ( $application, $errors ) {
    my $radios = new_params(
        idPrefix => 'licence-length',
        name     => 'licence-length',
        fieldset => _page_legend('How long do you need the licence for?'),
        items    => _radio_items( \@LICENCE_LENGTHS, 'licence-length', $application->{licence_length} ),
    );
    return { radios => _with_error( $radios, $errors, 'licence-length' ) };
}

sub name_field ( $application, $errors ) {
    my $input = new_params(
        id           => 'full-name',
        name         => 'full-name',
        label        => _page_label('What is your full name?'),
        value        => $application->{full_name},
        autocomplete => 'name',
    );
    return { fullName => _with_error( $input, $errors, 'full-name' ) };
}

sub date_field ( $application, $errors ) {
    my $date = new_params(
        id         => 'date-of-birth',
        namePrefix => 'date-of-birth',
        fieldset   => _page_legend('What is your date of birth?'),
        hint       => new_params( text => 'For example, 31 3 1980' ),
        items      => [
            new_params( name => 'day',   value => $application->{day} ),
            new_params( name => 'month', value => $application->{month} ),
            new_params( name => 'year',  value => $application->{year} ),
        ],
    );
    return { dateOfBirth => _with_error( $date, $errors, 'date-of-birth' ) };
}

sub country_fields ( $application, $errors ) {
    my $radios = new_params(
        idPrefix => 'country',
        name     => 'country',
        fieldset => _page_legend('Where will you fish?'),
        hint     => new_params( text => 'This example is fictional. It does not check a real fishing area.' ),
        items    => _radio_items( \@COUNTRIES, 'country', $application->{country} ),
    );
    return { radios => _with_error( $radios, $errors, 'country' ) };
}

sub email_field ( $application, $errors ) {
    my $input = new_params(
        id           => 'email',
        name         => 'email',
        label        => _page_label('What is your email address?'),
        value        => $application->{email},
        type         => 'email',
        autocomplete => 'email',
        spellcheck   => false,
        hint         => new_params( text => 'This example stores the address in your browser session only.' ),
    );
    return { email => _with_error( $input, $errors, 'email' ) };
}

# `choice` is 'accept', 'reject' or '' when the applicant has not chosen.
sub cookie_fields ( $choice, $errors ) {
    my $selected = $choice eq 'accept' ? 'yes' : $choice eq 'reject' ? 'no' : '';
    my $radios   = new_params(
        idPrefix => 'analytics',
        name     => 'analytics',
        fieldset => _page_legend('Do you want to accept analytics cookies?'),
        hint     => new_params( text => 'This example stores your choice. It does not set analytics cookies.' ),
        items    => _radio_items(
            [ { value => 'yes', text => 'Yes' }, { value => 'no', text => 'No' } ],
            'analytics', $selected,
        ),
    );
    return { radios => _with_error( $radios, $errors, 'analytics' ) };
}

# ---------------------------------------------------------------------------
# Check answers, confirmation and supporting content
# ---------------------------------------------------------------------------

sub _summary_row ( $key, $value, $href, $hidden ) {
    my $shown = clean($value) eq '' ? 'Not provided' : $value;
    return new_params(
        key     => new_params( text => $key ),
        value   => new_params( text => $shown ),
        actions => new_params(
            items => [
                new_params(
                    href               => "$href?return=check-answers",
                    text               => 'Change',
                    visuallyHiddenText => $hidden,
                )
            ]
        ),
    );
}

sub _date_of_birth_text ($application) {
    my @parts = map { clean( $application->{$_} ) } qw(day month year);
    return ( grep { $_ eq '' } @parts ) ? '' : join ' ', @parts;
}

# Check-your-answers rows, each with a change link back to its question.
sub summary_rows ($application) {
    return [
        _summary_row(
            'Licence length', label_for( \@LICENCE_LENGTHS, $application->{licence_length} ),
            '/licence-length', 'licence length'
        ),
        _summary_row( 'Name',                $application->{full_name},           '/name',                'name' ),
        _summary_row( 'Date of birth',       _date_of_birth_text($application),   '/date-of-birth',       'date of birth' ),
        _summary_row( 'Where you will fish', $application->{country},             '/where-you-will-fish', 'where you will fish' ),
        _summary_row( 'Email address',       $application->{email},               '/email',               'email address' ),
    ];
}

sub fees_table () {
    return new_params(
        caption           => 'Rod licence fees',
        captionClasses    => 'govuk-table__caption--m',
        firstCellIsHeader => true,
        head => [ new_params( text => 'Licence' ), new_params( text => 'Fee', format => 'numeric' ) ],
        rows => [
            map { [ new_params( text => $_->{text} ), new_params( text => $_->{fee}, format => 'numeric' ) ] }
              @LICENCE_FEES
        ],
    );
}

sub help_accordion () {
    my $item = sub ( $heading, $kind, $content ) {
        new_params( heading => new_params( text => $heading ), content => new_params( $kind => $content ) );
    };
    return new_params(
        id    => 'help',
        items => [
            $item->(
                'Who can apply', text =>
                  'You can apply if you are 13 or over and you will fish with a rod in England, Wales or Scotland.'
            ),
            $item->(
                'What a licence covers', html =>
                  '<ul class="govuk-list govuk-list--bullet"><li>Rod and line fishing</li><li>Up to 2 rods where the licence allows it</li><li>The dates printed on your licence</li></ul>'
            ),
            $item->(
                'If you need help to apply', text =>
                  'You can ask someone to apply for you. This example service does not offer a phone application line.'
            ),
        ],
    );
}

sub guidance_tabs () {
    my $tab = sub ( $label, $id, $html ) {
        new_params( label => $label, id => $id, panel => new_params( html => $html ) );
    };
    return new_params(
        id    => 'guidance',
        items => [
            $tab->(
                'Before you apply', 'before-you-apply',
                '<h2 class="govuk-heading-l">Before you apply</h2><p class="govuk-body">You need how long you need the licence, your name, date of birth, the country where you will fish, and your email address.</p>'
            ),
            $tab->(
                'Fees', 'fees',
                '<h2 class="govuk-heading-l">Fees</h2><p class="govuk-body">Fees depend on the length of the licence. <a class="govuk-link" href="/fees">See licence fees</a>.</p>'
            ),
            $tab->(
                'After you apply', 'after-you-apply',
                '<h2 class="govuk-heading-l">After you apply</h2><p class="govuk-body">This example shows a confirmation page with a reference number. It does not send email and it does not take payment.</p>'
            ),
        ],
    );
}

# The panel that acts as the confirmation page h1. The reference is escaped because the panel
# takes HTML.
sub confirmation_panel ($reference) {
    return new_params(
        titleText => 'Application complete',
        html      => 'Your example reference number<br><strong>' . _escape($reference) . '</strong>',
    );
}

sub _escape ($text) {
    my %entity = ( '&' => '&amp;', '<' => '&lt;', '>' => '&gt;', '"' => '&quot;', "'" => '&#39;' );
    ( my $escaped = $text // '' ) =~ s/([&<>"'])/$entity{$1}/g;
    return $escaped;
}

1;
