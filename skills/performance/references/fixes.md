# Fixes, in payoff order

Each fix still goes through SKILL.md step 4: one change, re-measure, keep or revert.

## 1. Distance

| Problem | Fix |
|---|---|
| D1 database outside the users' region | D1 cannot move. Create a new database with `wrangler d1 create <name> --location <hint>` (hints: `apac`, `oc`, `weur`, `eeur`, `wnam`, `enam`), then migrate the data and switch the binding. This moves real data: plan it, back it up (`wrangler d1 export`) and ask the owner before you run it. |
| Read-heavy D1 app with users in several regions | Turn on read replication (database Settings, or the API with `read_replication.mode = "auto"`). Then use the Sessions API for every request: `const session = env.DB.withSession(request.headers.get("x-d1-bookmark") ?? "first-unconstrained")`, send back `session.getBookmark()` in an `x-d1-bookmark` header, and use `"first-primary"` where a read must see the latest write. Without the Sessions API, every query still goes to the primary. |
| Worker making several sequential calls to one far backend | First cut the calls (section 2). Then set placement in the Wrangler config: `"placement": { "mode": "smart" }` for several or unknown backends, `"placement": { "region": "aws:ap-southeast-1" }` for a known cloud region, or `"placement": { "host": "db.example.com:5432" }` for a database host. Placement affects only `fetch` handlers. Smart Placement needs steady traffic and up to 15 minutes to decide. Compare deployed request duration before and after. |
| Postgres or MySQL reached from Workers | Use Hyperdrive. It keeps connections warm near the database and can cache frequent read queries. Combine it with a placement hint for the database's region. |
| Server far from the users | Run it in the users' region (for Indonesia: Singapore `ap-southeast-1`, or Jakarta `ap-southeast-3`), with the database next to it. |
| Public, cacheable GET responses or files | Cache at the edge: `Cache-Control: public, s-maxage=<seconds>` on the response, or the Workers Cache API (`caches.default`). Use static assets for files. Never cache per-user or must-be-fresh data publicly. |

## 2. Round trips

| Problem | Fix |
|---|---|
| A screen fetches A, then B, then C (waterfall) | Fetch them in parallel (`Promise.all`), or give the screen one loader or endpoint that returns all it needs. TanStack Router loaders run in parallel per route; use them instead of fetching in effects. |
| Several D1 statements per request | One `env.DB.batch([...])` call: one round trip, run as one transaction. In Drizzle, use `db.batch([...])`. |
| N+1 queries (one query per row in a loop) | One query with a join, or `WHERE id IN (...)`, then group in code. |
| Calls to other APIs one after another | Run independent calls in parallel. Give each a timeout (`AbortSignal.timeout(ms)`). Cache the results that may be stale (`production-patterns`, resilience section). |
| A new connection per request (server apps) | One pool per process, sized so `instances × pool size` stays under the database limit. Use HTTP keep-alive for outbound calls. |
| Slow work inside the request (emails, webhooks to others, image processing, logging to a third party) | Move it out of the response path: `ctx.waitUntil()` for short fire-and-forget work, a Queue or Workflow for anything that must not be lost. |

## 3. Database work

- **Missing index**: add an index for the query's shape (equality columns first, then the range or sort column), then confirm the plan changed (`SEARCH ... USING INDEX` in SQLite, `Index Scan` in Postgres). An index that did not change the plan gets reverted: every index slows writes.
- **Unbounded lists**: paginate with a limit and a stable order. Prefer keyset pagination (`WHERE (created_at, id) < (?, ?)`) over a big `OFFSET`.
- **`SELECT *` on wide tables**: select only the columns the screen shows.
- **Counting or summing big tables on every request**: keep a summary row updated in the same batch as the write, or cache the result with an invalidation rule.
- **D1 limits**: queries over large tables without an index are slow and bill per row read. `meta.rows_read` shows it.

## 4. Bytes

- Return only the fields the client uses, and paginate.
- Compression: Cloudflare compresses responses at the edge. On your own server, use `tower-http` `CompressionLayer` (Rust), Hono `compress()` outside Workers, or nginx `gzip`/`brotli`.
- Images, fonts and JavaScript bundles: `web-perf`.

## 5. CPU

- Fix the hot function the profile shows: a better algorithm or data structure (a map instead of repeated `find`), fewer allocations, no work repeated per item, no regex backtracking on user input.
- JSON: do not parse and re-serialize large payloads you only pass through. Stream them (`response.body`).
- Still CPU-bound after that, and the code is a self-contained hot path: port that path to Rust (`rust-anything`). In a Worker, port it as a small Wasm module; on a server, as a Rust service or a native module.

## 6. Startup

- **Workers**: keep the bundle small. Run `bunx wrangler deploy --dry-run --outdir dist` and check the size. Remove heavy dependencies, and move work out of module scope into the handler (or cache it lazily).
- **Server apps**: build in release mode, warm the pool at boot, and keep the process running (systemd), not one process per request.
- **Rust**: in `[profile.release]`, set `lto = true` and `codegen-units = 1`. Strip symbols for size-sensitive Wasm.
