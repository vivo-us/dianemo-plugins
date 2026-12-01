---
name: dev
description: dianemo-plugins dev command reference. Use when installing, building, running tests, or running the pre-PR checks (format, import order, lint, types, licenses, package contents, version plan).
---

# dianemo-plugins Dev Commands

A library repository: 22 published packages, `@dianemo/plugin-kit` and the 21 plugins that peer-depend
on it, in `packages/`. `@dianemo/core` is a peer dependency installed from npm, not built here. No
services, no database, no Docker. There is no project CLI.

Everything is a root npm script, an Nx target from a package's `project.json` or `package.json`,
Docker Compose, or Prisma run inside the service package. Commands say which directory they run
from; "root" is the repository root.

## Setup

```sh
fnm use            # or nvm use; reads .nvmrc (Node 26 for development)
npm ci
```

`engines.node` is pinned to the LTS major for a service (`26.x.x`) and a minimum for a library
(`>=22`); a library's code uses no API newer than that minimum.

## Root Scripts

Every repository has these (standards 4.2, 4.6, 7.1):

| Script                                | Runs                                                                                                |
| ------------------------------------- | --------------------------------------------------------------------------------------------------- |
| `format` / `format:check`             | Prettier                                                                                            |
| `sort-imports` / `sort-imports:check` | `scripts/sort-imports.ts`: single-line imports longest first, then multi-line                       |
| `lint`                                | ESLint                                                                                              |
| `check`                               | `nx run-many -t check` (`tsc --noEmit` per package) and `tsc -p tsconfig.scripts.json`              |
| `license:check`                       | Production dependencies against the license allowlist                                               |
| `build`                               | `nx run-many -t build`                                                                              |
| `test:unit`                           | The `unit` test project(s)                                                                          |
| `test:types`                          | Type tests (`*.test-d.ts`) of the published packages                                                |
| `pack:check`                          | What `npm pack` would ship for each published package, its exports and dependencies (after `build`) |
| `readme:check`                        | Type-checks and runs every ` ```ts ` block in the published packages' READMEs (after `build`)       |
| `version-plan`                        | `nx release plan`: writes a file under `.nx/version-plans/`                                         |

<!-- project: dianemo-plugins -->

| Script                        | Runs                                                                                 |
| ----------------------------- | ------------------------------------------------------------------------------------ |
| `test`                        | `test:unit` and `test:types` in one Vitest run                                       |
| `exports` / `exports:check`   | `scripts/generate-exports.mjs`: each package's `exports` map, from the files on disk |
| `version-plan:check`          | `nx release plan:check`: is a plan required, and is it there                         |
| `release` / `release:publish` | Only for releasing by hand; see `docs/releasing.md`                                  |
| `clean`                       | Each package's `dist/`                                                               |

Two scripts differ from the standard here. `pack:check` and `readme:check` still run this repo's
own `scripts/verify-package.mjs` and `scripts/verify-readme-examples.mjs`. The shared
`check-pack.ts` fails `@dianemo/plugin-kit`'s types-only peer dependency on `@dianemo/core`, and
reads an import inside a comment in `plugin-shopify`. The shared `check-readme-examples.ts` runs
every block, while these READMEs' examples need real credentials and Redis, so `readme:check`
type-checks each README's **first** ` ```ts ` block and runs nothing.

<!-- /project -->

The scripts in `scripts/` are TypeScript run directly by Node (`node scripts/<name>.ts`): no
`tsx`, no build. The shared ones (`sort-imports.ts`, `check-licenses.ts`, `check-pack.ts`,
`check-readme-examples.ts`, `release-versions.ts`) are identical copies of the standards
repository's `shared/scripts/`; a change goes there first (standards 4.7). Sort specific files with
`node scripts/sort-imports.ts <path>...`.

## Nx Targets

Run with `npx nx run <project>:<target>`, or across projects with `npx nx run-many -t <target>`.

| Project                                        | Targets          |
| ---------------------------------------------- | ---------------- |
| `@dianemo/plugin-kit`                          | `build`, `check` |
| `@dianemo/plugin-<name>` (each of the plugins) | `build`, `check` |

