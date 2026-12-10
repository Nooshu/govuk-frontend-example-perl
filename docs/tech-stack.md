# Tech stack

**Status: Perl** — this is the Perl specialised line of [govuk-frontend-example](https://github.com/Nooshu/govuk-frontend-example).

Why this language: [why-perl.md](why-perl.md). Package map: [architecture.md](architecture.md). Comment and lint norms: [perl-conventions.md](perl-conventions.md).

Sync shared docs/dotfiles from the language-agnostic template: [syncing-from-template.md](syncing-from-template.md).

## Two layers

| Layer                          | Stack                                                                                               | Notes                                                                                                                                    |
| ------------------------------ | --------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| **GOV.UK Frontend (upstream)** | **Node** package (`govuk-frontend`), **Nunjucks** macros (`template.njk`), official `fixtures.json` | Fixed by GDS. Node is for install, fixtures, Sass, and optional freshness checks — **not** for request-time HTML in this line.           |
| **This line (wrapper)**        | **Perl** (≥5.34), **Mojolicious**                                                                   | Server-side HTML generated **natively in Perl**. Tracks Frontend macros/`template.njk` and proves **backend ≡ every fixture**. No SPA UIs. |

## Prefer Mojolicious and core Perl

| Concern                         | Prefer                                                                 | Avoid / notes                                                                                   |
| ------------------------------- | ---------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| HTTP server and routing         | Mojolicious                                                            | Dancer2 / Plack-only stacks unless you keep the same routes and baseline                        |
| Sessions / CSRF                 | In-memory `GovukExample::Session` + form field `csrf`                  | Preforking hypnotoad with in-memory sessions (each worker has its own store)                    |
| Component HTML                  | `Govuk::Render` string builders matching fixtures                      | Shelling out to Node/Nunjucks; incomplete third-party wrappers that skip fixture parity         |
| Text escaping (Nunjucks parity) | `Govuk::Nunjucks` (`&#39;`, `\` → `&#92;`)                             | Relying only on HTML::Entities — it does not match Nunjucks                                     |
| JSON (fixtures, policy)         | Ordered `Govuk::Params` + custom scanner                               | Unordered plain hashes into attribute HTML                                                      |
| Gzip                            | `IO::Compress::Gzip`                                                   |                                                                                                 |
| Brotli                          | Optional `IO::Compress::Brotli` when available; else gzip              | Reimplementing Brotli                                                                           |
| Tokens / fingerprints           | `Crypt::URandom`, `Digest::SHA`                                        | Weak PRNGs for session/CSRF                                                                     |
| Tests                           | `prove`, `Test::More`                                                  |                                                                                                 |

### HTML rendering (two layers)

| Layer                          | What it is                                                        | Choice here                                      | Notes                                                                                                    |
| ------------------------------ | ----------------------------------------------------------------- | ------------------------------------------------ | -------------------------------------------------------------------------------------------------------- |
| **Page shell / service pages** | Layout, forms journey, catalogue chrome around components         | `GovukExample::Pages` / `Views` string builders  | Calls `MustRender` for GOV.UK blocks                                                                     |
| **GOV.UK components**          | Every `govuk-*` block; must match official `fixtures.json` `html` | `lib/Govuk/` ports                               | Source of truth is Frontend `template.njk` + fixtures                                                    |

## Pins

| Package         | Version |
| --------------- | ------- |
| govuk-frontend  | 6.5.1   |
| Mojolicious     | ≥9.0    |
| Perl            | ≥5.34   |
| Node            | ≥22     |
| Sass            | 1.105.1 |

## Layout

| Path                   | Role                                              |
| ---------------------- | ------------------------------------------------- |
| `script/govuk-example` | Process entry                                     |
| `lib/GovukExample.pm`  | Mojolicious app, routes, CSRF, response writing   |
| `lib/GovukExample/*`   | Config, session, baseline, assets, service, pages |
| `lib/Govuk/`           | Native component renderers + fixture loader       |
| `baseline/`            | Shared OWASP / cache / CSP policy                 |
| `styles/`              | Sass entry + overrides                            |
| `t/`                   | Perl tests (fixtures, journey, helpers)           |
| `tests/`               | Node baseline + Sass tests                        |

## Deploy

Docker multi-stage image → Google Cloud Run. See [deploying-on-cloud-run.md](deploying-on-cloud-run.md).
