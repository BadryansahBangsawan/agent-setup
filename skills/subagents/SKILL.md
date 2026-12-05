---
name: subagents
description: Decide when a task needs subagents, which agent to use (Claude Code's own subagents, omp, agy, Codex or any other CLI agent; ask the user when they did not say), how many to start, and how to brief, watch, check and clean them up. Use this whenever a task is complex, large, or splits into parallel pieces and you are weighing doing it yourself versus delegating; whenever the user asks to "spawn", "start", "open" or "add" agents, sessions, panes, workers or subagents; and whenever you brief, watch, read, review, stop or clean up subagents you started.
---

# Subagents: whether, which agent, how many

Four questions, in this order: should anyone else do this at all, which agent, how many, and
how to start them. Then brief them, watch them, check their work, and clean up.

## 1. Delegate only when it pays

A subagent costs tokens, memory and your time reading its result back. It knows only what your
brief says, and its mistakes sound as confident as its findings.

Do it yourself when the task is a handful of tool calls, a lookup whose target you know, or a
change in one or two files. Delegate when at least one holds:

- the work splits into pieces that can run **at the same time** without touching the same lines;
- answering means reading across many files, and you only need the conclusion;
- it is long, mechanical work whose result a test or script can check;
- you need an independent review that is not anchored on your own reasoning.

If you cannot write a clear brief (section 5), you do not understand the task well enough to
hand it off yet.

## 2. Which agent: ask when the user did not say

- **The user named an agent** ("spawn agy", "use omp", "pakai Codex"): use exactly that one.
- **The user did not name one**: do not pick for them. First check which agents this machine
  has (your own built-in subagents, if your harness has them, and `command -v omp agy codex
  claude gemini`), then ask the user one short question listing only the ones you found, with
  your recommendation first. Example: "Mau spawn pakai apa? omp (Recommended), agy, atau
  subagent bawaan Claude?"
- Keep their answer for the rest of the session; do not ask again for the next group unless the
  task is very different.
- If the user names an agent you do not know how to start, ask them for the command instead of
  guessing.

## 3. How many: as many as the work needs

- **The user gave a number**: use it.
- **They did not**: count the independent pieces and start **one subagent per piece**, not one
  per idea. Two pieces that touch the same files are one piece. Do not start extras "just in
  case". Tell the user in one line how many you start and why ("3 subagents: one per module").
- If the pieces are more than about 6, start the first batch, check the results, then start the
  next; a dozen parallel workers produce more results than you can verify.

## 4. Start them

| Agent | How to start it | Notes |
|---|---|---|
| Your own built-in subagents (Claude Code's Agent tool, or your harness's equivalent) | The Agent tool with the brief as the prompt | Pick the cheapest model that fits. A Claude Opus subagent runs at effort `medium` at most, never `high`, `xhigh` or `max`. |
| omp | `omp-spawn <count> --name <name> --cwd <folder> --brief <file>` | Read `references/omp.md` first: presets, Herdr layout, finish notes, cleanup. |
| agy (Antigravity CLI) | `cd <folder> && agy -p "$(cat <brief file>)" --print-timeout 1800s < /dev/null > <log> 2>&1 &` | Headless; one process per subagent. All agy sessions on one machine share one Google sign-in, so do not mix accounts. |
| Codex, Claude Code, Gemini CLI or another CLI | Its non-interactive mode, for example `codex exec "<task>"`, `claude -p "<task>"`, `gemini -p "<task>"`, run in the background with output to a log | If you are not sure of the flags, run its `--help` or ask the user. |

Run each subagent in the folder it works in. When several work on the same repo, give each its
own git worktree or its own files so they do not edit the same lines.

## 5. Brief

A subagent knows only what you send it. Put anything longer than a few lines in a file. A good
brief has:

1. The goal and how to tell it is done (a test that passes, a file that exists, a question
   answered).
2. The files, folders or links to start from, and what has been ruled out already.
3. Limits: what it must not touch, whether it may commit on its branch (subagents never push,
   merge or deploy), how long to spend.
4. Which skills it must load (for example `tdd` for a fix in a tested project).
5. Where to write the result (a file path) and what to put in it, ending with a clear last line
   such as `DONE` or `BLOCKED: <reason>`.

## 6. Watch and read

- Built-in subagents report back to you when they finish.
- omp: `omp-spawn` types a note into your terminal when each one stops (`references/omp.md`).
- Background CLI agents (agy, Codex, ...): wait for the process to exit, then read its log and
  its result file. Do not poll in a tight loop; check when it should be done.

Answer a blocked subagent with what it needs, or reassign the piece. On an error, read why
before you resend.

## 7. Check the work

A subagent's `DONE` is a claim. Before you accept it:

1. Rerun its checks yourself (tests, lint, the command it says works) and read its diff.
2. For a big change (several files or modules, a new feature, anything touching money, data or
   security), have a **different** agent review it read-only, for example agy reviewing omp's
   work:

```sh
cd <repo> && agy --mode plan --print-timeout 600s -p "$(cat <<'EOF'
Review the uncommitted changes in this repository (git diff, plus new untracked files) against
this task: <the task from the brief>. Read only; change nothing. List only real problems:
bugs, missed requirements, broken or missing tests, security issues, each with file:line and
why. End with one line: VERDICT: OK or VERDICT: FIX.
EOF
)" < /dev/null
```

Treat the reviewer's findings as claims too: check each one in the code before you act on it.

## 8. Clean up

When the group's work is finished and read: stop the processes you started, close their panes
or tabs (for omp see `references/omp.md`), and remove worktrees, logs and brief files you no
longer need. Leave sessions the user is still looking at, or that someone else started, alone.
