---
name: production-patterns
description: Picks and applies the production patterns a feature needs (idempotency, locking, ledgers, outbox, timeouts/retries/circuit breakers, rate limiting, caching, backpressure, sagas, tenant isolation, object-level authorization, field encryption, zero-downtime deploys, logging/tracing/SLOs) and keeps out the ones it does not (CQRS, event sourcing, sharding, microservices, mTLS, policy engines). Use it whenever you plan, build, change or review a feature touching money or balances, stock or quotas, payments or webhooks, requests users can double-submit, external API calls, queues or background jobs, emails sent after a DB write, several tenants or branches, record-level permissions, personal or financial data, heavy traffic, or a deploy to a live app. Use it even when no pattern is named, e.g. "top up saldo", "potong stok pas checkout", "kirim email setelah order", "admin cabang cuma lihat cabangnya", "data gaji harus aman".
---

# Production patterns

A feature can fail in production in two ways. It can miss a pattern it needed: a customer is
charged twice, the last item is sold to two people, an email is lost, one tenant sees another's
data. Or it can carry patterns it did not need: CQRS, event sourcing or microservices on a small
app make every later change slow and buggy. This skill prevents both. Match each pattern to a
concrete risk in the feature, then build it at the smallest scale that removes the risk.

## Step 1. Find the triggers

Read the feature request and the code it touches. For every row whose trigger is present, the
pattern is **required**. Do not wait for the user to name it; they usually will not.

| Trigger in the feature | Required pattern | Details |
|---|---|---|
| Money, balances, credits, points, payroll, invoices | Append-only ledger + atomic balance update + idempotency | `references/data.md` §1-3 |
| Stock, seats, quotas, "last one", counters several users change | Atomic conditional update or lock (no read-then-write) | `references/data.md` §2 |
| A request a user can double-submit or a client/proxy can retry (create order, pay, transfer, send) | Idempotency key | `references/data.md` §1 |
| Incoming webhooks or queue messages | Deduplicate by event/message ID; verify the signature | `references/data.md` §1, `references/security.md` §1 |
| An email, notification, message or call to another system that must happen after a DB write | Transactional outbox (or a durable queue/workflow) | `references/data.md` §4 |
| A call to an external API or another service | Timeout + bounded retries with backoff and jitter (idempotent calls only) + fallback; circuit breaker when the dependency is critical and called often | `references/resilience.md` §1-2 |
| A public endpoint, login, OTP, signup, contact form, AI or other costly endpoint | Rate limiting | `references/resilience.md` §3 |
| A slow or very frequently read page or query | Index first, then caching with an explicit invalidation rule | `references/resilience.md` §4 |
| Bulk work, imports, fan-out, a queue consumer | Bounded concurrency + backpressure + dead-letter handling | `references/resilience.md` §5 |
| One business action spanning several services or external APIs (charge, then reserve, then ship) | Saga with compensations (durable workflow) | `references/resilience.md` §6 |
| Several organizations, tenants, branches or stores in one app | Tenant isolation on every query, job, cache key and file path | `references/security.md` §3 |
| Users who may see or edit only some records (own records, own branch, by status) | Object-level authorization, deny by default, one policy module | `references/security.md` §2 |
| National ID numbers, bank accounts, salaries, health data, tokens, API keys | Field-level encryption, keys outside the DB, no logging of the values | `references/security.md` §4 |
| Internal endpoints, admin panels, service-to-service calls | Authenticate every request; nothing is trusted for being "internal" | `references/security.md` §1 |
| Any change to an app people are using right now | Expand-then-contract migrations + gradual or blue-green rollout + a rollback path | `references/architecture.md` §3 |
| Any production service | Structured logs with a request ID + error tracking | `references/observability.md` §1 |

Several rows usually apply at once. A wallet top-up through a payment webhook hits money,
retries, webhooks and an external API.

## Step 2. Keep out what the feature does not need

These patterns are **off by default**. Use one only when its evidence condition is true, and
write the evidence down in the plan. "It might grow" is not evidence.

