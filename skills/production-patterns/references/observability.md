# Observability

## Contents
1. Baseline for every production service
2. Distributed tracing
3. SLI, SLO and error budgets

## 1. Baseline for every production service

**Why:** when a user reports "it failed", you need to find that one request in seconds.

- Structured logs (JSON): `level`, `msg`, `request_id`, `route`, `status`, `duration_ms`,
  `tenant_id`/`user_id` (IDs, never names or personal data), `error` with stack.
- A request ID per request: take `cf-ray` or an incoming `x-request-id`, else generate one;
  return it in a response header and include it in every log line and outbound call.
- Log decisions that matter: payment state changes, permission denials, breaker state changes,
  retries exhausted, outbox rows moved to failed.
- Never log secrets, tokens, passwords, full card or bank numbers, national ID numbers or salary
  values.
- Error tracking with alerts (Sentry or similar) for unhandled errors.
- A health endpoint for services on a VPS (`/healthz`: process up and DB reachable).
- Cloudflare Workers: enable Workers Logs with `observability.enabled = true` in Wrangler config.
  VPS: log to stdout and read with `journalctl -u <unit>`.

## 2. Distributed tracing

Off by default (SKILL.md Step 2): use it when a request crosses two or more of your services,
queues or workers and you cannot find where time goes.
- Use OpenTelemetry so you are not tied to one vendor; propagate the `traceparent` header on
  outbound calls and through queue messages.
- Cloudflare Workers: built-in traces, and OpenTelemetry export to a provider (Grafana Cloud,
  Honeycomb, Axiom, Sentry) via `observability.traces.destinations` in Wrangler config. Export to
  third parties needs the Workers Paid plan; set `head_sampling_rate` to control volume.
- VPS: the OpenTelemetry SDK for your language, exporting OTLP to the chosen backend.
- Sample: keep every error trace, a percentage of successful ones.

## 3. SLI, SLO and error budgets

Off by default: for services with paying customers or an uptime promise (Google SRE book).
- **SLI:** a measured ratio, such as the share of requests that succeed, or the share served
  under 300 ms.
- **SLO:** the target for an SLI over a window, such as 99.9% successful requests over 28 days.
  Pick it from what users need and what the service achieves today, not 100%.
- **Error budget:** 100% minus the SLO (99.9% of 3 million requests allows 3,000 failures). While
  budget remains, ship; when it is spent, prioritize reliability work over features.
- Alert on burn rate (the budget being spent too fast), not on every single error.
- Start with one or two SLIs per user-facing service: availability and latency.
- An SLA is a contract with consequences; set it looser than the SLO.
