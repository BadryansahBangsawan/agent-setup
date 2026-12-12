# Junk files, junk folders, branches and worktrees

Read-only commands first; removal follows SKILL.md sections 0 and 6. Run everything from the repository root.

## 1. Untracked and ignored files

```sh
git status --porcelain --ignored --untracked-files=all | grep -E '^(\?\?|!!)' | grep -v node_modules/ | head -200
```

`??` is untracked, `!!` is ignored. Size a folder with `du -sh <path>`. Ignored build output and caches (`node_modules`, `dist`, `.next`, `.turbo`, `coverage`, `target`, `__pycache__`, `.pytest_cache`) are junk when the project is finished or space matters; they come back with an install or a build.

## 2. Agent leftovers (remove without asking once proven untracked and unused)

- Screenshots and recordings: `*.png`, `*.jpg`, `*.webp`, `*.webm`, `*.gif` at the repo root or in `screenshots/`, `.playwright-cli/`, `test-results/`, `playwright-report/`, `.screenshots/`, with names like `screenshot*`, `shot*`, `capture*`, `page-*`, `after*`, `before*`.
- Scratch files: untracked `scratch*`, `tmp*`, `temp*`, `test-*.{mjs,js,ts,py,sh}`, `debug*.{js,ts,py}`, `probe*`, `*.scratch.*`.
- Logs and dumps: `*.log`, `nohup.out`, `npm-debug.log*`, `*.heapsnapshot`, `*.cpuprofile`, `core`.
- Backups and merge debris: `*.bak`, `*.orig`, `*.rej`, `*~`, `*.swp`, `*.tmp`, `*.old`, `* copy.*`, `*(1).*`.
- Briefs and result files from finished subagent work (`.briefs/`, `*-result.md`) and `.worktrees/<name>` whose branch is merged.
- OS files: `.DS_Store`, `Thumbs.db` (add them to `.gitignore` if they keep coming back).

An untracked file that looks like real work (source code, a document, a design file) is not a leftover: it goes to "Ragu" unless you made it in this session.

## 3. Tracked junk

```sh
# Build output or dependencies committed by mistake
git ls-files | grep -E '(^|/)(dist|build|out|\.next|coverage|node_modules|__pycache__|target)/' | head
# The 20 biggest tracked files
git ls-files -z | xargs -0 du -k 2>/dev/null | sort -rn | head -20
# Byte-identical tracked files (keep one, point the others at it)
git ls-files -z | xargs -0 shasum 2>/dev/null | awk '{h=$1; sub(/^[0-9a-f]+  /, ""); n[h]++; f[h]=f[h] "\n  " $0} END {for (h in n) if (n[h] > 1) print h f[h]}'
# Two lockfiles for one package manager
ls package-lock.json yarn.lock pnpm-lock.yaml bun.lock bun.lockb 2>/dev/null
```

- Committed build output: `git rm -r --cached <dir>` and add it to `.gitignore`, in one commit; check the deploy does not read it from git first (some static sites deploy a committed `dist/`).
- Two lockfiles: keep the one matching `packageManager` in `package.json` (or the deploy config), remove the other.
- Big binaries: report them; removing them from history is a history rewrite and needs the owner.
- Docs, specs and examples for features that no longer exist: fix or remove them in the docs commit (section 7), not silently.

## 4. Empty folders

```sh
find . -type d -empty -not -path './.git/*' -not -path '*/node_modules/*' -not -path './.worktrees/*'
```

Git does not track empty folders, so these are local only: remove them as untracked junk. A folder holding only `.gitkeep` is intentional: keep it.

## 5. Branches, worktrees and pull requests

```sh
git fetch --prune
DEFAULT=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#origin/##'); DEFAULT=${DEFAULT:-main}
git branch --merged "$DEFAULT" | grep -vE "^\*|^\s*$DEFAULT$"       # local branches already merged
git branch -r --merged "origin/$DEFAULT" | grep -v "origin/$DEFAULT"  # remote branches already merged
git worktree list                                                     # worktrees and their branches
gh pr list --author @me --state open                                  # your open PRs
```

- Merged local branches: `git branch -d <name>`. Never `-D`: an unmerged branch is someone's work.
- Before removing a worktree or its branch, check that no agent session works in it (`omp-spawn --status`, the Herdr panes, `ps` for processes whose working folder is inside it). Then `git worktree remove <path>` and `git worktree prune`.
- Remote branches: delete (`git push origin --delete <name>`) only branches you created that are merged; others go to the owner.
- Stale PRs you opened: close them with a one-line reason only when the work is merged elsewhere or abandoned by the owner.
