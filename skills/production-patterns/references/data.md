# Data and transaction patterns

## Contents
1. Idempotency
2. Atomic updates and locking
3. Ledger for money (and when full event sourcing is justified)
4. Transactional outbox
5. Read-heavy data: read models, replicas, CQRS
6. Partitioning and sharding

## 1. Idempotency

**Why:** networks drop replies, users double-tap, proxies and queues retry. Without idempotency
each retry repeats the effect: a second charge, a second order.

**Client-supplied key (POST/PATCH that creates or moves something):**
- The client sends `Idempotency-Key: <uuid>` (IETF draft `draft-ietf-httpapi-idempotency-key-header`,
  same idea as Stripe). The client generates one key per user intent, not per attempt.
- Store `(scope, key)` as a unique key, where scope is the user or tenant, with a hash of the
  request body, a status (`processing` / `done`) and the saved response.
- Claim the key atomically before doing the work: `INSERT ... ON CONFLICT DO NOTHING`, then check
  whether your row was inserted. Never "SELECT, then INSERT if missing"; two concurrent requests
  both see nothing.
- Same key, same body, done: return the saved response. Same key, still processing: 409.
  Same key, different body: 422. Missing key on an endpoint that requires it: 400.
- Keep keys at least 24 hours (Stripe's window); longer for slow clients.
- Do the business write and the "done + response" update in the same transaction or D1 batch,
  so a crash cannot leave the effect without the record.

**Natural keys are often simpler:** a webhook's event ID, a queue message ID, an order number, or
`(payroll_period, employee)` with a unique constraint. Insert with the unique constraint; a
duplicate fails or is ignored. Prefer this when such an ID exists.

**Queues and workflow steps** are at-least-once (Cloudflare Queues and Workflows say so in their
docs). Every consumer and step must be safe to run twice: use the message ID as a unique key or
make the write naturally idempotent (`SET status = 'paid' WHERE id = ? AND status = 'pending'`).

## 2. Atomic updates and locking

**Why:** "read the value, check it in code, write the new value" loses when two requests do it at
the same time; both read 1 item in stock and both sell it.

Pick the simplest option that keeps the rule in one atomic step:

1. **Conditional update (default).** Put the rule in the `WHERE` and check the affected-row count:
   ```sql
   UPDATE products SET stock = stock - :qty WHERE id = :id AND stock >= :qty;
   -- 0 rows changed => out of stock, reject
   ```
   Works in PostgreSQL, MySQL, SQLite and D1 (`result.meta.changes`).
2. **Optimistic locking.** Add a `version` column; `UPDATE ... SET ..., version = version + 1
   WHERE id = ? AND version = ?`. 0 rows means someone else changed it: reload and retry or tell
   the user. Good for forms edited by people, where conflicts are rare.
3. **Pessimistic locking (PostgreSQL/MySQL).** `SELECT ... FOR UPDATE` inside a transaction when
   the decision needs several reads. Lock rows in a consistent order to avoid deadlocks, and keep
   the transaction short (no external API calls inside it).
4. **Single writer.** On Cloudflare, a Durable Object per entity (one per wallet or product)
   processes requests one at a time and its storage is transactional, so read-check-write inside
   it is safe. Use it for hot entities or rules that span several rows. Careful: awaiting an
   external `fetch()` inside the object lets other requests interleave; do the check and the
   write without awaiting anything external between them.

**Cloudflare D1:** D1 rejects `BEGIN TRANSACTION`; `batch()` is the atomic unit (all statements
commit or none). With Drizzle on D1, use `db.batch([...])`, never `db.transaction()`. A batch
cannot branch on an earlier statement's result in your code, so either put the guard in every
statement's `WHERE`, or use a Durable Object when the logic needs branching. Verify the guard
with a concurrency test against local D1.

## 3. Ledger for money

**Why:** a single `balance` column that gets overwritten cannot answer "where did this money come
from?", and a bug silently destroys history. Bank statements work as an append-only journal.

- Table `ledger_entries(id, account_id, amount, type, reference, idempotency_key UNIQUE,
  created_at)`; amounts in integer minor units (sen/cents), never floats.
- Never `UPDATE` or `DELETE` a ledger row. A correction is a new reversing entry.
- Keep a cached `balance` on the account for fast reads, updated **in the same transaction or
  batch** as the entry, with the guard from §2 (`WHERE balance + :amount >= 0`).
- A reconciliation check (test or scheduled job): `SUM(amount)` per account equals `balance`.
- Every entry references what caused it (order ID, payroll period, webhook event ID).

**Full event sourcing** (the event log is the source of truth and state is rebuilt from it) is a
bigger commitment: projections, replays, event versioning. Use it only when replay, temporal
queries ("state on date X") or several projections are real requirements. The ledger above is
already an event log for money and is enough for most apps.

## 4. Transactional outbox

**Why:** "save the order, then send the email" fails in two ways: the save succeeds and the
process dies before sending (email lost), or the email goes out and the save rolls back (email
about an order that does not exist).

- In the same transaction or D1 batch as the business change, insert a row into `outbox(id,
  topic, payload, status, attempts, next_attempt_at, created_at)`.
- A relay picks pending rows, sends them, and marks them sent. Delivery is at-least-once, so the
  receiver deduplicates by the outbox `id`.
- PostgreSQL/MySQL: a worker loop with `SELECT ... FOR UPDATE SKIP LOCKED LIMIT n` so several
  workers do not take the same row.
- Cloudflare: a Cron Trigger or a Queue producer reads pending outbox rows from D1 and sends them
  to a Queue or the email API; or, inside a Durable Object, write the row and set an alarm.
- `ctx.waitUntil(sendEmail())` alone is **not** an outbox: if the send fails, nothing retries it.
  It is acceptable only when losing the message is acceptable (a "new contact message" notice
  when the message itself is stored).
- Retry with backoff; after N attempts move the row to `failed` and alert.

## 5. Read-heavy data

In this order, stop at the first that is enough:
1. Indexes for the actual queries (check the query plan).
2. A summary table or materialized view updated in the same transaction, or by the outbox.
3. Read replicas: D1 read replication through the Sessions API (`env.DB.withSession(...)`,
   carry the bookmark for read-your-writes); PostgreSQL replicas.
4. Caching (`resilience.md` §4).
5. Full CQRS with separate write and read stores, synced by events. Only with the evidence listed
   in SKILL.md Step 2.

Separating "query functions" from "command functions" in code is cheap and always fine; that is
not the expensive kind of CQRS.

## 6. Partitioning and sharding

- PostgreSQL native partitioning (by range of time, or by list of tenants) helps when a table is
  larger than the server's RAM, or when old data is dropped by period (dropping a partition is
  much cheaper than a bulk `DELETE`). Poorly chosen partitions make queries slower; measure.
- Sharding across databases is a last resort. On Cloudflare, a natural shard is one D1 database
  per tenant, or one Durable Object per entity; decide this early only if tenants are large or
  must be isolated for contracts.
- Before either: indexes, archiving old rows, and query fixes.
