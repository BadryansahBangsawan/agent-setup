# Security patterns beyond login

## Contents
1. Zero trust in practice
2. Object-level authorization (RBAC, ABAC, policy engines)
3. Multi-tenancy
4. Encryption of sensitive data
5. mTLS

Load the `security-audit` skill too for a security review.

## 1. Zero trust in practice

**Why:** "it is only called from our own server" is how internal endpoints get exposed. NIST SP
800-207: no trust is granted for network location or ownership; every request to a resource is
authenticated and authorized.

- Every endpoint authenticates the caller, including admin, cron, internal and debug routes.
  No "secret URL" endpoints.
- Service-to-service: Cloudflare service bindings (not reachable from the internet), or a signed
  short-lived token or HMAC on the request, checked on every call.
- Webhooks: verify the provider's signature on the raw body and reject old timestamps; then
  deduplicate by event ID (`data.md` §1).
- Admin panels: put them behind Cloudflare Access (or equivalent SSO) in addition to app auth.
- Least privilege: API tokens and DB users get only the permissions the code uses; separate
  read-only credentials for reporting.
- Secrets live in the platform's secret store (Wrangler secrets / Secrets Store, systemd
  `EnvironmentFile` with `chmod 600`), never in the repo, logs or error messages.

## 2. Object-level authorization

**Why:** broken access control is OWASP's top web risk. Checking only "is logged in" or "is
admin" lets a user change an ID in the URL and read someone else's record.

- **Deny by default.** A route without an explicit rule refuses.
- **One policy module.** `can(actor, action, resource)` in one place, called by every route and
  job. Do not scatter `if (user.role === ...)` across handlers.
- **Scope the query, not just the response.** Fetch with the constraint
  (`WHERE id = ? AND branch_id = ANY(:allowedBranches)`), so a forbidden record is never loaded.
  Return 404 for records outside the actor's scope, so IDs cannot be probed.
- **The scope comes from the session, never from the request.** Branch, tenant and role are read
  from the authenticated session or the DB, never from a body field, query param or header the
  client controls.
- **RBAC vs ABAC:** roles decide which actions exist for a person ("branch admin may edit
  employees"); attributes decide which records ("only employees whose `branch_id` is in the
  admin's branches", "only while the payroll period is open"). Most apps need roles plus a few
  attribute checks inside `can()`. Better Auth's organization plugin (`createAccessControl`,
  `hasPermission`) covers roles per organization.
- **Policy engines** (OPA/Rego, Cedar, OpenFGA) only when policies must change without a deploy
  or many services share them (SKILL.md Step 2).
- **Audit log** for sensitive changes (salary, permissions, payouts): who, what, before, after,
  when. Append-only.
- Test every route with an actor from outside the scope: list, read, update, delete, export.

## 3. Multi-tenancy

**Why:** one missing `WHERE tenant_id = ?` leaks another customer's data, and that is usually the
end of a SaaS.

Choose the isolation model first:

| Model | Isolation | Use when |
|---|---|---|
| Shared tables with `tenant_id` (default) | Logical, enforced by code and optionally the DB | Many small tenants |
| Schema or database per tenant (D1 makes many databases cheap) | Strong | Few large tenants, contracts that demand isolation, per-tenant restore |

Rules for the shared model:
- `tenant_id` is `NOT NULL` on every tenant-owned table, part of every unique index
  (`UNIQUE (tenant_id, email)`) and the leading column of the main indexes.
- All tenant queries go through one data-access layer that adds the tenant filter from the
  session. Raw queries that bypass it are a review finding.
- PostgreSQL: add Row-Level Security as a second wall. `ENABLE` and `FORCE ROW LEVEL SECURITY`,
  connect as a role that does not own the tables, and set the tenant per transaction with
  `SET LOCAL app.tenant_id = ...` (transaction-local, so pooled connections do not leak it). A
  policy like `USING (tenant_id = current_setting('app.tenant_id', true)::uuid)` returns no rows
  when the setting is missing.
- D1/SQLite has no RLS: enforce in the data-access layer and test it.
- Background jobs, queue messages, cache keys, file paths (`r2://bucket/<tenant>/...`), search
  indexes and logs all carry the tenant.
- Tests: tenant A cannot list, read, update or delete tenant B's records, including through
  exports and background jobs.

## 4. Encryption of sensitive data

**Why:** backups, logs, DB dumps and support tools leak. Disk-level encryption from the provider
does not protect against anyone who can query the DB.

- **In transit:** HTTPS everywhere, including to the database (TLS on DB connections outside a
  private network). Cloudflare Tunnel already encrypts tunnel traffic.
- **At rest, field level:** encrypt columns like national ID numbers, bank accounts, salaries and
  third-party tokens in the application with AES-256-GCM (Web Crypto `crypto.subtle` in Workers
  and Bun; `crypto/aes` + `cipher.NewGCM` in Go). Use a random 96-bit IV per value and store
  `key_version:iv:ciphertext`.
- **Envelope encryption** when there is a KMS or many records: a data key (DEK) encrypts the
  value; a key-encryption key (KEK) held in the KMS or secret store encrypts the DEK; store the
  wrapped DEK next to the data. Rotating the KEK re-wraps DEKs without re-encrypting all data.
- Keys never live in the same database as the data, nor in the repo.
- Searching an encrypted field: store an HMAC "blind index" of the normalized value in a separate
  column and search on that.
- **Passwords are hashed, not encrypted:** Argon2id or bcrypt, or leave it to the auth library.
- Never log the plaintext; mask it in UIs (`****1234`) unless the user needs the full value.
- Decide who may decrypt (which roles, which routes) and record decryptions of the most
  sensitive fields in the audit log.

## 5. mTLS

Off by default (SKILL.md Step 2). When an origin or partner requires a client certificate:
- Cloudflare Workers: upload the certificate with `wrangler mtls-certificate upload` and use the
  `mtls_certificates` binding's `fetch()` for those calls.
- To make sure only Cloudflare reaches your origin, use Authenticated Origin Pulls or a
  Cloudflare Tunnel instead of a public origin IP.
