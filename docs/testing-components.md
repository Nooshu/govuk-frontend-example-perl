# Testing components

How we keep **100% HTML parity** with GOV.UK Frontend — now and after upgrades.

Authoritative upstream: https://frontend.design-system.service.gov.uk/testing-your-html/

## What must be compared

| Compare                                                    | Required?              | Purpose                                                                                |
| ---------------------------------------------------------- | ---------------------- | -------------------------------------------------------------------------------------- |
| **Perl `Govuk::Render` HTML → official fixture `html`**    | **Yes — primary gate** | Proves this line’s native Perl ports match the pinned Frontend release                 |
| **Nunjucks macro HTML → stored fixture `html`**            | Optional — secondary   | Proves fixtures are not stale relative to the pinned Frontend macros (freshness only)  |

**Do not** ship a setup that only compares Nunjucks macros to fixture HTML. That never exercises the Perl renderer. This line must run the **parity suite** against **Perl** output for **every** fixture in every shipped component’s `fixtures.json` from the pinned GOV.UK Frontend release.

**This line (Perl):** generate component HTML with native ports in `lib/Govuk/` that track Frontend macros / `template.njk`. Do **not** shell out to Node/Nunjucks at request time. Parity always compares **`Govuk::Render` output** to official fixtures. A Nunjucks-only suite, if run, stays on Node with the pinned package and never replaces the Perl gate.

## Why fixtures exist

Official `fixtures.json` files (one set per component per Frontend release) are the contract for **extensive 100% HTML parity testing** of whatever backend generates frontend markup. Sync them from the same `govuk-frontend` version as CSS/JS. Set them up from day one so every shipped component proves byte-for-byte equality — and so upgrades catch drift automatically.

Do **not** treat copy-pasted HTML from Design System examples or release notes as the source of truth; macros + fixtures are. Do **not** treat “Nunjucks still matches fixtures” as proof the backend is correct.

## Coverage gate

Application and library code under test should maintain thorough coverage of:

- **functions**
- **branches**
- **statements**

Run the Perl suite with `npm run test:perl` (`prove -r t`). Shared Node baseline and Sass gates enforce **100%** lines, branches, and functions. Do **not** normalise fixture HTML or skip parity cases to inflate coverage. Exclude only generated/vendor assets and explicit, documented exceptions (if any) in [tech-stack.md](tech-stack.md).

## Layers

| Layer                          | What it proves                                   | How                                                                                                                             |
| ------------------------------ | ------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------- |
| **Parity suite (primary)**     | **Perl HTML** matches fixture `html`             | Map fixture `options` → **`Govuk::Render`** → ordinal string equality vs fixture `html` — cover **all** fixtures extensively    |
| **Nunjucks suite (secondary)** | Stored fixtures still match Frontend macros      | Optional Node scripts via `govuk-frontend` Nunjucks; compare to fixture `html` — freshness only; does not replace the Perl suite |
| **HTTP smoke** (if applicable) | Preview/fixture surfaces wired                   | Hit preview and raw-fixture endpoints in a Testing env                                                                          |
| **Structural**                 | Nav lists components; no demos on index          | Assert homepage entries and absence of embedded demos                                                                           |
| **Fixture sync**               | App fixtures ≡ copies used by the Nunjucks suite | Byte-identical file check                                                                                                       |

## Hard rules

1. **Never** edit fixture `html` to make tests pass.
2. **Never** normalise or pretty-print HTML before compare.
3. **Never** mix Frontend versions between CSS/JS and fixtures.
4. Prefer in-process parity for the bulk of cases (fast, no HTTP); aim to exercise **every** fixture for each shipped component through **`Govuk::Render`**.
5. After upgrade, the **Perl parity suite** must be green (and any optional Nunjucks freshness check) — see [upgrading-govuk-frontend.md](upgrading-govuk-frontend.md). Always read https://github.com/alphagov/govuk-frontend/releases/latest first.
6. **Never** treat a green Nunjucks suite alone as release criteria for this Perl line.

## Encoding

Parity depends on **Nunjucks `escape`** (`&#39;` for `'`, real newlines in textarea values). Use the shared helper in [creating-components.md](creating-components.md) when not calling Nunjucks directly — the backend must emit the same encoding the fixtures expect (`Govuk::Nunjucks`).

## Commands

Document in [tech-stack.md](tech-stack.md):

- **Perl parity tests** (`t/02-fixture-parity.t` — Perl output vs **all** fixtures) — mandatory
- helpers and journey (`t/01-nunjucks.t`, `t/03-journey.t`)
- optional Nunjucks fixture verification (Node + `govuk-frontend`) — freshness only
- a single “verify” gate for local + CI that includes the Perl parity suite

`npm test` runs the Node baseline/Sass gates, builds styles, then `npm run test:perl`. `npm run verify` also runs docs and `audit:npm`.

## Preview as human parity browser

Previews load fixtures with [`Govuk::Fixtures`](../lib/Govuk/Fixtures.pm) and render with [`Govuk::Render`](../lib/Govuk/Render.pm) — the **same path** as the parity suite — so attribute key order and JSON number spelling match. Do not feed fixture options through unordered plain hashes for parity checks: that re-sorts keys and can widen numbers, which falsely reports mismatches. Use ordered `Govuk::Params`.

Previews render **one selected fixture**, show **Perl-rendered HTML**, and display a parity success/fail banner. Details: [preview-server.md](preview-server.md).

## Adding tests for a new component

Follow steps 8–9 in [creating-components.md](creating-components.md). Extend the closest sibling’s **Perl parity** coverage; cover every fixture name. Add an optional Nunjucks freshness check only if you maintain one.
