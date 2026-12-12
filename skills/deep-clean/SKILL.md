---
name: deep-clean
description: All-in-one audit and cleanup of a whole codebase. Reviews the whole repo (architecture, security, risky patterns), finds dead code with each language's own tools (knip and tsc for JS/TS, vulture and ruff for Python, deadcode and staticcheck for Go, clippy and cargo-machete for Rust, Android Lint, Periphery for Swift), unused dependencies, junk files and folders (agent screenshots, scratch scripts, logs, backups, empty folders, committed build output, duplicates), and merged branches and worktrees. Then it removes only what is proven unused, in small commits that pass the project's checks. Use it whenever the owner asks for a full audit, a deep or total cleanup, "audit menyeluruh", "hapus dead code", "bersihin repo", "rapihin project", "junk file", "folder sampah", "hapus yang nggak kepake", or wants a project made lean before shipping, even when they name only one part (only dead code, only junk files).
---

# Deep clean

One pass that leaves a repository reviewed, lean and still working. It has two halves that never mix: **find and prove** (read-only), then **remove and verify** (one batch at a time). A tool saying "unused" is a lead, not proof: frameworks load files by convention, code is called by name from strings, configs and CI, and a wrong removal breaks production.

This skill runs inside one repository. Mac-wide junk (caches, `~/Library`, "System Data") belongs to `cleaning-mac`. A UI/UX audit is `app-completeness` (`references/audit.md`); run it only when the owner asks for UI too.

## 0. Ground rules

- **Baseline first.** Before anything changes, run the project's checks (its `check` script, or typecheck, lint, tests and build) and write down what passes. A check that already fails is pre-existing: note it and do not blame it on a removal.
- **Work on a branch** (`git switch -c chore/deep-clean`), or a worktree if other agents use the repo.
- **Uncommitted work that is not yours stays untouched.** If `git status` shows changes you did not make, stop and ask the owner whose they are before scanning for removals.
- **How things are removed:**
  - Tracked files and code: edit or `git rm`, then commit. Git history keeps them.
  - Untracked files and folders (git cannot bring them back): move them to the Trash, never `rm` and never `git clean -f`. When the `cleaning-mac` skill's `~/.omp/agent/skills/cleaning-mac/scripts/trash.py` exists, use it: `python3 -I <that path> <plan>` for a dry run, then `--apply` (it refuses tracked files, `.env`, keys and local databases, and can undo the run). Otherwise use `trash <path>` (macOS) or `gio trash <path>` (Linux).
  - A `[delete-guard]` block in omp or a `trash.py` refusal is final: report the item, do not try another command.
