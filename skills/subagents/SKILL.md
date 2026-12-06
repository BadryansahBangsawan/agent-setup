---
name: subagents
description: Decide when a task needs subagents, which agent to use (your own built-in subagents, omp, agy, Codex or another CLI agent), and which omp preset (ask the user when they did not say), and how many to start (one per independent piece). Then brief, watch, check and clean them up. Use this whenever a task is complex, large, or splits into parallel pieces and you are weighing doing it yourself versus delegating; whenever the user asks to "spawn", "start", "open" or "add" agents, sessions, panes, workers or subagents; and whenever you brief, watch, read, review, stop or clean up subagents you started.
---

# Subagents

Follow the steps in order. Do not skip a step. Whenever this file says **ask the user**, ask one
short question in the user's language, list the choices, put your recommendation first, and
wait for the answer. Never guess an answer the user has to give.

## Step 1. Should anyone else do this at all?

Do it yourself, without subagents, when the task is a handful of tool calls, a lookup whose
target you know, or a change in one or two files.

Start subagents only when the user asked for them in this task. Otherwise, when one of the
reasons below holds, say so in one line (which agent, how many, why) and wait for a yes.

Subagents are worth it only when at least one is true:

- the work splits into pieces that can run **at the same time** without touching the same lines;
- answering means reading across many files, and you only need the conclusion;
- it is long, mechanical work whose result a test or script can check;
- you need an independent review that is not anchored on your own reasoning;
- the user asked you to spawn subagents.

If the user asked to spawn but did not say **what the subagents should do**, ask the user for
the task first.

If you are yourself a subagent, do not start more subagents unless your brief says you may.

## Step 2. Which agent?

This step is for work you decide to hand off. When another skill tells you to run sub-agents
as part of its own method (for example `code-review`, `codebase-design`, `security-audit`,
`impeccable`), use your built-in subagents for that without asking, as long as the user asked
for that skill's job. They work for you: check what they write as your own work.

1. **The user named one** ("spawn agy", "pakai omp", "use Codex"): use exactly that one. Go to
   step 3.
2. **The user did not name one**: find out what this machine has. Run:

   ```sh
   for a in omp agy codex claude gemini; do command -v "$a" >/dev/null && echo "$a"; done
   ```

   Also count your own built-in subagents if your harness has them (in Claude Code: the Agent
   tool).
3. **Ask the user** which one to use, listing only what you found. Example:
   "Mau spawn pakai apa? 1) omp (Recommended) 2) agy 3) subagent bawaan Claude".
4. **The agent the user named is not installed**: tell them, and ask which of the installed
   ones to use instead. Do not install anything without asking.
5. **You do not know how to start the agent they named**: run its `--help`; if that does not
   make it clear, ask the user for the exact command.

Keep the answer for the rest of the session. Do not ask again for the next group unless the user
changes it or the task is very different.

## Step 3. omp only: which preset?

Skip this step if the agent is not omp.

1. List the presets:

   ```sh
   python3 -c 'import re,os;p=os.path.expanduser("~/.omp/agent/config.yml");t=open(p).read() if os.path.exists(p) else "";m=re.search(r"^modelPresets:\n((?:[ ]{2,}.*\n|[ \t]*\n)*)",t,re.M);print(" ".join(l.strip().rstrip(":") for l in (m.group(1) if m else "").split("\n") if re.match(r"^  [^ ].*:\s*$",l)) or "NO PRESETS")'
   ```

2. **The user named a preset** ("pakai SUPER-1", "preset hack"): use it, if it is in the list.
   If it is not in the list, tell them and ask again.
3. **The user did not name one**: **ask the user** which preset(s) to use, listing the names
   from step 1. If both `POWER-1` and `POWER-2` exist, recommend them as the default pair.
4. **The list says `NO PRESETS`**: tell the user. Ask whether to start omp with its normal
   model (no preset), or to set up presets first (then help them add `modelPresets` to
   `~/.omp/agent/config.yml`; do not choose models for them).
5. A preset whose name starts with `SUPER` is the heavy one: **at most one SUPER session per
   project folder at a time**. If the user asks for more, start one SUPER and use their other
   chosen preset for the rest, and tell them why.

## Step 4. How many?

1. **The user gave a number**: use it. If there are fewer independent pieces than that number,
   say so and **ask the user** whether to split the work smaller or start fewer.
2. **The user gave no number**: count the independent pieces of work. Start **one subagent per
   piece**. Two pieces that edit the same files are one piece. Do not start extras "just in
   case".
3. Tell the user in one line how many you start and why, for example
   "Saya spawn 3 omp (POWER-1/POWER-2): satu per modul."
4. More than 6 pieces: start a first batch of up to 6, check the results, then start the next.
5. Each omp session uses about 0.5 GB of memory. If the user asked for more than 8, say what it
   costs (memory, quota) and ask whether to continue.

## Step 5. Write the brief

A subagent knows only what you send it. Write the brief to a file (for example
`<repo>/.briefs/<name>.md`, or a temporary folder outside the repo) when it is longer than a few
lines. Every brief has these five parts:

