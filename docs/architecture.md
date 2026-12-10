# Architecture

How this Perl line is put together: modules, request flow, and where GOV.UK Frontend fits. For “why Perl”, see [why-perl.md](why-perl.md). For pins and tooling, see [tech-stack.md](tech-stack.md).

## Big picture

```text
Browser
   │
   ▼
script/govuk-example          # process: Mojo::Server::Daemon, listen, signal
   │
   ▼
lib/GovukExample.pm           # Mojolicious app, routes, session cookie, CSRF, write path
   │
   ├─► GovukExample::Pages / Views   # page shell (landmarks, chrome slots)
   │         │
   │         └─► MustRender / Govuk::Render
   │               (native ports of Frontend macros / template.njk)
   │
   ├─► GovukExample::Service         # rod licence journey (answers, validate, save)
   ├─► GovukExample::Session         # in-memory store
   ├─► GovukExample::Assets          # fingerprinted CSS/JS/fonts
   ├─► GovukExample::Compress        # Brotli (optional) / Gzip
   ├─► GovukExample::Baseline        # policy.json → OWASP headers, cache kinds
   ├─► GovukExample::Catalogue       # Frontend package metadata + fixtures list
   ├─► GovukExample::Chrome          # skip link, header, footer, cookie banner
   └─► GovukExample::Config          # paths, PORT, demos flag, Frontend version
```

Node is **off** the request path. It installs `govuk-frontend`, compiles `styles/` → `dist/stylesheets/application.css`, and runs shared baseline/docs tests.

## Repository layout

```text
AGENTS.md                 # Slim agent entry
README.md                 # Human entry
script/govuk-example      # Process entry only
lib/
  GovukExample.pm         # Mojolicious HTTP application
  GovukExample/
    Baseline.pm           # Shared policy implementation (Perl)
    Catalogue.pm          # Catalogue + fixture loading from node_modules
    Config.pm             # Runtime configuration
    Assets.pm             # Asset map + fingerprints
    Compress.pm           # Transport compression
    Pages.pm / Views.pm   # Document / layout composition + view models
    Chrome.pm             # Layout chrome helpers
    Service.pm            # Example journey domain
    Session.pm            # Session types + memory store
  Govuk/
    Params.pm / Nunjucks.pm / Attributes.pm / Fixtures.pm / Render.pm
    Components/           # Component HTML ports
baseline/                 # Synced policy JSON + Node oracle tests
styles/                   # Sass entry + overrides
scripts/                  # Node helpers (Sass, sync, coverage check)
docs/                     # Dual-audience documentation
t/                        # Perl prove tests
tests/                    # Node tests for baseline + Sass
cpanfile                  # Perl dependencies
```

## Module responsibilities

| Module                     | Responsibility                                                                                                     |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `script/govuk-example`     | Process entry. Loads Mojolicious app, serves with `Mojo::Server::Daemon`.                                          |
| `GovukExample.pm`          | Routes, session open/save, CSRF, demos catalogue, writing responses through the baseline.                          |
| `GovukExample::Pages`      | GOV.UK page template structure in Perl (layout, before-content, component helper via `MustRender`).                |
| `GovukExample::Views`      | View models for journey and static pages.                                                                          |
| `Govuk::`                  | Ordered `Params`, Nunjucks-parity escaping, every shipped component renderer, fixture loading.                     |
| `Govuk::Render`            | `Render` / `MustRender` registry over component ports.                                                             |
| `GovukExample::Service`    | Rod fishing licence steps, validation, field builders that call the component API.                                 |
| `GovukExample::Session`    | Session values + in-memory store.                                                                                  |
| `GovukExample::Assets`     | Fingerprinted asset URLs and static file serving helpers.                                                          |
| `GovukExample::Compress`   | Brotli when available and advertised; else Gzip.                                                                   |
| `GovukExample::Baseline`   | Parse `baseline/policy.json`; apply headers, cache kinds, cookie serialisation rules.                              |
| `GovukExample::Catalogue`  | Discover component names and load official `fixtures.json` from the pinned package.                                |
| `GovukExample::Config`     | Find repo root, Frontend version, stylesheet path, port, demos flag.                                               |
| `GovukExample::Chrome`     | Skip link, header, service navigation, footer, cookie banner.                                                      |

