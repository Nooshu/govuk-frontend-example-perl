# Contributing

Thanks for helping maintain this **GDS-compliant frontend** template. This guide is for **human developers**. Coding agents should follow [`AGENTS.md`](AGENTS.md) and the playbooks under [`docs/`](docs/README.md).

## Before you start

1. Read [`docs/project-purpose.md`](docs/project-purpose.md) and [`docs/onboarding.md`](docs/onboarding.md).
2. Confirm the stack in [`docs/tech-stack.md`](docs/tech-stack.md) (Perl; Node only pins Frontend, compiles Sass, and runs shared baseline tests).
3. Prefer official guidance listed in [`docs/guidance-sources.md`](docs/guidance-sources.md).
4. Sync shared playbooks from the agnostic template when needed: [`docs/syncing-from-template.md`](docs/syncing-from-template.md).
5. Priorities: frontend web performance → frontend security → reduced maintenance → accessibility → inclusive design.

## Non-negotiables (short)

- GOV.UK Frontend only for UI — **no** React/Vue/Angular/Svelte (etc.).
- Generate component HTML with the **native Perl renderers** in `lib/Govuk/`, which track Frontend macros. Do not shell out to Node to render, and do not copy-paste HTML from releases.
- Official fixtures for **100% HTML parity** of **Perl** output vs every fixture `html`; never edit fixture `html` to pass tests. A Nunjucks-only check is not enough.
- Thorough application tests (`npm run test:perl`); shared Node baseline/Sass gates stay at **100%** coverage.
- Before upgrading Frontend, read https://github.com/alphagov/govuk-frontend/releases/latest.
- HTTP responses use the shared [`baseline/`](baseline/). Compress with Brotli when available; Gzip is the fallback when the client does not advertise `br` (or Brotli is not installed).
- Compile CSS via Sass (`styles/` → Frontend `@use` → `govuk-overrides.scss` last). Never use `!important` in service CSS. See [`docs/styles.md`](docs/styles.md).
- Document every change for **humans and agents** ([docs/documentation-structure.md](docs/documentation-structure.md)).
- Follow the **latest** Perl best practices in [docs/tech-stack.md](docs/tech-stack.md) and [docs/perl-conventions.md](docs/perl-conventions.md). Shared Node tooling stays ESM.

Full list: [`AGENTS.md`](AGENTS.md).

## Consistency tooling

```sh
npm ci                  # lockfile install; lifecycle scripts disabled via .npmrc
npm run audit:npm       # high+ audit, registry signatures, lockfile lint
npm run build:styles    # Sass → dist/stylesheets/application.css
npm start               # example service at http://127.0.0.1:3000
npm test                # baseline, Sass pipeline, fixtures, and the example service
npm run test:perl       # PERL5LIB=lib:local/lib/perl5 prove -r t
npm run verify          # docs + audit:npm + build:styles + tests
npm run sync:template   # shared paths from Nooshu/govuk-frontend-example
```

See [`docs/syncing-from-template.md`](docs/syncing-from-template.md) and [`docs/npm-security.md`](docs/npm-security.md). Perl adds `prove` via `npm run test:perl`. Node remains for the Frontend pin, Sass, and the shared baseline tests — keep that tree minimal and lockfile-strict. Install Perl deps with `cpanm --notest -L local --installdeps .` ([perl-conventions.md](docs/perl-conventions.md)).

### Dotfiles (do not bypass)

| File                              | Role                                                           |
| --------------------------------- | -------------------------------------------------------------- |
| `.editorconfig`                   | Indentation, charset, newlines across editors                  |
| `.gitignore` / `.gitattributes`   | Ignore hygiene + line endings                                  |
| `.nvmrc` / `.npmrc`               | Node version + npm supply-chain policy (ignore-scripts, audit) |
| `.prettierrc` / `.prettierignore` | Shared formatting                                              |
| `.markdownlint-cli2.jsonc`        | Markdown consistency                                           |
| `.vscode/`                        | Shared editor defaults, tasks, launch config                   |
| `.cursor/rules/`                  | Agent consistency rules                                        |
| `.github/`                        | PR template, Dependabot, CI                                    |

## Pull requests

- Keep changes focused; update `/docs` (and `AGENTS.md` links) when behaviour or process changes — dual audience, same PR.
- Follow Perl’s latest best practices; do not introduce outdated stack idioms. Prefer Mojolicious and core modules where they fit.
- Split finished work into focused commits with comprehensive messages (see [`AGENTS.md`](AGENTS.md)).
- Use the PR template checklist.
- For Frontend bumps: follow [`docs/upgrading-govuk-frontend.md`](docs/upgrading-govuk-frontend.md).

## Licence and security

- [MIT License](LICENSE)
- [SECURITY.md](SECURITY.md) — private vulnerability reporting; Frontend upgrade and encoding expectations

## Documentation for both audiences

See [`docs/documentation-structure.md`](docs/documentation-structure.md). Put detail in `/docs`; keep `AGENTS.md` as the agent index.