1. **Goal and done-check**: what to do and how to tell it is done (a test passes, a file
   exists, a question is answered).
2. **Where to start**: the absolute path of the project (or its worktree) it works in, the
   files, folders or links, and what has been ruled out already.
3. **Limits**: what it must not touch. It may commit on its own branch only if you allow it. It
   never pushes, merges or deploys. It never edits the project's docs (`README`,
   `CLAUDE.md`/`AGENTS.md`, `docs/`, specs, ADRs, `GLOSSARY.md`, `DESIGN.md`): you write those.
   It cleans up only inside its own files, never removes branches or worktrees, and saves no
   memory. How long to spend.
4. **Skills to load**: for example `tdd` for a fix in a tested project.
5. **Result**: the file to write the result to, what to put in it (always including which
   docs need what change because of its work, or "no doc change"), and a last line that is
   exactly `DONE` or `BLOCKED: <reason>`.

Never put secrets, passwords or tokens in a brief. Refer to where a key lives instead.

When several subagents work in the same repo, give each its own git worktree
(`git worktree add .worktrees/<name> -b <name>`, with `.worktrees/` git-ignored; see
`using-git-worktrees`) or its own files, so they never edit the same lines. Creating a
worktree needs no permission from the user.

## Step 6. Start them

**Start every subagent in the project folder.** Every agent works in the folder it is started
in: agy, Claude Code, Gemini and Codex take it as their workspace (agy checked 2026-12-06), and
omp started in your home folder moves to a temporary folder. Your own shell is often somewhere
else (your home, `/`, another repo), so never rely on it:

- Set `<project>` to the absolute path of the project root, or of the subagent's worktree
  (`git -C <dir> rev-parse --show-toplevel`). Quote it: these paths often contain spaces.
- CLI agents: `cd "<project>" && <agent> ...` in the same command, as in the table below.
- A Herdr pane you open yourself: `pane.split` has no folder argument, so wrap the command as
  `/bin/sh -c 'cd "$0" && exec "$@"' "<project>" <agent> ...`. `hc run --cwd "<project>"` and
  `tab.new`/`space.new` with `folder` are fine as they are.
- Built-in subagents start in your session's folder, which may not be the project. Put the
  absolute project path in the brief and tell it to work only there (`cd "<project>"` at the
  start of each shell command, or absolute paths).
- After starting, check it: a background process with `lsof -a -p <pid> -d cwd -Fn`; omp in
  Herdr as `references/omp.md` says. Wrong folder: stop it and start it again correctly.

| Agent | Command | Notes |
|---|---|---|
| Built-in subagents (Claude Code's Agent tool, or your harness's equivalent) | The Agent tool, with the brief as the prompt | Pick the cheapest model that fits. A Claude Opus subagent runs at effort `medium` at most, never `high`, `xhigh` or `max`. |
| omp inside the Herdr app | `omp-spawn <count> --presets "<preset> <preset>" --name <name> --cwd "<project>" --brief <file>` | Read `references/omp.md` first. Always pass `--cwd`; the default is your shell's folder, not the project. Add `--super` for one SUPER session. |
| omp without Herdr | `cd "<project>" && omp -p --preset <preset> "$(cat <brief file>)" > <log> 2>&1 &` | One process per subagent. Leave out `--preset` if the user chose no preset. |
| agy (Antigravity CLI) | `cd "<project>" && agy -p "$(cat <brief file>)" --print-timeout 1800s < /dev/null > <log> 2>&1 &` | One process per subagent. All agy sessions on one machine share one Google sign-in: never switch accounts while agy sessions run. Print mode cannot answer approval prompts, so it waits until the timeout unless `"toolPermission": "always-proceed"` is set in `~/.gemini/antigravity-cli/settings.json` (or the command adds `--dangerously-skip-permissions`). |
| Codex | `cd "<project>" && codex exec "$(cat <brief file>)" > <log> 2>&1 &` | Check `codex exec --help` if a flag fails. |
| Claude Code CLI | `cd "<project>" && claude -p "$(cat <brief file>)" > <log> 2>&1 &` | |
| Gemini CLI | `cd "<project>" && gemini -p "$(cat <brief file>)" > <log> 2>&1 &` | |
| Anything else | Its non-interactive mode, in the background, output to a log | Unsure of the command: ask the user. |

How to know you are inside Herdr: the environment variable `HC_TERMINAL_ID` is set
(`echo "$HC_TERMINAL_ID"` prints something like `t1a`). If it is empty, use the "omp without
Herdr" row.

Give each log a clear name (`<name>-1.log`, `<name>-2.log`) and write down which subagent does
which piece.

## Step 7. Watch them

- **Built-in subagents** report back to you when they finish.
- **omp in Herdr**: `omp-spawn` types a line `[omp-spawn] ...` into your terminal each time one
  stops. That line is a notification, not the user. See `references/omp.md`.
- **Background processes** (omp `-p`, agy, Codex, ...): wait until the process exits
  (`wait <pid>`, or check `ps -p <pid>` from time to time), then read the log and the result
  file. Do not check in a tight loop.

