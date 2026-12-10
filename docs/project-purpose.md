# Project purpose

This repository is the **Perl** specialised line of the **GDS-compliant** government frontend template.

Language-agnostic sibling: [Nooshu/govuk-frontend-example](https://github.com/Nooshu/govuk-frontend-example). Keep shared playbooks in sync via [syncing-from-template.md](syncing-from-template.md).

## Intent

1. Meet [Service Standard](https://www.gov.uk/service-manual/service-standard) and [Technology Code of Practice](https://www.gov.uk/guidance/the-technology-code-of-practice) expectations for common components and accessibility — as far as the UI layer can.
2. Use **Perl** for application logic and HTML generation (Mojolicious, native component ports under `lib/Govuk/`).
3. Use **[GOV.UK Frontend](https://frontend.design-system.service.gov.uk/)** (latest pinned release) as the **only** frontend component library.
4. Do **not** introduce SPA **frontend frameworks** for GOV.UK UI.
5. Track Frontend macros / `template.njk` in Perl and prove **100% HTML parity** against official fixtures for every fixture `html`.
6. Keep **Node** as tooling only: pin `govuk-frontend`, compile Sass, run shared baseline/docs tests — never render HTML at request time.

## Why Perl

See [why-perl.md](why-perl.md) for the advantages and trade-offs of this specialised line. Module layout: [architecture.md](architecture.md). Conventions: [perl-conventions.md](perl-conventions.md).

## Priorities

1. Frontend web performance
2. Frontend security
3. Reduced maintenance
4. Accessibility
5. Inclusive design

See [priorities.md](priorities.md) and [tech-stack.md](tech-stack.md).

## Agent skill

[`.cursor/skills/gds-compliant-frontend/SKILL.md`](../.cursor/skills/gds-compliant-frontend/SKILL.md)
