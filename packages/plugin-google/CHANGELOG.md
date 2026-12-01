## 2.2.0 (2026-12-01)

### 🚀 Features

- Requires Node 22 or later (`engines.node` was `>=20`; Node 20 reached end-of-life in April 2026). VIVO is now the copyright holder in `NOTICE` and the package `author`. The package no longer ships `src/` or source and declaration maps, so go-to-definition lands in the `.d.ts`. No change to the API. ([#22](https://github.com/vivo-us/dianemo-plugins/pull/22))

### 🧱 Updated Dependencies

- Updated @dianemo/plugin-kit to 2.1.0

### ❤️ Thank You

- Aaron Leman

## 2.1.1 (2026-11-30)

### 🩹 Fixes

- The repository moved to `github.com/vivo-us/dianemo-plugins`. Each package's `repository` link, NOTICE and README point there (and to `github.com/vivo-us/dianemo` for core). Nothing else changes; package names stay the same. ([#19](https://github.com/vivo-us/dianemo-plugins/pull/19))

### 🧱 Updated Dependencies

- Updated @dianemo/plugin-kit to 2.0.1

### ❤️ Thank You

- Aaron Leman

## 2.1.0 (2026-11-18)

### 🚀 Features

- Adds service-account sign-in and the whole of Google's Sheets API v4. ([#14](https://github.com/dianemo/dianemo-plugins/pull/14))

  A Google account can now be registered with `serviceAccountEmail`, `privateKey` and
  `scopes` instead of an OAuth pair; the assertion is re-signed on every refresh. The two
  are mutually exclusive, and an `apiKey` can accompany either.

  The 17 Sheets calls are on `requests.google`: seven reads (`getSpreadsheet`, `getValues`,
  `batchGetValues`, and the data-filter and developer-metadata variants) on a `sheetsRead`
  sub-client, and ten writes (`createSpreadsheet`, `batchUpdateSpreadsheet`, `updateValues`,
  `appendValues`, the batch and clear variants, and `copySheetTo`) on `sheetsWrite`. Their
  request and response types are exported with Google's own names. Each sub-client is
  metered at Google's 60 requests per minute per user per project. Writes are not retried
  on a 5xx, a timeout or a dropped connection, so a repeated call cannot append twice.
  Failures raise `GGL_0009` (not found or not shared), `GGL_0010` (invalid request),
  `GGL_0011` (quota), `GGL_0012` (anything else, including a token missing the needed scope)
  or `GGL_0013` (Google sign-in failed: the token endpoint refused the credentials). Error
  codes `GGL_0009` to `GGL_0013` are new. The Sheets sub-clients exist only on a service-account
  or OAuth account, a malformed `privateKey` is refused at registration, and the Sheets schema
  types are exported from the package root.

  BREAKING: the `@dianemo/core` peer dependency is now `^2.1.1`, the first release in which
  a refresh-config interceptor survives core's deep copy. Upgrade `@dianemo/core` before
  upgrading this package.

### ❤️ Thank You

- Aaron Leman