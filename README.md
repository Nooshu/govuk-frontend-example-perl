# GOV.UK Frontend example (Perl / Mojolicious)

> [!NOTE]
>
> This repository was written for **[Building Services to GDS Standards Without a Frontend Framework](https://nooshu.com/blog/2026/10/15/building-services-to-gds-standards-without-a-frontend-framework/)**.

<!-- Separate GitHub alerts for markdownlint MD028 -->

> [!IMPORTANT]
> You are free to fork, modify, and maintain this repository for your own use.
>
> This includes using and adapting it within your department, organisation, or project.

<!-- Separate GitHub alerts for markdownlint MD028 -->

> [!WARNING]
>
> **🚨 Example repository only**
>
> This repository is a **demonstration only**. It will not be actively maintained or supported.
>
> **It is not an official UK government project.** It is not endorsed, maintained, or supported by any UK government department, the Government Digital Service (GDS), or the GOV.UK Design System team.
>
> **No ongoing support or updates will be provided.** This includes maintenance, dependency updates, security fixes, or technical support.
>
> **Use this code at your own risk.** You are responsible for reviewing, testing, securing, and maintaining the code, and for determining whether it is suitable for use in a service or production environment.
>
> **You are free to fork, modify, and maintain this repository for your own use.**
>
> This repository is released under the [MIT Licence](LICENSE). See the licence for the full terms.

**Live demo:** <https://govuk-frontend-example-perl-wktjy6gueq-nw.a.run.app/>

**GDS-compliant** government frontend example: **Perl 5.34+ + Mojolicious** generates HTML; **[GOV.UK Frontend](https://frontend.design-system.service.gov.uk/)** **6.5.1** is the only UI library. Native Perl renderers track Frontend macros and match every official fixture. **No** React/Vue/Angular/Svelte for UI.

## Quick start

1. Install Perl dependencies into `./local` (once):

   ```sh
   curl -L https://cpanmin.us | perl - App::cpanminus
   cpanm --notest -L local --installdeps .
   ```

2. Install Node packages and start the service:

   ```sh
   npm ci
   npm start
   ```

`npm start` builds the Sass stylesheet and runs Mojolicious. Then open <http://127.0.0.1:3000>.

Journey and docs: [`docs/example-service.md`](docs/example-service.md). Deploy: [`docs/deploying-on-cloud-run.md`](docs/deploying-on-cloud-run.md).

## Checks

```sh
npm run test:perl          # fixture parity, journey, Nunjucks helpers
npm test                   # baseline + Sass (Node) + Perl
npm run verify:docs
```

## Stack

This repository is the **Perl / Mojolicious** example. Component HTML is generated natively in Perl (`lib/Govuk/`); pages and forms use Mojolicious.

## Priorities

Frontend web performance → frontend security → reduced maintenance → accessibility → inclusive design.

## Who should read what

| You are…            | Start here                                                                                                                                                     |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Human developer** | [`docs/onboarding.md`](docs/onboarding.md) → [`CONTRIBUTING.md`](CONTRIBUTING.md) → [`docs/`](docs/README.md)                                                  |
| **AI coding agent** | [`AGENTS.md`](AGENTS.md) → [`.cursor/skills/gds-compliant-frontend/`](.cursor/skills/gds-compliant-frontend/SKILL.md) → playbooks in [`docs/`](docs/README.md) |

Stack detail: [`docs/tech-stack.md`](docs/tech-stack.md).

## Licence and security

- Code in this repository: [MIT License](LICENSE)
- How to report vulnerabilities: [SECURITY.md](SECURITY.md)
- GOV.UK Design System and Frontend are maintained by GDS; Crown copyright / OGL apply to GOV.UK content patterns as documented on GOV.UK.
