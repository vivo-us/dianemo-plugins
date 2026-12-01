# plugin-kit

Every plugin depends on `@dianemo/plugin-kit`, which provides:

- **`tryHandleRequest`** — the handler-bound request executor. Request functions import it directly,
  which is what keeps their signatures at `(clientName, data)` with no handler parameter.
- **`bindTryHandleRequest(ctx)`** — called by each plugin's `createRequests` to establish that
  binding.
- **`backend()`** — the handler's storage backend, for plugins caching state others reuse (USPS
  payment tokens, for instance). How far that sharing reaches is the host's choice of backend, not
  the plugin's: fleet-wide on `@dianemo/backend-redis`, process-local on the memory backend.
- **`acquireLock` / `releaseLock`** — a short-lived lock, for work that should happen once rather
  than once per replica.
- **`CurrencyCodes`** — the ISO 4217 enum several integrations share; it is the declared type of
  required fields in five plugins, so its accuracy moves money —
  [`currency-codes.md`](../packages/plugin-kit/docs/currency-codes.md).

## One handler per process

The binding is process-wide, held on a `Symbol.for` key rather than in module scope. Passing
plugins to a _second_ handler in the same process throws rather than rebinding, because a silent
rebind would route the first handler's traffic through the second's rate-limit budget — requests
would keep succeeding, against the wrong bucket. Module scope could not refuse that: npm installs a
second copy of `plugin-kit` whenever two plugins resolve incompatible ranges of it, and each copy
held its own state, so the guard failed open.

If you genuinely need two handlers, run them in separate processes.
