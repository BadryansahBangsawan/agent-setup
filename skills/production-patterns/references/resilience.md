# Resilience and scale patterns

## Contents
1. Timeouts and retries
2. Circuit breaker
3. Rate limiting
4. Caching
5. Backpressure and bounded concurrency
6. Saga

## 1. Timeouts and retries

**Why:** a slow dependency without a timeout ties up your request until the platform kills it;
retries without limits multiply load on a service that is already struggling.

- Every outbound call has a timeout. In Workers and Bun: `fetch(url, { signal:
  AbortSignal.timeout(5000) })`. In Go: a `context.WithTimeout` or `http.Client{Timeout: ...}`.
  Pick the value from the dependency's normal latency, not a round number.
- Retry only failures that can succeed later (network errors, 429, 502, 503, 504), never 4xx
  validation errors.
- Retry only idempotent calls, or calls carrying an idempotency key the other side honours.
  Retrying a non-idempotent payment call can charge twice.
- Capped exponential backoff with jitter (random delay), 2-3 attempts in a user request; more in
  background jobs. Without jitter, all clients retry at the same moment (AWS Builders' Library).
- Respect `Retry-After` when the server sends it.
- Have a fallback for the user: a clear error, a cached value, or "we'll notify you" with the
  work queued.
- Libraries: `cockatiel` (TypeScript: retry, timeout, circuit breaker, bulkhead, fallback; its
  docs do not list Workers support, so run its test in your runtime first), or a 20-line helper
  of your own. Cloudflare Workflows steps have built-in retries with backoff.

## 2. Circuit breaker

**Why:** when a dependency is down, every request still waits for its timeout, so your app slows
down with it. A breaker fails fast for a while, then lets a test request through.

- States: closed (normal) → open after N failures in a window (fail fast) → half-open after a
  cool-down (one test call) → closed on success.
- Use it when the dependency is critical and called often (payment, AI provider, shipping rates).
  For a call made a few times a day, a timeout plus retry is enough.
- Long-running servers (Bun, Node, Go on a VPS): in-process breaker (`cockatiel` in TS,
  `sony/gobreaker` in Go, or a small state machine of your own).
- Cloudflare Workers: isolates are short-lived and many, so in-memory breaker state is per
  isolate and resets often. It still helps under load. If the breaker must be shared, keep its
  state in a Durable Object (or KV, accepting about 60 s of lag).
- Log every state change; an open breaker is an alert.

## 3. Rate limiting

**Why:** protects login and OTP from brute force, costly endpoints (AI, email, SMS) from abuse,
and the server from bursts.

- Key by what you protect: user ID when logged in, IP for anonymous routes, API key for clients,
  plus the route.
- Answer `429 Too Many Requests` with `Retry-After`.
- Algorithms: fixed window (simple, allows bursts at window edges), sliding window (smoother),
  token bucket (allows a burst, then a steady rate; good for APIs).
- Cloudflare: the Workers Rate Limiting binding (`ratelimits` in Wrangler config, `limit({ key
  })`, period 10 or 60 s) is fast but approximate and counted per Cloudflare location: use it
  for abuse protection. For exact quotas (credits per month, plan limits) count in a Durable
  Object or the database. WAF rate-limiting rules protect before the Worker runs.
- VPS: Redis (`INCR` + `EXPIRE` for a window; a Lua script for a token bucket) or a DB counter.
  Hono middleware such as `hono-rate-limiter` takes a store.
- Exact quotas that cost money (AI tokens, SMS) are a balance: treat them with the ledger rules
  in `data.md` §3.

## 4. Caching

**Why:** repeated expensive reads. **Risk:** stale or leaked data. Add a cache only after indexes
and query fixes, and write down how each entry gets invalidated.

- **Cache-aside (default):** read the cache; on a miss read the DB and store the value with a
  TTL. On writes, delete the key (do not try to update it in place).
- **Write-through:** write the DB, then the cache, in the same code path, when reads right after
  writes must see the new value.
- **Write-behind:** write the cache first and the DB later. It loses data on a crash; avoid it
  unless a durable queue sits behind it.
- Versioned keys (`product:42:v7`, or include `updated_at`) avoid invalidation races.
- Never cache per-user or per-tenant data under a shared key: include the tenant and user in
  the key, or do not cache it.
- Stampede protection for hot keys: one request refreshes while others serve the old value
  (`stale-while-revalidate`), or a short lock.
- Cloudflare: Cache API (per data center) for HTTP responses; KV for read-heavy config
  (eventually consistent, about 60 s to propagate; never for balances or stock); D1 read replicas
  for queries. VPS: Redis.

## 5. Backpressure and bounded concurrency

**Why:** accepting more work than you can process grows memory and latency until the process
dies; unbounded `Promise.all` over 10,000 items does the same to your DB or a partner API.

- Limit concurrency in loops (`p-limit`, a worker pool, Go semaphores).
- Put bulk or slow work on a queue and return `202 Accepted` with a job ID.
- When the queue or the server is full, reject early with 429 or 503 and `Retry-After` instead
  of slowing everyone down.
- Cloudflare Queues: tune `max_batch_size`, `max_concurrency` and `retry_delay`; configure a
  dead-letter queue (messages go there after `max_retries`) and alert on it. Messages are
  at-least-once and unordered: consumers must be idempotent and must not assume order.
- Large imports: stream and process in chunks; record progress so a restart resumes.

## 6. Saga

**Why:** one action across several systems (charge the card, reserve stock, book the courier)
cannot use one database transaction. If step 3 fails, steps 1-2 must be undone.

- Model each step with a compensation (refund, release reservation). Compensations must be
  idempotent and retried until they succeed.
- Orchestrate it durably: Cloudflare Workflows (each step retries; rollback handlers run in
  reverse order when a step fails; check the current Workflows docs for the API), or a job table
  with a state machine on a VPS.
- Store the saga's state and every step's result so a crash resumes instead of restarting.
- Prefer reordering to need fewer compensations: reserve first, charge last.
- If all steps are in one database, this is not a saga: use one transaction or one D1 batch.
