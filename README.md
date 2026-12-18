# NEXUS Documentation

User-facing documentation for **NEXUS**, published with
[`docs.page`](https://docs.page).

This repository is the source for the NEXUS user guide. It is intentionally
**overview-level and non-technical**: it explains what NEXUS does and how to use
it, from the end user's point of view. It does not describe internal
architecture or implementation details.

**Live site:** <https://docs.page/xintel-labs/nexus-docs/>

## Layout

- `docs.json` — site configuration (name, logo, theme, sidebar).
- `docs/*.mdx` — the guide pages.
- `docs/assets/` — the logo and UI screenshots.
- `simulation_scripts/` — ready-to-use Rhai demo scripts (outside `docs/`; linked from the Simulations page).

## Local workflow

Validate the project (links, assets, metadata, render):

```sh
npx @docs.page/cli check
```

Preview it locally:

```sh
npx @docs.page/cli preview
```

> **Note:** the local preview streams only Markdown and config, not binary
> assets, so screenshots and the logo do **not** appear locally (a known
> `docs.page` limitation). They render on the published site and in GitHub
> branch/PR previews. Use `docs check` to confirm every referenced asset exists.

## Publishing

`docs.page` publishes directly from this public GitHub repository. Push to the
default branch and the site is served at
<https://docs.page/xintel-labs/nexus-docs/>.

## Editing guidelines

- Keep it an **overview**, not a reference manual.
- Stay **black-box**: no internal architecture, frameworks, database schemas or
  protocol internals.
- Use **plain language** and define any unavoidable term the first time it
  appears.
- Every page needs `title` and `description` frontmatter and must pass
  `docs check`.