| What happens | What you do |
|---|---|
| It ends with `DONE` | Go to step 8. |
| It ends with `BLOCKED: <reason>` | If your brief or the code answers it, answer it (send a follow-up or restart it with a better brief). If only the user can answer, **ask the user**. |
| It asks a question in the middle | Same as BLOCKED. |
| It errors (quota, rate limit, model error, crash) | Read the error. Do not retry more than once. Quota or rate limit: if your rules or the owner profile describe an account switcher for that agent, follow it, then restart the piece once; otherwise tell the user and ask whether to wait, switch preset/agent, or stop. |
| It runs much longer than expected and shows no progress | Read its log or screen. If it is stuck, interrupt it, and restart once with a smaller task. |
| It finished but wrote no result file, or no `DONE` line | Treat it as not done. Read its log to see why. |
| It changed files outside its brief | Do not keep those changes. Restore them and tell the user. |
| Two subagents edited the same file | Stop them. Merge one (step 9), then have the other redo its piece on top of the merged result. |
| The user asks to stop | Stop every subagent you started (step 10) and report what was finished. |

## Step 8. Check the work

A subagent's `DONE` is a claim, not proof. Before you accept it:

1. Rerun its checks yourself: the tests, lint, or the command it says works. Read its diff.
2. For a big change (several files or modules, a new feature, anything touching money, data or
   security), have a **different** agent review it, read-only: any agent other than the one
   that wrote it (omp, agy, a built-in subagent, ...). For example with agy (`plan` mode keeps it
   read-only; skipping permissions lets it run `git diff` without a prompt nobody can answer):

```sh
cd "<project>" && agy --mode plan --dangerously-skip-permissions --print-timeout 600s -p "$(cat <<'EOF'
Review the uncommitted changes in this repository (git diff, plus new untracked files) against
this task: <the task from the brief>. Read only; change nothing. List only real problems:
bugs, missed requirements, broken or missing tests, security issues, each with file:line and
why. End with one line: VERDICT: OK or VERDICT: FIX.
EOF
)" < /dev/null
```

3. Treat the reviewer's findings as claims too: check each one in the code before you act on it.
4. Some models cannot read images. Do screenshot and design comparisons yourself.

## Step 9. Merge the results

You merge, never a subagent. Merge only pieces that passed step 8. Skip this step when the
subagents only researched or reviewed and changed no files.

1. **Make sure each piece is committed on its own branch.** In each worktree run
   `git -C <worktree> status --short`. If it shows changes, commit them on that branch with a
   message that says what the piece does. If a subagent worked without a worktree, in the main
   folder, check `git status` and `git diff`; keep only the files its brief allowed.
2. **Go to the branch the work belongs on.** Use the branch for this task (create one with
   `git switch -c <task-branch>` if needed). Do not merge straight into `main` or the default
   branch unless the project's own rules allow it; normally the work goes branch → PR → merge.
3. **Pick the order.** First the piece the others build on (a shared type, a schema, a
   migration, a helper), then the rest, smallest and most independent first. If you are not sure
   which depends on which, read the diffs: a piece that uses something another piece adds goes
   after it.
4. **Merge one branch at a time:**

   ```sh
   git merge --no-ff <piece-branch> -m "merge <piece>: <what it does>"
   ```

   After **each** merge, run the project's checks (its `check` command, or tests, lint and
   typecheck). Do not merge the next piece while the checks are red.
5. **A merge conflict:**
   - Run `git status` to see the files, and read both sides of each conflict.
   - Keep what both pieces need. Never resolve code by taking one whole side
     (`git checkout --ours/--theirs`) without reading it.
   - If you cannot tell which version is right, run `git merge --abort` and **ask the user**,
     showing the two versions.
   - After resolving, `git add <files>`, `git commit`, then run the checks.
6. **Checks fail after a merge:** find which merge broke it. Fix it on the task branch if the
   cause is small and clear. Otherwise undo that merge (`git reset --hard HEAD~1` only if
   nothing was pushed; else `git revert -m 1 <merge commit>`), and give that piece back to a
   subagent with the error, or fix it yourself.
7. **When every piece is in:** run the full checks once more on the task branch, read the whole
   diff against the starting point (`git diff <start>...HEAD`), and make sure it holds only what
   the task asked for. Shipping (push, PR, deploy) is your job, following the rulebook; a
   subagent never does it.
8. **Update the docs yourself, once.** Write them from that whole diff, your own work and every
   subagent's together, using the doc changes each listed in its result (rulebook Workflow step
   5). Run the checks again if a doc is checked, then commit the docs.

## Step 10. Clean up

When the work is finished and read:

1. Stop the processes you started (`kill <pid>`), or close their panes or tabs (omp in Herdr:
   `references/omp.md`, section 5).
2. Remove the worktrees and branches you merged (`git worktree remove <path>`,
   `git branch -d <piece-branch>`), and the logs and brief files you no longer need.
3. Never stop sessions the user is still looking at, or that someone else started.
4. Report to the user: which subagents ran, what each produced, what you checked, and anything
   still open.
