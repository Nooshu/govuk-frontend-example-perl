<!-- ============================================================
  GOV.UK Design System — Agent instructions
  ============================================================
  Base: Perl line of GDS-compliant frontends (Perl + GOV.UK Frontend)
  Sync shared docs from Nooshu/govuk-frontend-example (see docs/syncing-from-template.md)
  Detail lives in /docs and .cursor/skills/ (gds-compliant-frontend, safe-dependency-updates)
  ============================================================ -->

♛ GOV.UK

# GOV.UK Frontend example (Perl)

**Perl** specialised line: **Perl** generates HTML natively; **[GOV.UK Frontend](https://frontend.design-system.service.gov.uk/)** (latest pinned version) is the **only** UI component library. **No frontend frameworks** (React, Vue, Angular, Svelte, etc.) for UI.

Component HTML is produced by **native Perl renderers** in `lib/Govuk/` that track Frontend macros / `template.njk`. Do **not** shell out to Node/Nunjucks for request-time HTML. Official **test fixtures** from each Frontend release are the contract: this line’s **Perl-rendered HTML** must match every fixture `html` byte-for-byte. A Nunjucks-only check is not enough.

Node is used only to pin `govuk-frontend`, compile Sass, and run shared baseline/docs tests.

Language-agnostic template (shared playbooks): https://github.com/Nooshu/govuk-frontend-example — sync with `npm run sync:template` ([docs/syncing-from-template.md](docs/syncing-from-template.md)).

**LIVE guidance** — [Design System feedback](https://design-system.service.gov.uk/community/feedback/).

Skills: [`.cursor/skills/gds-compliant-frontend/SKILL.md`](.cursor/skills/gds-compliant-frontend/SKILL.md), [`.cursor/skills/safe-dependency-updates/SKILL.md`](.cursor/skills/safe-dependency-updates/SKILL.md). Purpose: [`docs/project-purpose.md`](docs/project-purpose.md). Stack: [`docs/tech-stack.md`](docs/tech-stack.md).

## Priorities (in order)

1. Frontend web performance
2. Frontend security
3. Reduced maintenance
4. Accessibility
5. Inclusive design

Details: [`docs/priorities.md`](docs/priorities.md).

## Start here

| Audience                    | Doc                                                                                                                                                                        |
| --------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Human developers**        | [`docs/onboarding.md`](docs/onboarding.md), [`CONTRIBUTING.md`](CONTRIBUTING.md)                                                                                           |
| **AI agents (this file)**   | Keep reading; skills: [gds-compliant-frontend](.cursor/skills/gds-compliant-frontend/SKILL.md), [safe-dependency-updates](.cursor/skills/safe-dependency-updates/SKILL.md) |
| Dual-audience docs map      | [`docs/documentation-structure.md`](docs/documentation-structure.md), [`docs/README.md`](docs/README.md)                                                                   |
| Project purpose             | [`docs/project-purpose.md`](docs/project-purpose.md)                                                                                                                       |
| Why Perl / architecture     | [`docs/why-perl.md`](docs/why-perl.md), [`docs/architecture.md`](docs/architecture.md)                                                                                     |
| Official guidance URLs      | [`docs/guidance-sources.md`](docs/guidance-sources.md)                                                                                                                     |
| Stack / language (Perl)     | [`docs/tech-stack.md`](docs/tech-stack.md), [`docs/perl-conventions.md`](docs/perl-conventions.md)                                                                         |
| Sync from agnostic template | [`docs/syncing-from-template.md`](docs/syncing-from-template.md)                                                                                                           |

**Language rule:** This line is **Perl**. **Every** feature and code change must follow Perl’s **latest** best practices (modules under `lib/`, `prove` tests, `cpanfile`, Mojolicious idioms) as recorded in [`docs/tech-stack.md`](docs/tech-stack.md) — without weakening the non-negotiables below. Prefer Mojolicious + core modules; only well-known CPAN deps where needed (`Crypt::URandom`, optional Brotli). Generate HTML **natively in Perl**; do not call Node to render.

**GOV.UK Frontend’s own stack:** Frontend ships as a **Node** package with **Nunjucks** macros, official `fixtures.json`, and `template.njk` sources. Use Node for install, fixtures, Sass, and optional freshness checks. Refer to Nunjucks for macro options and escape behaviour when porting.

**HTML generation:** Component HTML comes from `Govuk::Render` (`lib/Govuk/`). Page shells are built in `GovukExample::Pages` / `Views` and call `MustRender` for GOV.UK blocks. Do not paste component markup by hand.

## Non-negotiables

1. **GOV.UK Frontend macros are the HTML source of truth** — native Perl ports track those macros. Do **not** copy-paste component HTML as the long-term approach, and do **not** shell out to Node just to render HTML.
2. **Perl HTML must match every official fixture** — for each shipped component, `Govuk::Render` output is compared byte-for-byte to the `html` in that release’s `fixtures.json`, for **every** fixture (`t/02-fixture-parity.t`). No normalisation; never edit fixture `html` to pass tests. See [`docs/testing-components.md`](docs/testing-components.md).
3. **No frontend UI frameworks** — no React/Vue/Angular/Svelte for GOV.UK UI; backend + GOV.UK Frontend only.
4. **No ad-hoc custom CSS** — ship styles through the Sass pipeline in [`styles/`](styles/). Do not paste or serve Frontend’s prebuilt `govuk-frontend.min.css` as the long-term source. See [`docs/styles.md`](docs/styles.md).
5. **No `!important` in service CSS** — overrides must win with cascade order and specificity only.
6. **Components via library API** — never hand-paste component `govuk-*` markup into pages.
7. **Patterns compose components** — Design System patterns are pages/journeys, not new low-level components.
8. **WCAG 2.2 AA baseline** — skip link, one `h1`, visible focus, keyboard paths, Error summary + field errors, `novalidate`.
9. **Progressive enhancement** — core tasks work without Frontend JS; keep `js-enabled` / `govuk-frontend-supported` and `initAll()`.
10. **Do not ship unreleased GOV.UK chrome** — wait for Frontend release + fixtures.
11. **Fixture parity and journey tests must stay green** — CI runs `npm test` including Perl `prove`.
12. **Dependency and Frontend upgrades need a green pipeline** — follow [`.cursor/skills/safe-dependency-updates/SKILL.md`](.cursor/skills/safe-dependency-updates/SKILL.md) and [`docs/upgrading-govuk-frontend.md`](docs/upgrading-govuk-frontend.md). Pin stays **6.5.1** until upgraded deliberately.
13. **Performance and security baseline** — every response uses [`baseline/`](baseline/) (cache kind, OWASP headers, CSP hash for the `js-enabled` snippet).
14. **Split finished work into focused commits** with comprehensive messages.
15. **Document every change for humans and agents**.
16. **Follow current Perl / Mojolicious best practices** without weakening Frontend, parity, security, or performance rules.

Using this repo does **not** make a service assessment-ready. See [`docs/service-assessment-readiness.md`](docs/service-assessment-readiness.md).

## Agent playbooks

| Task                    | Doc                                                                                                                          |
| ----------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| Upgrade GOV.UK Frontend | [`docs/upgrading-govuk-frontend.md`](docs/upgrading-govuk-frontend.md)                                                       |
| Safe dependency updates | [`.cursor/skills/safe-dependency-updates/SKILL.md`](.cursor/skills/safe-dependency-updates/SKILL.md) — **green CI required** |
| Add a component         | [`docs/creating-components.md`](docs/creating-components.md)                                                                 |
| Add a pattern           | [`docs/creating-patterns.md`](docs/creating-patterns.md)                                                                     |
| Layout / chrome         | [`docs/layout-chrome.md`](docs/layout-chrome.md)                                                                             |
| Deploy Cloud Run        | [`docs/deploying-on-cloud-run.md`](docs/deploying-on-cloud-run.md)                                                           |

## Quick commands

```sh
cpanm --notest -L local --installdeps .
npm ci && npm start
npm test
```