## Request lifecycle

1. **Listen** — `script/govuk-example` binds `0.0.0.0` on IPv4 by default (so hosts such as Cloud Run detect the port). `HOST=127.0.0.1` limits that to loopback.
2. **Route** — Mojolicious matches method + path (service steps, assets, demos when enabled).
3. **Session** — open or create a session; set `rod_session` or `__Host-session` when HTTPS-shaped.
4. **Handler** — validate POST (CSRF via `Mojo::Util::secure_compare`, body limits), update answers, choose view model.
5. **Render** — page shell asks `MustRender` for each GOV.UK block; `Govuk::Render` emits fixture-faithful HTML.
6. **Write** — buffer body → strong ETag → conditional 304 → baseline headers + cache kind → Brotli if `Accept-Encoding` includes `br` and the codec is available, else Gzip → send.

Personal answers use a **sensitive document** cache kind so intermediaries do not store them. See [frontend-performance.md](frontend-performance.md) and [frontend-security.md](frontend-security.md).

## Two HTML layers

| Layer             | Tooling                                   | Contract                                   |
| ----------------- | ----------------------------------------- | ------------------------------------------ |
| Page shell        | `GovukExample::Pages` / `Views` strings   | Landmarks, title, before-content, slots    |
| GOV.UK components | `lib/Govuk/` string builders              | Byte-equality with official fixture `html` |

Do not use generic Perl HTML libraries to own component markup — they will lose Nunjucks whitespace and escape parity. Detail: [tech-stack.md](tech-stack.md), [page-shell.md](page-shell.md), [testing-components.md](testing-components.md).

## Configuration and assets

- **Config** resolves the repository root (from `lib/GovukExample/Config.pm`), reads the pinned `govuk-frontend` version, and points at `dist/stylesheets/application.css` and Frontend’s JS/assets under `node_modules`.
- **Styles** must be built before tests or start (`npm run build:styles`).
- **Demos** (catalogue, fixture previews) default on locally; `NODE_ENV=production` turns them off unless `DEMOS_ENABLED=true`.

## Testing architecture

| Suite                        | Command / location              | Proves                                         |
| ---------------------------- | ------------------------------- | ---------------------------------------------- |
| Perl fixture parity (primary)| `t/02-fixture-parity.t`         | Perl HTML ≡ every fixture `html`               |
| Perl helpers / journey       | `t/01-nunjucks.t`, `t/03-journey.t` | Escape helpers, routes, validation          |
| Full Perl suite              | `npm run test:perl`             | `prove -r t`                                   |
| Node baseline + Sass         | `npm run test:baseline`, `test:styles` | Shared policy oracle + Sass pipeline    |
| Docs hygiene                 | `npm run verify:docs`           | Prettier + markdownlint                        |

## Extension points for a real service

When forking this template into a live service:

1. Keep `lib/Govuk/` + fixture parity as the component boundary.
2. Replace `GovukExample::Session` with Redis/SQL if you need multi-instance durability (and do not use hypnotoad with the in-memory store — see [perl-conventions.md](perl-conventions.md)).
3. Keep implementing [`baseline/policy.json`](../baseline/policy.json) — do not invent a weaker header set.
4. Add domain packages beside `GovukExample::Service`; do not paste `govuk-*` HTML into pages.
5. Update dual-audience docs in the same change set ([documentation-structure.md](documentation-structure.md)).

Using this repository does **not** by itself make a service assessment-ready — see [service-assessment-readiness.md](service-assessment-readiness.md).