- **Never removed:** `.env*`, `.dev.vars`, keys and certificates, local databases and `.wrangler/state` (dev data), applied database migrations, public API (`package.json` `exports`/`bin`/`main`, a published library's exports, documented endpoints), files a framework loads by convention, branches or worktrees another agent or person may still use (check `git worktree list` and the live agent sessions first).
- **Unsure means "Ragu".** An item without proof goes to the owner in the report, never into a removal batch.

## 1. Inventory

Read the repo's `README`, `CLAUDE.md`/`AGENTS.md` and manifests, and write down in your notes:

- languages and package managers (lockfiles, `packageManager`);
- entry points: `package.json` `main`/`bin`/`exports`/`scripts`, `wrangler.jsonc` `main`, framework route folders (`src/routes/` for TanStack Router, `app/`/`pages/` for Next.js), CLI and worker entry files, `main` packages in Go, Gradle modules, Xcode targets;
- what calls code by name: CI workflows, `scripts`, Dockerfiles, cron or queue configs, `import()` with variables, dependency-injection or plugin registries, reflection;
- the check command and its baseline result (section 0).

## 2. Scan (read-only, run the parts in parallel)

| Part | How | Details |
|---|---|---|
| Dead code | The language's own tools, then a reference search per finding | `references/tools.md` |
| Unused dependencies | knip (JS/TS), deptry (Python), `go mod tidy` diff (Go), cargo-machete or cargo-shear (Rust) | `references/tools.md` |
| Junk files and folders | `git status --porcelain --ignored`, agent leftovers, committed build output, empty folders, duplicates, big files | `references/junk.md` |
| Branches and worktrees | merged local branches, stale worktrees, your own stale PRs | `references/junk.md` §5 |

Run tools without installing anything globally where you can (`bunx`, `uvx`, `go run pkg@latest`). If a tool must be installed (cargo-machete, Periphery), say so in one line and install it with the platform's package manager.

## 3. Review (read-only)

Load and run, each on the whole repository:

- `architecture-review`: oversized modules, silent failures, type-safety gaps, test gaps.
- `security-audit`: a focused review of auth, input handling, secrets and dependencies (not its full report workflow unless the owner asked for a security audit).
- `production-patterns` step 1 against the code: money, stock, retries, webhooks, tenants, permissions or personal data without the pattern they need.
- `code-review`, when a branch or recent work exists: against the merge-base with the default branch.

On a large repo, run these as built-in subagents in parallel (this skill's own method; no extra permission needed), and check their findings as your own work: open every cited `file:line` before you report it.

## 4. Prove every removal candidate

A candidate is proven unused only when all of these hold, and you write the evidence down per item:

1. A tool reports it (knip, tsc, vulture, deadcode, staticcheck, clippy, lint, Periphery), or the junk rules in `references/junk.md` match it.
2. A search finds no other use: `rg -n --hidden -g '!node_modules' -g '!.git' '<name>'`, including string and dynamic uses (route names, `import(`, config files, CI, `scripts`, docs that tell users to run it). For a file, search its path and its basename without extension.
3. It is not an entry point, public API, framework convention file, test fixture, migration, or anything in the "never removed" list.

If a tool flags a file the framework loads by convention, fix the tool's config (`knip.json` entry or plugin) instead of deleting the file. Anything that fails a point, or that you cannot settle, goes to "Ragu".

## 5. Report

Reply to the owner in their chat style, outcome first, then one table per bucket (item, where, size or lines, evidence, action):

- **Hapus aman**: proven unused code, files, dependencies, junk and merged branches.
- **Perbaiki**: review findings, sorted by severity. Bugs that touch money, stock, retries, permissions or personal data are fixed with the pattern `production-patterns` names and a test (`tdd`); the rest are listed.
- **Ragu**: what is missing to prove each one.
- **Jangan disentuh**: what looked unused but is not, and why.

Add the numbers that will show the result: tracked files, lines of code (`git ls-files | xargs wc -l | tail -1`), dependency count, repo size, and for web apps the production bundle size.

If the owner asked only for an audit, stop here. If they asked to clean (or "audit dan bersihin"), go on to section 6 with "Hapus aman" and the fix-now items right away; "Ragu" waits for the owner.

## 6. Remove and fix, one batch at a time

Order: junk files and folders → dead files → unused exports, functions and types → unused dependencies → merged branches and worktrees → fix-now findings.

For each batch:

1. Make the change (for JS/TS, `bunx knip --fix --fix-type exports,types,dependencies` is allowed; add `--allow-remove-files` only for files already proven in section 4; then read the diff).
2. Run the checks from section 0. Green: commit with one logical change per commit (`chore: remove unused files in src/legacy`, `refactor: remove dead exports in lib/date`, `chore(deps): remove unused packages`). Red: revert the batch, move its items to "Ragu" with the error, and go on.
3. Stage only the batch's files (`git add <paths>`, never `git add -A` blindly), and check `git status` afterwards.

Untracked junk goes through the Trash per section 0, as one plan. Merged local branches go with `git branch -d` (never `-D`); remote branches only when you created them or the owner says so; worktrees with `git worktree remove`, then `git worktree prune`.

## 7. Verify, document, ship

- Run the full checks once more; compare with the baseline. For web apps, build and compare the bundle size; click through the main screens if routes or components were removed (`playwright-cli`).
- Recount the numbers from section 5 and show before and after.
- Update the docs the diff made wrong (README commands, setup steps, env vars that no longer exist), per `documentation-and-adrs`.
- Ship as the rulebook says (branch, PR, merge, deploy when solid), then report: what was removed, what was fixed, the before/after numbers, how it was verified, and what is still "Ragu".