| Pattern | Use only when |
|---|---|
| CQRS with separate read and write stores | Reads and writes need different models or scaling and simpler options (indexes, a read replica, a summary table) were tried. Martin Fowler: "for most systems CQRS adds risky complexity". A separate query module or SQL view is fine without this. |
| Full event sourcing (state rebuilt from events) | The history itself is a requirement: replaying, "state at date X", or several projections of the same events. For money, the ledger in `references/data.md` §3 already gives a full audit trail without it. |
| Sharding or partitioning | A measured problem: a table larger than the database server's RAM (PostgreSQL's rule of thumb), slow queries that survived indexing, or a platform size limit (D1 per-database size). Time-based partitioning for logs you drop by month is the common legitimate case. |
| Microservices, or splitting a service | Separate teams, deploy cadences or scaling needs. Otherwise a modular monolith (`references/architecture.md` §1). |
| Saga across services | The steps really are in different systems. Inside one database, use one transaction or one batch. |
| Policy engine service (OPA, Cedar, OpenFGA) | Policies must change without a deploy, or many services share them. Otherwise one `can(user, action, resource)` module in code. |
| mTLS | The other side requires client certificates, or a compliance rule demands it. Otherwise HTTPS plus signed tokens. |
| Distributed tracing (OpenTelemetry) | A request crosses two or more of your services or queues and you cannot find where it is slow. |
| Formal SLI/SLO/error budget | The service has paying customers or an uptime promise. |
| A dependency-injection container | Never by default in TypeScript or Go. Pass dependencies as parameters (`references/architecture.md` §2). |

If you add one of these, say why in one line to the user, with the evidence.

## Step 3. Pick the implementation for this stack

Read the repo first (`wrangler.toml`/`wrangler.jsonc`, ORM config, `package.json`, `go.mod`,
deploy files) and use what the project already has. Each reference file gives the
implementation per stack. Quick map:

| Need | Cloudflare Workers | PostgreSQL / MySQL (VPS, Supabase) |
|---|---|---|
| Atomic multi-statement write | D1 `batch()` (no `BEGIN TRANSACTION` in D1; Drizzle `db.batch()`, not `db.transaction()`) or a Durable Object | A real transaction |
| One writer at a time per entity (wallet, product) | A Durable Object per entity | `SELECT ... FOR UPDATE`, or a conditional `UPDATE` |
| Background delivery after a write | Outbox row in the same batch, relayed by a Cron Trigger or Queue consumer | Outbox table + worker using `FOR UPDATE SKIP LOCKED` |
| Multi-step flow with retries and rollback | Cloudflare Workflows (steps retry; rollback handlers for compensation) | A job table/queue with explicit compensation steps |
| Rate limiting | Rate Limiting binding for abuse (approximate, per location); a Durable Object or DB counter for exact quotas | Redis or DB counter (sliding window or token bucket) |
| Cache | Cache API / KV (KV is eventually consistent, about 60 s) | Redis (cache-aside) |
| Gradual rollout | `wrangler versions upload` + `wrangler versions deploy` with percentages; `wrangler rollback` | Blue-green behind nginx or the load balancer, with a health check |
| Logs and traces | Workers Logs (`observability.enabled`), traces and OpenTelemetry export | Structured logs (journald or files), OpenTelemetry SDK when needed |

## Step 4. Prove each pattern with a test

A pattern without a test that fails without it is decoration. For each required pattern, add a
test that would fail if the pattern were missing:

| Pattern | Test that proves it |
|---|---|
| Idempotency | The same request with the same key, sent twice and also concurrently, causes one effect and both replies are equal. A reused key with a different body is rejected. |
| Atomic update or lock | N concurrent requests for the last unit: exactly one succeeds; the balance or stock never goes negative. |
| Ledger | Sum of the ledger equals the stored balance after the test; no code path updates or deletes ledger rows. |
| Outbox | Make the sender fail: the DB change stays, the outbox row stays pending and is delivered on the next run, exactly once from the consumer's point of view. |
| Timeout, retry, breaker | A stub that hangs or returns 500: the call ends within the timeout, retries stop at the cap, non-idempotent calls are not retried. |
| Rate limit | Request N+1 in the window gets 429 with `Retry-After`. |
| Tenant isolation, authorization | A user of tenant or branch A asking for B's record by ID gets 404 or 403, on list, read, update and delete. |
| Field encryption | The stored column does not contain the plaintext; read returns the plaintext; logs and error messages do not contain it. |
| Migration | The previous code version still works against the migrated schema. |

Run them with the project's test runner. For Workers, use the Workers Vitest integration or
`wrangler dev` with local D1 so D1 and Durable Object behaviour is real.

## Step 5. Report the decision

Before you build, tell the user in a few lines which patterns you will apply and why, and which
tempting ones you leave out. Put the same list in the final report:

```
Patterns
- Applied: idempotency key on POST /purchase (double-tap and client retry), conditional
  balance update in one D1 batch with a ledger row (no negative balance under concurrency),
  webhook dedup by provider event ID + signature check.
- Not needed: CQRS, event sourcing, sharding (one D1 database, low volume), saga (one database).
```

## Related skills

Load these too when they apply: `domain-modeling` for naming and aggregates, `codebase-design`
for module boundaries, `security-audit` for a security review, `tdd` for the tests above,
`cloudflare` for choosing Cloudflare products.
