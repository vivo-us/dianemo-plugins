---
name: test
description: Testing patterns for dianemo-plugins — the Vitest suite (unit and type-test projects), where each test goes, the four repo-wide suites, and published-package checks. Use when writing tests, deciding where a test goes, running the suite, or debugging test failures.
paths:
  - packages/*/test/**
  - test/**
  - vitest.config.ts
---

# Testing Patterns

Tests use **Vitest**. `src/tests/` mirrors `src/` in each package, so a source path tells you which
test covers it and a test's path tells you what it covers (standards 5.11, 4.6).

<!-- project: dianemo-plugins -->

This repository predates that layout. A package's tests are in `packages/<name>/test/`, named for
the request family or module they cover (`packages/plugin-fedex/test/shipping.test.ts` covers
`src/requests/shipping/`), and the repo-wide suites are in the root `test/`. Neither is published:
a package's `files` lists `dist` and `docs`, never `test` or `src`. `plugin-fedex` is the worked
example of per-package tests: request routing, the rate-limit calibration and the binding guards.

Four repo-wide suites catch what per-package tests can't. If you add or restructure a plugin, they
are what will tell you:

| Suite                             | Guards                                                                                                                                                                 |
| --------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `test/auth.test.ts`               | Every plugin can obtain a token: no unresolved `{{…}}`, no client-level `{{refreshToken}}`, a doc-cited `grant_type`, a `baseURL` and `rateLimit` on every leaf client |
| `test/requestClientNames.test.ts` | Every request function targets a client its template registered, **and that client is usable** (a parent that owns auth for its sub-clients has no `baseURL`)          |
| `test/allPlugins.test.ts`         | Every plugin composes and registers its own template name                                                                                                              |
| `test/composition.test-d.ts`      | Multi-plugin namespace inference, type-level                                                                                                                           |

`allPlugins` and `requestClientNames` hard-code the plugin count; the `writing-a-plugin` skill lists
everything a new package must be added to.

<!-- /project -->

## Projects

| Project | Files         | Needs                                                 |
| ------- | ------------- | ----------------------------------------------------- |
| `unit`  | `*.test.ts`   | Nothing: no server, database, Redis, Tereo or network |
| `types` | `*.test-d.ts` | (published packages) Vitest's typecheck; nothing runs |

## Where Does My Test Go?

<!-- project: dianemo-plugins -->

| Changing                                    | Test                                                              |
| ------------------------------------------- | ----------------------------------------------------------------- |
| a plugin's request family                   | `packages/plugin-<name>/test/<family>.test.ts`                    |
| a plugin's template (`client.ts`)           | `packages/plugin-<name>/test/plugin.test.ts`, and the root suites |
| `plugin-kit`                                | `packages/plugin-kit/test/<module>.test.ts`                       |
| something every plugin must satisfy         | a root `test/<rule>.test.ts`, iterating over `packages/plugin-*`  |
| the public types of several plugins at once | `test/composition.test-d.ts`                                      |

Shared fixtures are in `test/fixtures/`, and `test/setup.ts` runs before every file.

<!-- /project -->

## Running Tests

```sh
npm test                                                   # unit and type tests together
npm run test:unit                                          # unit tests only
npm run test:types                                         # type tests only
npx vitest run packages/plugin-fedex/test/shipping.test.ts # one file
```

During work, run the focused tests (the file, or a tag expression); CI runs the full suite.

## Published Packages

For each package published to npm (standards 4.6):

- **Type tests** (`src/tests/*.test-d.ts`, the `types` project) pin the public types with
  `expectTypeOf`, so a change that widens one to `any` fails.
- **README examples** are code: `npm run readme:check` type-checks every ` ```ts ` block against
  the built package and runs it.
- **Package contents**: `npm run pack:check` checks what `npm pack` would ship (no tests), the
  `exports` map, and that declared dependencies match what the build imports.

<!-- project: dianemo-plugins -->

Here the only type test is `test/composition.test-d.ts`, which covers three plugins together; no
package pins its own public types yet. `readme:check` type-checks only each README's first
` ```ts ` block and runs none of them, since they need real credentials and Redis (the `dev` skill
says why). `pack:check` also installs the tarballs and imports each one by bare specifier against
`@dianemo/core` from npm.

<!-- /project -->

## Writing Tests

- Test through the public API (a library's `src/index.ts`, a service's HTTP routes), not private
  helpers, unless a helper has rules of its own worth pinning down.
- Table-driven cases with `it.each`; one case per behaviour.
- Assert the error class and its fields (or the error code), not only that something threw.
- No snapshots for values a reader can't check by eye.
- Name a test for the behaviour: `it("returns 404 for a project in another organization")`.

<!-- project: dianemo-plugins -->

- Nothing leaves the process. Intercept at the handler, as `requestClientNames.test.ts` does by
  replacing `handleRequest`; never call a vendor.
- Reset the plugin-kit binding between handlers (`resetBinding()` from
  `@dianemo/plugin-kit/testing`): it is process-global, and a second handler otherwise throws.
- Assert the package's own error code (`FDX_0001`), since a caller matches on it.

<!-- /project -->

## DO

- Add type tests and README examples with every new public API of a published package
- Add a new plugin to the repo-wide suites' cases and counts

## DON'T

- Don't name a file after a bug or ticket, or invent an aspect
- Don't forget `.js` on relative imports in Node packages; sort imports like source files
