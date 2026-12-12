# Evidence for the stack choice

Numbers checked on 2026-12-13. When you cite them to the owner, give the source.

## Distance beats language

TCP connect time is about one round trip. It was measured 2026-12-13 from a laptop in eastern Indonesia, as the median of 5 runs of `curl -w '%{time_connect}' https://ec2.<region>.amazonaws.com/ping`:

| Region | One round trip |
|---|---|
| AWS ap-southeast-3 (Jakarta) | 56 ms |
| AWS ap-southeast-1 (Singapore) | 70 ms |
| AWS eu-central-1 (Frankfurt) | 222 ms |
| AWS us-east-1 (Virginia) | 322 ms |

A request that makes 3 sequential database calls from a Worker in Jakarta to a database in Virginia waits about 1 second on the network alone. No language fixes that. Move the data, batch the calls or move the code (Cloudflare placement).

## Framework speed: TechEmpower Round 23

Source: official data, <https://www.techempower.com/benchmarks/> (round 23, published 2025; raw JSON at `https://www.techempower.com/benchmarks/results/round23/ph.json`). These are "realistic" implementations only. Throughput is the best run; latency is the average at the highest concurrency.

JSON serialization (no database):

| Framework | Language | Requests/s | Avg latency |
|---|---|---|---|
| axum | Rust | 2,709,795 | 0.18 ms |
| aspnetcore | C# | 2,546,481 | 0.19 ms |
| bun | TypeScript | 2,097,129 | 0.31 ms |
| elysia | TypeScript (Bun) | 1,837,294 | 0.41 ms |
| nodejs | JavaScript | 1,147,305 | 0.45 ms |
| fiber | Go | 542,699 | 1.71 ms |
| fastify | JavaScript | 844,960 | 0.61 ms |
| hono | JavaScript (Node) | 740,291 | 0.82 ms |
| express | JavaScript | 224,163 | 2.47 ms |

The fastest realistic entry per language in JSON was may-minihttp (Rust) at 3.10 M req/s, just (a custom JavaScript runtime) at 2.87 M, atreugo-prefork (Go, fasthttp) at 2.52 M and bun (TypeScript) at 2.10 M. These are specialised servers; the table above lists the frameworks people build apps with.

Fortunes (database query, HTML template), Postgres unless noted:

| Framework | Language | Requests/s |
|---|---|---|
| axum-pg (tokio-postgres, one pipelined connection per thread) | Rust | 1,114,266 |
| aspnetcore | C# | 741,878 |
| fiber | Go | 385,513 |
| elysia-postgres | TypeScript (Bun) | 284,991 |
| fastify-postgres | JavaScript | 265,827 |
| hono-postgres | JavaScript (Node) | 236,108 |
| express-postgres | JavaScript | 78,136 |
| axum-pg-pool (tokio-postgres + deadpool) | Rust | 67,449 |
| axum-sqlx | Rust | 38,712 |

What this shows:

- **Rust has the highest ceiling.** Its realistic framework (axum) leads both tests. The top Rust entry overall (may-minihttp) also leads every language in Fortunes, at 1.33 M req/s against 0.96 M for the best Go entry.
- **The data layer matters as much as the language.** The same axum framework gets 1.11 M, 67 k or 39 k req/s depending on how it talks to Postgres. The top number uses benchmark tricks (pipelining, one connection per thread). A normal pooled app lands near the pooled numbers. Measure the database path before you credit or blame the language.
- **Framework overhead is below 3 ms per request even for Express.** It matters for throughput (fewer servers, less CPU) and for tail latency under load. It barely matters for a single user's wait compared with distance and round trips.

## Garbage collection and tail latency

Discord moved its Read States service from Go to Rust because Go's garbage collector caused latency spikes every two minutes. The Rust version matched Go's average and removed the spikes. Source: <https://discord.com/blog/why-discord-is-switching-from-go-to-rust> (2020; Go's collector has improved since). This is why Rust is the default here for services where p99 matters: no collector, so no pauses.

## Rust on Cloudflare Workers

Workers run Rust as WebAssembly, through `workers-rs`. Cloudflare's docs warn that unoptimized Rust Wasm binaries can exceed the Worker size limit or start slowly, and that a larger Worker takes longer to start. Their template strips the binary and runs `wasm-opt`. Sources: <https://developers.cloudflare.com/workers/languages/rust/>, <https://developers.cloudflare.com/workers/runtime-apis/webassembly/>.

No reliable published benchmark compares a whole Rust Worker with a TypeScript Worker. Hence the rule:

- Keep the Worker in TypeScript.
- Move only a hot path that a profile has proven CPU-bound into a small Wasm module.
- Measure CPU time and startup time before and after the change.

## Rust API building blocks

Versions as used by the TechEmpower axum entry in 2026-12:

- axum 0.8, tokio 1.48, hyper 1.8.
- tokio-postgres 0.7 + deadpool-postgres 0.14; sqlx 0.8.
- `mimalloc` as the allocator.

Release profile:

```toml
[profile.release]
lto = true
codegen-units = 1
```

Add `mimalloc` only when a profile shows allocation time. Use `tower-http` for compression, timeouts and tracing layers.
