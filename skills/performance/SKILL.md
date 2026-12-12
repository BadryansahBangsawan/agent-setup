---
name: performance
description: Makes any app, website, API or service measurably faster, and picks the fastest proven option at every layer. Measures first (p50/p95 latency, server time, database time, CPU profiles), finds where the time goes in the order that pays most (distance between users, code and data; round trips; database work; bytes; CPU; then language and runtime), fixes one thing at a time and keeps only changes that beat the noise. Holds the evidence-based stack choice (Rust with axum for standalone APIs and heavy services, TypeScript on Cloudflare Workers for websites and edge APIs, Rust compiled to Wasm for proven CPU hot paths), placement and database rules (D1 location and read replicas, Hyperdrive, Smart Placement), caching, payload and connection rules, and load-test commands. Use it whenever the owner wants something faster or lighter: "lemot", "lambat", "lelet", "biar kencang", "latency", "optimasi", "API lambat", "p95", "load test", "pakai Rust aja", "stack paling kencang", a performance review, or choosing a language, runtime, database or region for speed, even when only one endpoint or screen is named.
---

# Performance

Latency is three things, and they pay off in this order:

1. **Distance**: how far apart the user, the code and the data are. One network round trip from Indonesia costs about 55-70 ms to Jakarta or Singapore and over 300 ms to US East.
2. **Round trips**: how many times one request waits on the network (client to server, server to database, server to other APIs).
3. **Work**: database scans, CPU, bytes sent.

The language comes last. In TechEmpower Round 23, the average latency of a JSON response at full load was 0.18 ms for Rust axum and 0.82 ms for Hono on Node. One extra round trip to the wrong region costs a hundred times more. The evidence for these numbers is in `references/stack.md`.

## 0. Ground rules

- **Measure before and after**, with the same command under the same conditions. Repeat the measurement (at least 3 runs, or 200+ requests) and compare p50 and p95, plus p99 under heavy traffic. Never compare averages or single samples.
- **One change at a time.** Keep a change only when it beats the run-to-run spread and the tests stay green. A neutral change gets reverted: it adds code and buys nothing.
- **Speed never costs correctness.** Never cache balances, stock at checkout, permissions or anything else `production-patterns` says must be fresh. Never drop a validation or an `await` to win time.
- **Load tests run against local, preview or staging.** Production and third-party APIs only get light, read-only probes (the curl loop in `references/measure.md`) unless the owner says otherwise. A load test can take a live business down or burn a paid quota.
- **Log every attempt**, kept or reverted, with its numbers, in the PR description (or `docs/perf.md` if the project keeps one). That way nobody retries an idea that already failed.
- **Did it get slow after a change?** That is a regression. Load `diagnosing-bugs` first to find the change, then come back here.

## 1. Baseline

Write down where the user, the compute and the data are (region of the server, D1 location, database host). Then measure the surface. Commands are in `references/measure.md`.

| Surface | What to measure | How |
|---|---|---|
| API endpoint, from the user's side | Connect, TLS, TTFB and total time, p50/p95 | Curl loop (production), `oha` (local or staging) |
| Server time inside a request | Time per step: handler, each query, each outside call | `Server-Timing` header, Workers Logs and traces, `wrangler tail` |
| Database | Slowest queries by total time, rows read per query | D1: `meta.duration` and `meta.rows_read`, `wrangler d1 insights`. Postgres: `pg_stat_statements`, `EXPLAIN (ANALYZE, BUFFERS)` |
| CPU | Hot functions | Workers: `workers-profiling`. Bun: `--cpu-prof-md`. Node: `--cpu-prof`. Rust: `samply`. Go: `pprof`. Python: `py-spy` |
| Website | LCP, INP, CLS, JavaScript size | `web-perf` |
| Android | Startup, jank, ANRs, app size | `jetpack-compose-performance`, `anr-audit-and-fix`, `r8-analyzer` |

## 2. Find where the time goes

Work down this list and stop at the first item that explains most of the time. Fixes for each platform are in `references/fixes.md`.

