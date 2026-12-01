# dianemo-plugins

<p>
  <img src="assets/dianemo-mark.png" alt="dianemo" width="120">
</p>

Integration plugins for [dianemo](https://github.com/vivo-us/dianemo), VIVO's rate-limiting request
handler: one published package per external API, each carrying that vendor's rate-limit calibration,
auth flow and typed request functions. Services that call FedEx, UPS, Amazon, Shopify and the other
vendors below install the plugins they need and compose them onto one handler.

## Packages

Twenty-one integrations, plus the shared toolkit they all depend on, each published to npm with its
own version. Each package carries its own vendor findings (rate-limit evidence, wire quirks and open
questions) under its `docs/` folder. They share one repository because they are version-locked to
the same `CreateClientData` type in `@dianemo/core`: one repository gives the same per-package
install with atomic changes when that type moves.

| Package                                                                      | Published | Integration                                                                                     | Vendor findings                                                                  |
| ---------------------------------------------------------------------------- | --------- | ----------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| [`@dianemo/plugin-kit`](packages/plugin-kit)                                 | npm       | The shared toolkit every plugin depends on; not installed directly ([docs](docs/plugin-kit.md)) | [Currency codes](packages/plugin-kit/docs/currency-codes.md)                     |
| [`@dianemo/plugin-amazon-spapi`](packages/plugin-amazon-spapi)               | npm       | Amazon Selling Partner API — multi-region, multi-marketplace                                    | [API notes](packages/plugin-amazon-spapi/docs/amazon-spapi-api.md)               |
| [`@dianemo/plugin-channel-advisor`](packages/plugin-channel-advisor)         | npm       | ChannelAdvisor — listings, orders, fulfillment                                                  | [API notes](packages/plugin-channel-advisor/docs/channel-advisor-api.md)         |
| [`@dianemo/plugin-ebay`](packages/plugin-ebay)                               | npm       | eBay — Sell Fulfillment orders                                                                  | [API notes](packages/plugin-ebay/docs/ebay-api.md)                               |
| [`@dianemo/plugin-extensiv`](packages/plugin-extensiv)                       | npm       | Extensiv (3PL Central) — multi-warehouse                                                        | [API notes](packages/plugin-extensiv/docs/extensiv-api.md)                       |
| [`@dianemo/plugin-fedex`](packages/plugin-fedex)                             | npm       | FedEx — shipping, rates, tracking, pickups, address validation, trade and customs               | [API notes](packages/plugin-fedex/docs/fedex-api.md)                             |
| [`@dianemo/plugin-google`](packages/plugin-google)                           | npm       | Google — OpenID Connect userinfo, Address Validation                                            | [API notes](packages/plugin-google/docs/google-api.md)                           |
| [`@dianemo/plugin-google-vertex-ai`](packages/plugin-google-vertex-ai)       | npm       | Google Vertex AI Search (Discovery Engine)                                                      | [API notes](packages/plugin-google-vertex-ai/docs/vertex-ai-api.md)              |
| [`@dianemo/plugin-helpscout`](packages/plugin-helpscout)                     | npm       | Help Scout — conversation reads                                                                 | [API notes](packages/plugin-helpscout/docs/helpscout-api.md)                     |
| [`@dianemo/plugin-labelary`](packages/plugin-labelary)                       | npm       | Labelary — ZPL label rendering                                                                  | [API notes](packages/plugin-labelary/docs/labelary-api.md)                       |
| [`@dianemo/plugin-mainfreight`](packages/plugin-mainfreight)                 | npm       | Mainfreight — freight and warehousing                                                           | [API notes](packages/plugin-mainfreight/docs/mainfreight-api.md)                 |
| [`@dianemo/plugin-newegg`](packages/plugin-newegg)                           | npm       | Newegg and Newegg Business                                                                      | [API notes](packages/plugin-newegg/docs/newegg-api.md)                           |
| [`@dianemo/plugin-open-exchange-rates`](packages/plugin-open-exchange-rates) | npm       | Open Exchange Rates                                                                             | [API notes](packages/plugin-open-exchange-rates/docs/open-exchange-rates-api.md) |
| [`@dianemo/plugin-printnode`](packages/plugin-printnode)                     | npm       | PrintNode — remote print dispatch                                                               | [API notes](packages/plugin-printnode/docs/printnode-api.md)                     |
| [`@dianemo/plugin-shopify`](packages/plugin-shopify)                         | npm       | Shopify Admin API — GraphQL                                                                     | [API notes](packages/plugin-shopify/docs/shopify-api.md)                         |
| [`@dianemo/plugin-smarty`](packages/plugin-smarty)                           | npm       | Smarty — address verification, autocomplete, ZIP Code, extraction, reverse geocoding            | [API notes](packages/plugin-smarty/docs/smarty-api.md)                           |
| [`@dianemo/plugin-stripe`](packages/plugin-stripe)                           | npm       | Stripe — payment intents, refunds, webhooks                                                     | [API notes](packages/plugin-stripe/docs/stripe-api.md)                           |
| [`@dianemo/plugin-unis`](packages/plugin-unis)                               | npm       | UNIS — receipts and outbound orders                                                             | [API notes](packages/plugin-unis/docs/unis-api.md)                               |
| [`@dianemo/plugin-ups`](packages/plugin-ups)                                 | npm       | UPS — shipping, rating, tracking, pickups, customs, freight forwarding                          | [API notes](packages/plugin-ups/docs/ups-api.md)                                 |
| [`@dianemo/plugin-usps`](packages/plugin-usps)                               | npm       | USPS — labels, prices, tracking, pickups, addresses, subscriptions                              | [API notes](packages/plugin-usps/docs/usps-api.md)                               |
| [`@dianemo/plugin-walmart`](packages/plugin-walmart)                         | npm       | Walmart Marketplace                                                                             | [API notes](packages/plugin-walmart/docs/walmart-api.md)                         |
| [`@dianemo/plugin-wayfair`](packages/plugin-wayfair)                         | npm       | Wayfair — dropship purchase orders                                                              | [API notes](packages/plugin-wayfair/docs/wayfair-api.md)                         |

## Getting started

```bash
npm install @dianemo/core @dianemo/backend-redis @dianemo/plugin-fedex @dianemo/plugin-ups ioredis
```

```ts
import RequestHandler, { buildClientName } from "@dianemo/core";
import { redisBackend } from "@dianemo/backend-redis";
import fedex from "@dianemo/plugin-fedex";
import ups from "@dianemo/plugin-ups";
import { Redis } from "ioredis";

// core 2.0 rejects a key shorter than 32 characters (`key_too_short`)
const handler = new RequestHandler({
  key: process.env.DIANEMO_KEY!,
  backend: redisBackend(new Redis(process.env.REDIS_URL!)),
});

export const requests = handler.use(fedex, ups);

await handler.addTemplateClient("fedex", {
  instanceId: "production",
  baseUrl: "https://apis.fedex.com",
  clientId: process.env.FEDEX_CLIENT_ID!,
  clientSecret: process.env.FEDEX_CLIENT_SECRET!,
});

// "fedex:_:production" — <template>:<organizationId | "_">:<instanceId>
const account = buildClientName("fedex", { instanceId: "production" });

await requests.fedex.trackPackages(account, {
  includeDetailedScans: true,
  trackingInfo: [{ trackingNumberInfo: { trackingNumber: "794953555551" } }],
});
```

`requests` is typed from exactly the plugins you passed — a plugin you didn't install doesn't appear
on it.

### Developing

```bash
npm ci
npm run build    # plugin-kit first, then the 21 plugins
npm test         # unit and type tests
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the checks to run before a pull request, and
[`.claude/skills/writing-a-plugin`](.claude/skills/writing-a-plugin/SKILL.md) for adding a plugin.
`@dianemo/core` installs from npm like any other dependency; no sibling checkout is needed.

## Documentation

Vendor findings live in the package they describe, in `packages/plugin-<name>/docs/`, and ship in
its tarball so the pointers in its published `dist/` resolve; the [Packages](#packages) table links
each one. Repo-wide concerns live in [`docs/`](docs/):

| Document                                              | What it covers                                                       |
| ----------------------------------------------------- | -------------------------------------------------------------------- |
| [`plugin-kit.md`](docs/plugin-kit.md)                 | What `@dianemo/plugin-kit` provides, and why one handler per process |
| [`core-behaviour.md`](docs/core-behaviour.md)         | `@dianemo/core` behaviour that more than one plugin is built around  |
| [`oauth-grants.md`](docs/oauth-grants.md)             | The evidence behind `ACCEPTED_GRANTS` in `test/auth.test.ts`         |
| [`package-exports.md`](docs/package-exports.md)       | Why every `exports` map is enumerated rather than wildcarded         |
| [`dependency-hygiene.md`](docs/dependency-hygiene.md) | Why a declared runtime dependency must actually be imported          |
| [`releasing.md`](docs/releasing.md)                   | Version plans, the release PR, and how merging it publishes          |
| [`open-questions.md`](docs/open-questions.md)         | Everything unresolved, and what would settle each                    |

Two conventions run through all of it. **Say which kind of source you have**: vendor documentation,
an observed response, a vendor's own published client, a third party's schema dump and an inference
are five different strengths of claim. **Keep the negative results**: "searched X, Y and Z; none
publishes a figure" is a finding. The `comments` skill
([`.claude/skills/comments`](.claude/skills/comments/SKILL.md)) carries the full rule.

## Current state

- **Done:** 21 plugins and `plugin-kit`, published to npm with provenance from `publish.yml`. Every
  plugin composes onto a handler, obtains a token and targets only clients its template registered;
  four repo-wide suites check that structurally. `plugin-fedex` also has behavioural tests: request
  routing, the rate-limit calibration and the binding guards.
- **Not covered:** the individual request functions, about 320 across 21 vendors. They are thin
  wrappers over `tryHandleRequest`; the valuable tests would be contract tests per vendor, which
  don't exist yet. No package has type tests of its own; `test/composition.test-d.ts` covers three
  plugins together.
- **Known gaps** ([`docs/open-questions.md`](docs/open-questions.md) has the full list):
  - A vendor that signals rate limiting with a 403 can't arm a fleet-wide freeze: core freezes
    only for 429, 5xx and connection resets. No plugin signals that way today.
  - UNIS reports no token lifetime, so `plugin-unis` renews hourly on a chosen ceiling; the real
    lifetime is unknown. Its 1,000/min per-IP quota is invisible to a per-client budget, as is
    FedEx's per-project 1,400 per 10 s.
  - Eight rate limits are this repository's own ceilings, not vendor figures; each says so where it
    is declared.
- **Standards:** `pack:check` and `readme:check` still run this repository's own scripts rather than
  the shared ones, which fail `plugin-kit`'s types-only peer dependency and can't run README examples
  that need real credentials.

## License

Apache-2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
