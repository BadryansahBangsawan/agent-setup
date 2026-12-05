# Architecture and delivery patterns

## Contents
1. Modular monolith and DDD
2. Dependency injection without a container
3. Zero-downtime deploys

## 1. Modular monolith and DDD

**Why:** code whose names and boundaries match the business is easier to change and to reason
about; code split into services too early pays network, deploy and consistency costs on every
change.

- Start as one deployable app split into modules by business capability (`billing/`,
  `payroll/`, `inventory/`), not by technical layer only. Each module exposes a small interface;
  other modules do not reach into its tables.
- **Ubiquitous language:** types, functions, tables and UI use the business's own words. Load
  `domain-modeling` to build the glossary and record decisions.
- **Aggregate = consistency boundary:** the cluster of data that must change together and obey
  one rule (a wallet and its entries, an order and its lines). It is also what you lock or route
  to one Durable Object (`data.md` §2). One transaction changes one aggregate; changes to others
  follow via the outbox.
- **Value objects** for concepts with rules: `Money` (integer minor units + currency), `Email`,
  `Period`. Validate once, at creation (Zod at the edge).
- **Bounded contexts:** the same word may mean different things in different modules ("employee"
  in payroll vs in attendance). Keep separate models rather than one giant shared type.
- Tactical DDD in full (repositories, domain events, factories everywhere) is for complex
  domains. A CRUD screen does not need it.
- Load `codebase-design` when you design or change a module's interface.

## 2. Dependency injection without a container

**Why:** code that creates its own DB client, clock and HTTP client cannot be tested without the
real ones, and cannot be swapped.

- Pass dependencies in: function parameters (`createOrder(deps, input)`) or constructor
  arguments. Build the real ones once at the edge (the Worker's `fetch` handler, `main()`).
- In Hono on Workers, bindings arrive in `c.env`; create services from them per request or via
  middleware that sets `c.var`.
- Depend on small interfaces you own (`PaymentGateway`, `Clock`, `Mailer`), with one real adapter
  and one fake for tests.
- No DI container or decorator framework unless the codebase already uses one.

## 3. Zero-downtime deploys

**Why:** a deploy that breaks for 30 seconds, or a migration that locks a table, hits real users;
a deploy with no rollback path turns a bug into an outage.

**Database migrations: expand, then contract.**
1. Expand: add new columns or tables as nullable or with defaults; never rename or drop in the
   same release as the code change.
2. Deploy code that writes both old and new and reads the new with a fallback.
3. Backfill in batches.
4. Contract: once no running version uses the old column, drop it in a later release.
- Run the migration before the code that needs it. Avoid long locks: in PostgreSQL create
  indexes with `CREATE INDEX CONCURRENTLY`, and add constraints as `NOT VALID` then `VALIDATE`.
- Test: the previous code version still works against the new schema.

**Cloudflare Workers:** a deploy switches atomically. For risky changes, use gradual deployments:
`wrangler versions upload`, then `wrangler versions deploy <old>@90 <new>@10`, watch errors per
version, raise the percentage, and `wrangler rollback` if needed. Durable Objects run only one
version per object at a time, so keep DO storage changes backward compatible.

**VPS with systemd (blue-green):** run the new version on a second port as a second unit, check
its health endpoint, switch the nginx upstream and `nginx -s reload`, keep the old unit until the
new one is proven, then stop it. At minimum, handle `SIGTERM` gracefully (stop accepting, finish
in-flight requests) so a restart drops no requests.

**Feature flags** let you ship code dark and turn it on for some users; remove the flag once the
feature is fully on.

**Rollback plan:** before each deploy, know the command that undoes it and whether the migration
allows it (expand-only migrations do).