1. **Distance.**
   - Is any piece far from the users? Look for a D1 database outside the users' region, a server or database in the US or Europe, or a Worker making many calls to a far-away backend.
   - Fixes: move the data near the users, add read replicas, use Hyperdrive, use placement, or cache at the edge.
2. **Round trips.**
   - Look for client waterfalls (one fetch waiting for another), several sequential queries or N+1 queries per request, outside API calls made one after another, and new connections opened per request.
   - Fixes: one request per screen, `batch()` and joins, parallel calls, and connection pools with keep-alive.
3. **Database work.**
   - Look for full scans (`SCAN` in the query plan, or `rows_read` far above the rows returned), missing indexes, unbounded lists, and `SELECT *`.
4. **Bytes.**
   - Look for large JSON responses, missing compression, images, and JavaScript bundles (`web-perf`).
5. **CPU.**
   - Profile first. Fix the hot function (algorithm, allocations, serialization) before you change the runtime.
6. **Startup.**
   - Look at Worker bundle size, heavy work at module load, and cold starts on a server.

## 3. Choose the fastest proven option

Use this table when you build something new, or when step 2 proves that the runtime itself is the bottleneck. A project's own rulebook wins where it names a stack.

| Building | Choose | Why (details in `references/stack.md`) |
|---|---|---|
| Website, or an API that serves it | TypeScript on Cloudflare Workers: TanStack Start, plus Hono for a separate API, with D1 created in the users' region | It runs in the data centre nearest each user, so there is no server region to get wrong. |
| Standalone API, gateway, realtime or heavy service on a server | Rust: axum + tokio, tokio-postgres with deadpool-postgres (or sqlx when compile-time checked queries matter more), tower-http for compression and timeouts, a release build with LTO; the database on the same server or in the same region (Hyperdrive is for Workers only) | Fastest realistic framework in TechEmpower R23 Fortunes and JSON. No garbage-collector pauses, so tail latency stays flat. |
| A CPU hot path inside a Workers app (image or PDF work, parsing, crypto, heavy maths), proven by a profile | Rust compiled to Wasm and called from the TypeScript Worker; port it with `rust-anything` | Native speed for the hot loop. Keep the Wasm small, because Cloudflare documents that binary size drives startup time. |
| TypeScript that runs outside Workers (bots, scripts, light services) | Bun | Same TypeScript as the rest of the stack; Bun's built-in server did 2.10 M req/s in R23 JSON against 1.15 M for Node's. |
| Android, Android + iOS, desktop | Kotlin + Jetpack Compose, Compose Multiplatform, Tauri v2 | Native rendering; Tauri ships a Rust core instead of a bundled browser. |
| A library or layer not listed | Compare two or three proven options on published benchmarks and size, and take the fastest | Say in one line what you chose and why, with sources. |

Existing projects keep their stack unless the owner asks to migrate. Propose a port to Rust only when a profile shows the time is CPU in that code. Rewriting an API in Rust does not fix a far region, a missing index or an N+1 query: measure first.

## 4. Fix, re-measure, keep or revert

For each fix, in payoff order:

1. Make the one change.
2. Run the project's checks and tests.
3. Re-measure exactly as in step 1.
4. Better than the spread and tests green: commit, with the before and after numbers in the commit body. Otherwise revert it and log it as tried.

When a fix needs data moved, a new database, a region change or a paid product (a new D1 database in APAC with a data migration, Hyperdrive, a bigger server), prepare it and ask the owner first. These touch real data or money.

## 5. Guard

- Leave the measurement in place: keep the `Server-Timing` header or the trace spans, and keep Workers `observability` enabled.
- For pages, keep the budget from `web-perf`.
- Add a CI budget (bundle size, Lighthouse CI) only when the project has CI and the check is stable.

## 6. Report

Lead with a table:

| Metric | Before | After | How it was measured |
|---|---|---|---|

Then list the changes you kept, the attempts you reverted (with their numbers), and what is still open, such as a data move that needs the owner's approval.