Every plugin compiles against `@dianemo/plugin-kit`'s `dist/`, so `build` and `check` depend on
`^build` and Nx builds the kit first. Don't loop over workspaces with `npm run build --workspaces`:
npm runs them alphabetically, and every plugin sorting before `plugin-kit` fails with `TS2307`.
After a kit-only edit, `npx nx run @dianemo/plugin-kit:build` is the whole job.

The unit and type tests run from the root `vitest.config.ts`, not as Nx targets.

## Before Creating a PR

CI runs each of these as its own step and fails on any (standards 8):

```sh
npm run format:check && npm run sort-imports:check && npm run lint && npm run check \
  && npm run license:check && npm run build && npm run test:unit && npm run test:types \
  && npm run pack:check && npm run readme:check
```

<!-- project: dianemo-plugins -->

Two orders matter here, and both have cost real time:

- **`format` before `sort-imports`.** The sorter orders by line length, so Prettier changing a
  line's width changes where it sorts.
- **`build` before `pack:check` and `readme:check`.** Both read `dist/`; against stale output they
  report failures that don't exist.

Also before a PR:

- **`npm run exports`** whenever a file under a package's `src/requests/` is added, moved, renamed or
  deleted. A stale map passes every in-repo test, which imports by path, while the module is
  unreachable to a consumer. `pack:check` catches it, so it fails in CI's `package` job.
- **Unused imports.** `tsconfig.base.json` doesn't set `noUnusedLocals`; check a moved function
  with `npx tsc --noEmit --noUnusedLocals --noUnusedParameters -p packages/<pkg>/tsconfig.json`.
  The repo is clean under those flags, so any hit is yours.
- **Prettier is on a caret range.** Formatting churn in files you didn't touch means a newer 3.x
  than the lockfile's; check `npx prettier --version` before committing it.

<!-- /project -->

`npm run format` and `npm run sort-imports` fix what their checks report. Run the focused tests for
what you changed; CI runs the full suite.

A change to a released package needs a version plan: `npm run version-plan`, then commit the file in
`.nx/version-plans/`. A breaking change is `major`, also before 1.0. The PR description comes from
the `pr-description` skill.

<!-- project: dianemo-plugins -->

Every package under `packages/` needs one for a change outside Markdown and its `test/`. The plan's
body is the release note in that package's `CHANGELOG.md`, so write it for a consumer. Never edit a
`version` field or a `CHANGELOG.md`: the release PR owns both. A `plugin-kit` release doesn't
re-release the plugins (`updateDependents: "never"`); `docs/releasing.md` has why, and the whole
flow.

<!-- /project -->

## Running Tests

- Unit tests need no `.env`, database, Redis or server.
- While working, run the focused tests (one file, or a tag expression); the full suite runs in CI,
  or once at the end.
- Details: the `test` skill.

```sh
npm test                                                   # root: unit and type tests together
npx vitest run packages/plugin-fedex/test/shipping.test.ts # one file
npx vitest run test/auth.test.ts                           # one repo-wide suite
```

## Troubleshooting

- `pack:check` or `readme:check` says `dist/…` is missing → `npm run build` first.
- `license:check` fails on a new dependency → pick another, or get a maintainer's approval and add
  it to `license-exceptions.json` and `NOTICE`.
- An engine warning on install → use the Node version in `.nvmrc`.

<!-- project: dianemo-plugins -->

- `TS2307: Cannot find module '@dianemo/plugin-kit'` → the kit isn't built; `npm run build`, or
  `npx nx run @dianemo/plugin-kit:build`.
- `pack:check` says an `exports` map is stale → `npm run exports`.
- `pack:check` says a declared dependency is never imported → it's types-only; move it to
  `devDependencies` (`docs/dependency-hygiene.md`).
- `npm test` and a bare `npx vitest run` report different totals → `npm test` adds `--typecheck`.

<!-- /project -->

## DO

- Run the CI checks before pushing
- Add a version plan for every changed released package

## DON'T

- Don't publish by hand: releases go through the version-bump PR and `publish.yml`
- Don't edit a shared script in `scripts/` here; change it in the standards repository
