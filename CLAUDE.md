# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project overview

**dianemo-plugins** holds the integration plugins for
[dianemo](https://github.com/vivo-us/dianemo), VIVO's rate-limiting request handler: one published
npm package per external API. 22 packages: `@dianemo/plugin-kit` plus 21 plugins. Read
[README.md](README.md) first; its _Current state_ section lists what is done and what is not, and
[`docs/open-questions.md`](docs/open-questions.md) is the countable list of what is unresolved.

`@dianemo/core` is the request handler these plug into. It is a **peer dependency installed from
npm**, not built here: read its behaviour from `node_modules/@dianemo/core/dist/`, and put anything
you learn in `docs/core-behaviour.md`.

A plugin has two halves, no more:

- `registerTemplate` describes the _shape_ of a client: its rate-limit calibration and its auth
  flow. It carries no credentials; those arrive later via `addTemplateClient`, so a plugin never
  knows where they came from.
- `createRequests` returns the request functions, bound to the handler by `bindTryHandleRequest`.

A caller composes them with `handler.use(fedex, ups)` and gets `{ fedex: {…}, ups: {…} }`.

## Layout

| Path                                   | Holds                                                                                                                                         |
| -------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `packages/plugin-kit/`                 | The binding (`tryHandleRequest`), the backend and lock helpers, `CurrencyCodes`; every plugin peers on it                                     |
| `packages/plugin-<name>/src/client.ts` | The template: rate limit, auth flow, sub-clients                                                                                              |
| `packages/plugin-<name>/src/requests/` | Request functions by family; each file is a public subpath (`npm run exports`)                                                                |
| `packages/plugin-<name>/docs/`         | That vendor's findings, shipped in the tarball                                                                                                |
| `packages/plugin-<name>/test/`         | The package's tests (not published)                                                                                                           |
| `test/`                                | The four repo-wide suites                                                                                                                     |
| `docs/`                                | Findings that outlive one package, and `releasing.md`                                                                                         |
| `scripts/`                             | `sort-imports.ts`, `check-licenses.ts`, `release-versions.ts` (shared; change them in the standards repo), and this repo's own `.mjs` scripts |
| `.github/workflows/`                   | CI, version-plan check, version PR, publish, PR labels                                                                                        |
| `.nx/version-plans/`                   | Pending version plans                                                                                                                         |

## Key conventions

- This repository follows the
  [VIVO coding standards](https://github.com/vivo-us/vivo-coding-standards).
- ESM only, TypeScript strict, `.js` extensions on relative imports.
- Imports sorted by length (`npm run sort-imports`); Prettier; `import type` for types; no `any`.
- `engines.node` is a minimum (`>=22`), so don't use APIs newer than Node 22.
- Every change to a published package needs a version plan; breaking changes are `major`.
- PR titles are Conventional Commits headers (`feat(fedex): …`); branches are
  `feature/`, `bugfix/`, `hotfix/` or `chore/` plus a hyphenated description.
- Comments follow the `comments` skill, which also carries this repo's rules for `docs/` pointers
  and rate-limit sources. In-file rules for package code are in
  `.claude/skills/writing-a-plugin/conventions.md`.

Specific to this repository:

- **`clientName` is always the first parameter** of a request function. Two adjacent bare `string`
  parameters are invisible to TypeScript when swapped; this was broken in 25 of one package's 33
  functions.
- **Client names are built, never concatenated.** `buildClientName(template, creds)` yields
  `<template>:<organizationId | "_">:<instanceId>`. Sub-client segments are appended by the plugin,
  never by the caller.
- **One error code per distinct failure.** Three-letter prefix unique to the package, four digits.
  Gaps are fine; reuse is not. A transport failure and a business-logic failure in the same function
  are two codes.
- **A rate limit carries its source**: URL and date checked, in the comment or the `docs/` section
  it points at. Eight limits are this repo's own ceilings, and each says so.
- **`plugin-kit` is a peer dependency everywhere.** It holds process-global singleton state, so a
  second copy in `node_modules` means two bindings and a guard that fails open.
- **A finding is documentation, not a comment.** A vendor finding goes in
  `packages/plugin-<name>/docs/<name>-api.md`; one that outlives a package goes in the repo's
  `docs/`. A pointer in code says which: `docs/ups-api.md` is the package's own,
  `/docs/core-behaviour.md` the repo's. Say which kind of source you have, and keep the negative
  results.

| Skill              | Use it for                                                                 |
| ------------------ | -------------------------------------------------------------------------- |
| `dev`              | Every command, and the checks before a PR                                  |
| `test`             | Where a test goes, the repo-wide suites, how to run them                   |
| `comments`         | Comments, and where a finding is written up instead                        |
| `pr-description`   | Filling in the PR template and checking the title                          |
| `writing-a-plugin` | Adding a package for a new API; `conventions.md` for code inside a package |

## Local development

```sh
npm ci
npm run build    # Nx builds plugin-kit, then the 21 plugins
npm test         # unit and type tests
```

The `dev` skill lists every command and the pre-PR checks. Two orders matter: `format` before
`sort-imports` (the sorter orders by line length), and `build` before `pack:check` and
`readme:check` (both read `dist/`).

## What not to do

- Don't build with `npm run build --workspaces`: npm runs workspaces alphabetically, so every plugin
  sorting before `plugin-kit` fails against a `dist/` that doesn't exist yet. `npm run build` uses
  Nx, which orders them.
- Don't add a plugin without the repo-wide files: `test/allPlugins.test.ts` and
  `test/requestClientNames.test.ts` hard-code the plugin count, `requestClientNames` needs a `CASES`
  entry, `test/auth.test.ts` an `ACCEPTED_GRANTS` row for an OAuth plugin, and `nx.json`
  `release.projects` the package name. See `writing-a-plugin`.
- Don't treat a registered client as usable: a parent that owns auth for its sub-clients has no
  `baseURL`. `test/requestClientNames.test.ts` checks this.
- Don't edit a `version` field or a `CHANGELOG.md`, and don't name a branch `chore/release-…`:
  merging one publishes. Releases go through the version PR and `publish.yml`
  (`docs/releasing.md`).
- Don't hand-write an `exports` map; run `npm run exports`.
- Don't flatten an inference into "the API does X". Vendor documentation, an observed response, a
  vendor's own client, a third party's schema dump and an inference are five strengths of claim.
- Don't edit a shared script in `scripts/`; change it in the standards repository.
