# Onboarding

Human-oriented map of this repository. Coding agents should treat [`AGENTS.md`](../AGENTS.md) as the dense entry point; humans should also read [`CONTRIBUTING.md`](../CONTRIBUTING.md). How docs are split for both audiences: [documentation-structure.md](documentation-structure.md).

## What this repo is

A **base template** for **GDS-compliant** frontends on **Perl / Mojolicious**: **GOV.UK Frontend** is the only UI library; **no frontend frameworks** for UI. Exact **HTML parity** of Perl-rendered output against official Frontend fixtures. See [project-purpose.md](project-purpose.md). Sync shared docs from the agnostic template: [syncing-from-template.md](syncing-from-template.md).

**Stack:** Perl — [tech-stack.md](tech-stack.md). Why this language: [why-perl.md](why-perl.md). How modules fit: [architecture.md](architecture.md). Node pins `govuk-frontend`, compiles Sass, and runs shared baseline/docs tests.

**Official guidance:** search the URLs in [guidance-sources.md](guidance-sources.md).

**Priorities:** frontend web performance → frontend security → reduced maintenance → accessibility → inclusive design ([priorities.md](priorities.md)).

**Documentation:** every lasting change is documented for **humans and agents** ([documentation-structure.md](documentation-structure.md)).

**HTML:** native Perl ports in `lib/Govuk/` track Frontend macros; **Perl vs fixture** parity for every fixture (`npm run test:perl` / `npm test`). Before Frontend upgrades, always read https://github.com/alphagov/govuk-frontend/releases/latest.

## Priorities

See [priorities.md](priorities.md). Short version: frontend web performance → frontend security → reduced maintenance → accessibility → inclusive design.

## Components vs patterns

| Kind          | What it is                                                               | How we build it                                           | Fixture parity?                                                         |
| ------------- | ------------------------------------------------------------------------ | --------------------------------------------------------- | ----------------------------------------------------------------------- |
| **Component** | Design System building block (button, text input, …)                     | Perl renderer in `lib/Govuk/` matching Frontend HTML      | **Yes** — official `fixtures.json`                                      |
| **Pattern**   | Guidance for a journey or page composition (addresses, check answers, …) | Compose shipped components into pages                     | **No** — follow Design System guidance; no invented pattern HTML suites |

## Repo map

```text
AGENTS.md                 # Slim agent playbook
docs/                     # All documentation (this folder)
baseline/                 # Shared performance and OWASP header contract, synced from the template
styles/                   # Sass entry + govuk-overrides (compiles to dist/stylesheets/)
scripts/                  # Node build helpers (styles, template sync, coverage check)
script/govuk-example      # perl entry — Mojolicious example HTTP server
lib/
  GovukExample.pm         # Mojolicious app, routes, CSRF, response writing
  GovukExample/           # Config, session, baseline, assets, service, pages, views
  Govuk/                  # Native component HTML + Params + Nunjucks escape + fixtures
t/                        # prove tests (Nunjucks helpers, fixture parity, journey)
tests/                    # Node baseline + Sass tests
cpanfile                  # Perl runtime dependencies
```

Detail: [architecture.md](architecture.md), [example-service.md](example-service.md), and [tech-stack.md](tech-stack.md).

## Run modes

| Mode     | Command                | Purpose                                                                               |
| -------- | ---------------------- | ------------------------------------------------------------------------------------- |
| Styles   | `npm run build:styles` | Compile `styles/` → `dist/stylesheets/application.css` ([styles.md](styles.md))       |
| Preview  | `npm start`            | build:styles, then example service, component catalogue, and fixture previews         |
| Deploy   | see playbook           | Public demo on Cloud Run — [deploying-on-cloud-run.md](deploying-on-cloud-run.md)     |
| Test     | `npm test`             | Baseline, Sass pipeline, then `test:perl` (fixture parity + journey)                  |
| Test Perl| `npm run test:perl`    | `PERL5LIB=lib:local/lib/perl5 prove -r t`                                             |
| Verify   | `npm run verify`       | Docs, audit:npm, build:styles, and the full test suite                                |
| Upgrade  | see the playbook       | Frontend bump — [upgrading-govuk-frontend.md](upgrading-govuk-frontend.md)            |

## Testing mindset

1. **Parity checks (primary)** compare **`Govuk::Render`** output to fixture `html` with ordinal string equality — every fixture from the pinned Frontend release (`lib/Govuk/`, `t/02-fixture-parity.t`).
2. **Nunjucks freshness (secondary)** — fixtures are loaded from the same pinned `govuk-frontend` package the macros come from; a separate Nunjucks-only suite is optional. Never treat “macros still match fixtures” as a substitute for the Perl parity suite.
3. **Never** edit fixture `html` to make tests pass — fix the Perl renderer.
4. **Never** normalise HTML in tests.
5. A green Nunjucks-only check alone does **not** prove this line’s API is correct.

Details: [testing-components.md](testing-components.md).

## Troubleshooting

| Symptom                        | Likely cause                                                                            |
| ------------------------------ | --------------------------------------------------------------------------------------- |
| Parity fails on whitespace     | Renderer ≠ Nunjucks `template.njk` / `{%-` stripping                                    |
| Encoding differs (`'` vs `'`)  | Used framework HTML encoder instead of Nunjucks `escape` (`Govuk::Nunjucks`)            |
| Attribute order differs        | Built attributes in hash order, not template / `Govuk::Params` order                    |
| Preview/fixture 404 in tests   | Demos disabled (`NODE_ENV=production` without `DEMOS_ENABLED=true`) or styles not built |
| Logo unreadable / wrong header | Frontend 5 header classes with Frontend 6+ CSS                                          |
| Editing fixtures “fixes” tests | Wrong fix — update renderer                                                             |
| `test:perl` skips on Frontend  | Run `npm ci` so `node_modules/govuk-frontend` is present; run `npm run build:styles`    |

More pitfalls: [creating-components.md](creating-components.md).

## Consistency tooling

```sh
npm ci                # preferred; respects .npmrc ignore-scripts
npm run audit:npm     # high+ audit, signatures, lockfile lint
npm run build:styles  # Sass → dist/stylesheets/application.css
npm start
npm test              # baseline, Sass pipeline, then the Perl suite
npm run test:perl     # prove -r t
npm run verify:docs   # Prettier + markdownlint
npm run verify
```

See [CONTRIBUTING.md](../CONTRIBUTING.md) and [npm-security.md](npm-security.md). Dotfiles: `.editorconfig`, `.prettierrc.json`, `.markdownlint-cli2.jsonc`, `.nvmrc`, `.npmrc`, `.vscode/`, `.cursor/rules/`, `.github/`. Conventions: [perl-conventions.md](perl-conventions.md).

## Next reads

1. [why-perl.md](why-perl.md)
2. [architecture.md](architecture.md)
3. [documentation-structure.md](documentation-structure.md)
4. [tech-stack.md](tech-stack.md)
5. [example-service.md](example-service.md)
6. [testing-components.md](testing-components.md)
7. [upgrading-govuk-frontend.md](upgrading-govuk-frontend.md) before any Frontend bump
