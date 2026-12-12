# Measuring

Run each measurement at least 3 times, or over 200+ requests, and compare percentiles. Use the same machine, network and data before and after a change.

## Where things run

- **Worker data centre**: `curl -s https://<host>/cdn-cgi/trace | grep colo`. This shows the edge location that served you. The Worker runs there unless placement moved it.
- **D1 location**: open the database in the Cloudflare API (`GET /accounts/{account_id}/d1/database/{database_id}`). Two fields matter:
  - `running_in_region`, for example `APAC` or `ENAM`;
  - `read_replication.mode`, which is `auto` or `disabled`.
- **Server region**: check the provider's console or the project's docs. For a server you can reach, `curl -w '%{time_connect}\n' -so /dev/null https://<host>` gives about one round trip.

## API latency from the user's side

### Production: a light curl loop

This sends 30 sequential requests, read-only, and does not load the server:

```sh
URL='https://example.com/api/items'
for i in $(seq 30); do
  curl -s -o /dev/null -w '%{time_connect} %{time_appconnect} %{time_starttransfer} %{time_total}\n' "$URL"
  sleep 0.2
done | sort -k4 -n | awk '{a[NR]=$0} END {print "p50 connect tls ttfb total:", a[int((NR+1)*0.5)]; print "p95 connect tls ttfb total:", a[int(NR*0.95)]}'
```

Times are in seconds, measured from the start of the request:

- `connect` is about one round trip to the edge or server.
- `tls` is when the TLS handshake finished.
- `ttfb` minus `tls` is roughly one round trip plus server time.
- When `ttfb` is far above `tls`, the time is spent in the server or its database, not the network.

### Local, preview or staging only: `oha`

Install `oha` with `brew install oha` if it is missing.

```sh
oha -n 500 -c 20 --no-tui http://127.0.0.1:8787/api/items      # 500 requests, 20 at a time
oha -z 30s -q 200 --latency-correction --no-tui <url>           # fixed rate of 200 req/s for 30 s
```

Read the `50.00%`, `95.00%` and `99.00%` lines and the success rate. A success rate below 100% means the speed number is not valid: fix the errors first.

## Server time per step

**Hono**, including Hono on Workers:

```ts
import { timing, startTime, endTime } from "hono/timing";
app.use(timing());
// inside a handler
startTime(c, "db");
const rows = await db.select().from(items);
endTime(c, "db");
```

**Other Workers or TanStack Start handlers**: time each `await` with `Date.now()` and send a `Server-Timing: db;dur=12, api;dur=40` header yourself.

Read the header with `curl -sI <url> | grep -i server-timing`. Keep metric names generic (`db`, `api`); do not put query text or IDs in them.

On deployed Workers, `Date.now()` and `performance.now()` only advance after I/O, because of Cloudflare's Spectre mitigation. That means:

- They measure database, KV and fetch calls correctly.
- Pure CPU time shows as 0 in production. Profile CPU with `workers-profiling`, or locally with `wrangler dev` (timers advance normally there).

Turn on Workers observability in the Wrangler config:

```jsonc
"observability": {
  "enabled": true,
  "logs": { "enabled": true },
  "traces": { "enabled": true, "head_sampling_rate": 0.01 }
}
```

Then:

- Follow live requests with `bunx wrangler tail <worker> --format pretty`.
- Read the CPU time and wall time per request in the dashboard.

## Database

### D1

- Every query result carries `meta.duration` (SQL time in ms, without network), `meta.rows_read`, `meta.served_by_region` and `meta.served_by_primary`. When `rows_read` is far above the number of rows returned, the query is scanning.
- `bunx wrangler d1 insights <db> --sort-by time --limit 10 --time-period 7d` lists the queries with the most total time. It also sorts by `reads`, `writes` or `count`.
- `bunx wrangler d1 execute <db> --remote --command "EXPLAIN QUERY PLAN SELECT ..."` shows the plan. `SCAN <table>` means no index is used; `SEARCH ... USING INDEX` is good. Run only `EXPLAIN` and `SELECT` against remote.

### Postgres

- Find the queries with the most total time:

  ```sql
  SELECT query, calls, total_exec_time, mean_exec_time, rows
  FROM pg_stat_statements
  ORDER BY total_exec_time DESC
  LIMIT 10;
  ```

  This needs the `pg_stat_statements` extension.
- Read a query plan with `EXPLAIN (ANALYZE, BUFFERS) <query>`. `ANALYZE` really runs the query, so wrap writes in `BEGIN; ... ROLLBACK;`. Look for `Seq Scan` on big tables, row estimates far off the actual rows (run `ANALYZE <table>`), and a `Sort` that spills to disk.

## CPU profiles

| Runtime | Command | Read it with |
|---|---|---|
| Cloudflare Workers (deployed) | Load the `workers-profiling` skill | pprof |
| Bun | `bun --cpu-prof-md app.ts` (`--heap-prof-md` for memory) | The markdown file it writes |
| Node | `node --cpu-prof app.js` | Chrome DevTools, Performance tab: load the `.cpuprofile` |
| Rust | `samply record ./target/release/app` (install: `cargo install --locked samply`) | The browser view it opens |
| Go | `import _ "net/http/pprof"`, then `go tool pprof -top 'http://localhost:6060/debug/pprof/profile?seconds=30'` | The `-top` list, or `-http=:8081` |
| Python | `py-spy record -o profile.svg --pid <pid>` (install: `uvx py-spy` or `pip install py-spy`) | The flame graph SVG |

Profile a release build under realistic load: a debug build or an idle process points at the wrong functions.
