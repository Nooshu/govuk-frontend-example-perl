# Perl conventions

Conventions for this Mojolicious + `Govuk::` line. Follow current Perl best practices for the pinned major version (≥5.34).

## Modules

- Application code under `lib/GovukExample/`
- Component ports under `lib/Govuk/`
- `use v5.34; use warnings;` (and `experimental 'signatures'` where used)
- Prefer small modules over large “god” packages
- Export only what callers need (`Exporter` + `@EXPORT_OK`)

## Value model for components

- Missing options: `Undefined()` (`Govuk::Undefined`)
- JSON `null`: Perl `undef`
- Trusted HTML: `safe($html)` (`Govuk::Safe`)
- Numbers: `number('1.50')` preserving spelling
- Booleans: `true()` / `false()` (`Govuk::Bool`)
- Objects: ordered `Govuk::Params` (never plain hashes for `attributes` when order matters)

## Testing

```sh
PERL5LIB=lib:local/lib/perl5 prove -r t
```

- `t/02-fixture-parity.t` must stay green for **every** fixture
- Do not normalise HTML to make tests pass
- Journey tests cover validation messages and PRG redirects

## Dependencies

- Declare runtime deps in `cpanfile`
- Install with `cpanm --notest -L local --installdeps .`
- Keep `local/` out of Docker build context; install inside the image

## Process model

- Run a **single** `Mojo::Server::Daemon` process (`script/govuk-example`)
- Do not use hypnotoad with the in-memory session store
- Listen on `0.0.0.0:$PORT` (IPv4) for Cloud Run
