package Govuk::Render;

# Renderer registry and Render entrypoint for all components.
#
# Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
# Port of govuk_components/rendering/render.py.

use v5.34;
use warnings;

use Exporter 'import';

use Govuk::Params ();
use Govuk::Nunjucks ();
use Govuk::Components::Button ();
use Govuk::Components::Chrome ();
use Govuk::Components::Forms ();
use Govuk::Components::Lists ();
use Govuk::Components::Text ();

our @EXPORT_OK = qw(
  Render MustRender Components
  render must_render components
  heading concat_if
);

# Re-export for callers (mirrors ``from .nunjucks import concat_if, heading``).
sub heading   { return Govuk::Nunjucks::heading(@_) }
sub concat_if { return Govuk::Nunjucks::concat_if(@_) }

# Component name => renderer code ref taking a Params and returning HTML.
my %RENDERERS = (
    'accordion'           => \&Govuk::Components::Lists::render_accordion,
    'back-link'           => \&Govuk::Components::Text::render_back_link,
    'breadcrumbs'         => \&Govuk::Components::Chrome::render_breadcrumbs,
    'button'              => \&Govuk::Components::Button::render_button,
    'character-count'     => \&Govuk::Components::Forms::render_character_count,
    'checkboxes'          => \&Govuk::Components::Forms::render_checkboxes,
    'cookie-banner'       => \&Govuk::Components::Chrome::render_cookie_banner,
    'date-input'          => \&Govuk::Components::Forms::render_date_input,
    'details'             => \&Govuk::Components::Text::render_details,
    'error-message'       => \&Govuk::Components::Text::render_error_message,
    'error-summary'       => \&Govuk::Components::Lists::render_error_summary,
    'exit-this-page'      => \&Govuk::Components::Button::render_exit_this_page,
    'feedback'            => \&Govuk::Components::Text::render_feedback,
    'fieldset'            => \&Govuk::Components::Text::render_fieldset,
    'file-upload'         => \&Govuk::Components::Forms::render_file_upload,
    'footer'              => \&Govuk::Components::Chrome::render_footer,
    'generic-header'      => \&Govuk::Components::Chrome::render_generic_header,
    'header'              => \&Govuk::Components::Chrome::render_header,
    'hint'                => \&Govuk::Components::Text::render_hint,
    'input'               => \&Govuk::Components::Forms::render_input,
    'inset-text'          => \&Govuk::Components::Text::render_inset_text,
    'label'               => \&Govuk::Components::Text::render_label,
    'language-navigation' => \&Govuk::Components::Chrome::render_language_navigation,
    'notification-banner' => \&Govuk::Components::Lists::render_notification_banner,
    'pagination'          => \&Govuk::Components::Chrome::render_pagination,
    'panel'               => \&Govuk::Components::Text::render_panel,
    'password-input'      => \&Govuk::Components::Forms::render_password_input,
    'phase-banner'        => \&Govuk::Components::Text::render_phase_banner,
    'radios'              => \&Govuk::Components::Forms::render_radios,
    'select'              => \&Govuk::Components::Forms::render_select,
    'service-navigation'  => \&Govuk::Components::Chrome::render_service_navigation,
    'skip-link'           => \&Govuk::Components::Text::render_skip_link,
    'summary-list'        => \&Govuk::Components::Lists::render_summary_list,
    'table'               => \&Govuk::Components::Lists::render_table,
    'tabs'                => \&Govuk::Components::Lists::render_tabs,
    'tag'                 => \&Govuk::Components::Text::render_tag,
    'task-list'           => \&Govuk::Components::Lists::render_task_list,
    'textarea'            => \&Govuk::Components::Forms::render_textarea,
    'warning-text'        => \&Govuk::Components::Text::render_warning_text,
);

# Return trimmed HTML for one GOV.UK Frontend component.
sub Render {
    my ( $component, $params ) = @_;
    my $render = $RENDERERS{$component};
    if ( !defined $render ) {
        die sprintf( "govuk: '%s' is not a GOV.UK Frontend component\n", $component // '' );
    }
    if ( !defined $params ) {
        $params = Govuk::Params::new_params();
    }
    return Govuk::Nunjucks::trim( $render->($params) );
}

# Render for call sites where the component name is a constant; dies on unknown.
sub MustRender {
    my ( $component, $params ) = @_;
    return Render( $component, $params );
}

# Return the names this package can render, sorted.
sub Components {
    return sort keys %RENDERERS;
}

# Snake_case aliases matching Python style.
sub render      { return Render(@_) }
sub must_render { return MustRender(@_) }
sub components  { return Components(@_) }

1;
