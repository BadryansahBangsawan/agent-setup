# Dead code and unused dependency tools

Run the tools for every language in the repo. Each finding is a lead: prove it with SKILL.md section 4 before it goes into a removal batch. Commands checked against each tool's `--help` on 2026-12-13.

## JavaScript and TypeScript

| Command | Finds |
|---|---|
| `bunx knip` | Unused files, exports, types, enum and class members, dependencies, unlisted and unresolved imports, duplicates |
| `bunx knip --production` | The same, counting only shipped code (no tests, no devDependencies): code used only by tests shows up here |
| `bunx knip --reporter json > knip.json` | Machine-readable output for long lists (delete the file afterwards) |
| `bunx knip --include files` / `--exports` / `--dependencies` | One issue group at a time |
| `bunx tsc --noEmit --noUnusedLocals --noUnusedParameters` | Unused locals, imports and parameters, with `file:line` |
| `bunx knip --fix --fix-type exports,types,dependencies` | Removes unused exports and dependencies (section 6 only, after proof; read the diff) |

In a monorepo add `-W <workspace>` to scan one workspace. Use the repo's own runner if it has one (`pnpm dlx knip`, `npx knip`).

False positives to check first:

- Files a framework loads by convention: TanStack Router `src/routes/**`, Next.js `app/` and `pages/`, Astro `src/pages/`, Remotion compositions, Storybook stories. Knip has plugins for most frameworks; if one is missing, add the folder as an `entry` in `knip.json` instead of deleting files.
- Worker entry (`wrangler.jsonc` `main`), Durable Object and Workflow classes exported for bindings, `scheduled`/`queue` handlers.
- Static files referenced from HTML or templates: in a real repo knip reported `public/app.js` as unused while `<script src="/app.js">` in a view loaded it. Always search the basename.
- Config files (`vite.config.*`, `drizzle.config.*`, `tailwind.config.*`, `eslint.config.*`), Drizzle migrations, `*.d.ts` declaration files.
- Scripts run from `package.json`, CI, Dockerfiles or docs; files loaded with `import()` from a variable.
- Exports of a published package (`package.json` `exports`): public API, never removed.
- Unused parameters required by a signature (callbacks, handlers): prefix with `_`, do not remove.

## Python

| Command | Finds |
|---|---|
| `uvx vulture . --min-confidence 80 --exclude .venv,node_modules,build,dist` | Unused functions, classes, variables, unreachable code |
| `ruff check --select F401,F811,F841 .` | Unused imports, redefined names, unused local variables |
| `uvx deptry .` | Unused, missing and transitive dependencies in `pyproject.toml`/`requirements*.txt` |

False positives: framework decorators (FastAPI/Flask routes, Click commands, Celery tasks), pytest fixtures, names in `__all__`, `getattr` or plugin entry points in `pyproject.toml`. Vulture's `--make-whitelist` records confirmed false positives in a whitelist file.

## Go

| Command | Finds |
|---|---|
| `go run golang.org/x/tools/cmd/deadcode@latest ./...` | Functions unreachable from any `main` (add `-test` to count callers in tests) |
| `go run honnef.co/go/tools/cmd/staticcheck@latest -checks U1000 ./...` | Unused functions, types, fields, constants (tests included by default) |
| `go mod tidy && git diff go.mod go.sum` | Unused modules (revert if you only wanted the report) |

`deadcode` needs `main` packages; for a library use staticcheck. Exported identifiers of a library are public API.

## Rust

| Command | Finds |
|---|---|
| `cargo clippy --all-targets --all-features 2>&1 \| grep -E "never used\|unused"` | Dead functions, unused imports and variables (`dead_code`, `unused_*` lints) |
| `cargo machete` (install: `cargo install cargo-machete`) | Unused dependencies in `Cargo.toml` |
| `cargo shear` (install: `cargo install cargo-shear`) | Unused and misplaced dependencies; `--fix` edits `Cargo.toml` |

Items behind a `#[cfg(feature = ...)]` or used only on another target look dead on this one: check with `--all-features` and the project's targets. If the default toolchain is too old, run with `RUSTUP_TOOLCHAIN=stable`.

## Kotlin and Android

| Command | Finds |
|---|---|
| `./gradlew lint` | `UnusedResources`, `UnusedIds`, unused imports (report in `build/reports/lint-results-*.html`) |
| `./gradlew detekt` (when the project has detekt) | `UnusedPrivateMember`, `UnusedImports`, `UnusedParameter` |
| R8 `-printusage build/outputs/usage.txt` in the release ProGuard rules | Code R8 strips from the release build: a strong dead-code signal |

Resources used by name (`getIdentifier`, data binding, deep links, the manifest) look unused to lint. Load `r8-analyzer` before changing keep rules.

## Swift

`periphery scan` (install: `brew install periphery`) finds unused declarations across Xcode or SwiftPM targets. Check `@objc`, `IBAction`/`IBOutlet` and code used from storyboards before removing.

## Things no tool covers well

- **Assets** (`public/`, `assets/`, `src/assets/`): for each file, search its basename across the repo. An app that loads images by name from the database or a CMS makes this unreliable: then they go to "Ragu".
- **Environment variables**: search each name from `.env.example`, `wrangler.jsonc` `vars` and CI secrets. Removing one from the platform (a Cloudflare secret, a CI secret) is a secret change: ask the owner.
- **Routes and endpoints**: an endpoint with no caller in the repo may be called by a mobile app, a webhook provider, an MCP client or another repo. Check those before calling it dead.
- **Database tables and columns**: never drop them as part of a cleanup; list them under "Ragu" with the evidence.
