# Why Perl

This line shows that a **GDS-compliant** GOV.UK Frontend service can be built with **Perl** and **Mojolicious**, without a JavaScript UI framework, while matching official Frontend HTML fixtures byte-for-byte.

## Fit for this example

| Strength                         | How it shows up here                                                              |
| -------------------------------- | --------------------------------------------------------------------------------- |
| String-oriented HTML generation  | `Govuk::Render` ports Nunjucks macros with explicit escaping and whitespace       |
| Mature HTTP toolkit              | Mojolicious routes, daemon, and helpers without a heavyweight CMS                 |
| CPAN for focused deps            | Mojolicious + `Crypt::URandom`; gzip via core; optional Brotli                    |
| Fair comparison                  | Same journey, catalogue, baseline headers, and Frontend **6.5.1** as sibling lines |

## What this is not

- Not an official GDS or departmental product
- Not a recommendation that Perl is required for government services
- Not assessment-ready by itself — see [service-assessment-readiness.md](service-assessment-readiness.md)

## Alternatives considered

| Approach                         | Why not for this line                                                              |
| -------------------------------- | ---------------------------------------------------------------------------------- |
| Rendering Nunjucks from Perl     | Violates the native-HTML contract; Node would own request-time markup              |
| Template Toolkit for components  | Hard to match Nunjucks whitespace, attribute order, and escape rules for fixtures  |
| Catalyst                         | Heavier than needed for a single-process example daemon                            |

Use Perl when your team already knows it, or when you need to prove Frontend parity from a classic backend language. Prefer the Design System and Frontend release notes over inventing UI.
