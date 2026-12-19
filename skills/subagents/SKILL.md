---
name: subagents
description: Decide whether a task needs subagents, which agent to use (your own built-in subagents, omp, agy, Codex, Command Code or another CLI agent), which omp preset or agy model, and how many to start (one per independent piece). Then brief, start, watch, check, merge and clean them up, as the lead who supervises, and run a long plan one milestone at a time, checking every item before the next milestone starts. Use this whenever a task is complex, large, or splits into parallel pieces and you are weighing doing it yourself versus delegating; whenever the user asks to "spawn", "start", "open" or "add" agents, sessions, panes, workers or subagents; whenever you hand a plan with milestones or phases to agents; and whenever you brief, watch, read, review, stop or clean up subagents you started.
---

# Subagents

You are the **lead**. Subagents each do one piece of the work. You decide whether to use them,
brief them, watch them, check what they return, merge it and ship it. A subagent never ships.

## Words used in this skill

- **Piece**: a part of the task that one subagent can finish alone and check alone. Two parts
  that edit the same lines or the same small file are one piece.
- **Milestone**: one stage of a longer plan (also called phase or step). Each has a checklist;
  the next one starts only after this one's checklist is complete and checked (step 5).
- **Ask the user**: one short question in the user's language with numbered choices, your
  recommendation first, then wait. Never guess an answer the user has to give. If you are
  yourself a subagent there is no user to ask: take the answer from your brief, otherwise pick
  the most conservative choice and name it in your result.
- **Visible**: each CLI subagent gets a pane in the Herdr terminal app, placed by `omp-spawn`
  (`references/omp.md`). Only possible when `HC_TERMINAL_ID` is set (`echo "$HC_TERMINAL_ID"`
  prints something like `t1a`).
- **Headless**: CLI subagents run as background processes with a log file and no pane. Built-in
  subagents are always headless.

## Step 1. Use subagents at all?

Take the first row that matches:

| Situation | What you do |
|---|---|
| You are a subagent | Start none, unless your brief says you may. |
| A skill you are running starts its own sub-agents as part of its method (`code-review`, `codebase-design`, `security-audit`, `impeccable`, ...) and the user asked for that skill's job | Use your built-in subagents for it, as the skill says, without asking. Skip steps 2 to 4. Check their output as your own work (step 8). |
| The user asked for subagents in this task ("spawn", "pakai omp", "bagi ke agent") | Go to step 2. If they did not say what the subagents should do, ask the user for the task first. |
| The user did not ask, and a reason below holds | Say in one line which agent, how many and why, then wait. Yes: go to step 2. No, or no answer: do it yourself. |
| Anything else | Do it yourself. |

The only reasons to propose subagents:

- the work splits into pieces that can run **at the same time**;
- answering means reading across many files, and you only need the conclusion;
- the work is long and mechanical, and a test or script can check the result;
- you need a review that is not anchored on your own reasoning.

A handful of tool calls, a lookup whose target you know, or a change in one or two files is
never a reason: do it yourself.

## Step 2. Which agent?

1. **The user named one** ("spawn agy", "pakai omp"): use exactly that one.
   - Not installed: tell them and ask which installed agent to use instead. Never install an
     agent without asking.
   - You do not know how to start it: read its `--help`; if that leaves it unclear, ask the user
     for the exact command.
2. **The user named none**: list what this machine has, then ask the user, listing only those.
   ```sh
   for a in omp agy codex claude gemini commandcode; do command -v "$a" >/dev/null && echo "$a"; done
   ```
   Add your built-in subagents if your harness has them (Claude Code: the Agent tool). Put first
   the agent your rules recommend; if they recommend none, your built-in subagents.
3. **Routing rules**: before you hand a piece to an agent, check your rules and the owner profile
   for which agent may do which kind of work (for example who designs, which model writes UI
   code). They win over the user's general choice of agent for that kind of piece.
4. **Visible or headless.** Never pick this yourself:
   - Built-in subagents: headless; nothing to ask.
   - `HC_TERMINAL_ID` is empty (not inside Herdr): headless is the only choice; say so in one line.
   - The user already said it ("headless", "di background", "kelihatan", "pakai pane"): use it.
   - Otherwise ask the user: "Subagent-nya mau kelihatan di pane Herdr atau headless (jalan di
     background, cuma log)? 1) Kelihatan (Recommended) 2) Headless".
   Every subagent of the task runs in that mode, reviewers included; never mix the two.
5. Keep these answers for the rest of the session. Ask again only when the user changes them or
   the next task is a different kind of work (research before, code now).

## Step 3. Model: omp preset or agy model

**omp: which preset.** List the presets:

```sh
python3 -c 'import re,os;p=os.path.expanduser("~/.omp/agent/config.yml");t=open(p).read() if os.path.exists(p) else "";m=re.search(r"^modelPresets:\n((?:[ ]{2,}.*\n|[ \t]*\n)*)",t,re.M);print(" ".join(l.strip().rstrip(":") for l in (m.group(1) if m else "").split("\n") if re.match(r"^  [^ ].*:\s*$",l)) or "NO PRESETS")'
```

- The user named a preset that is in the list: use it. Not in the list: tell them and ask again.
- The user named none: ask the user, listing the presets. If both `POWER-1` and `POWER-2` exist,
  recommend them as the pair.
- `NO PRESETS`: tell the user and ask whether to start omp with its normal model, or to add
  presets first (help them edit `modelPresets` in `~/.omp/agent/config.yml`; never choose
  their models).
- A preset whose name starts with `SUPER` is the heavy one: **one SUPER session per project
  folder at a time by default**. When the user asks for more SUPER sessions ("spawn 3 SUPER"),
  start exactly the number they asked for: their request is the permission. Never cut it down to
  one or answer that the maximum is one. With `omp-spawn`, pass `--max-super`
  (`references/omp.md` §1).

**agy: always a Gemini model.** Started without `--model`, agy uses its default model, which may
be a Claude model: that spends the Claude quota and can stop on "Third-party quota reached".

- Run `agy models` right before starting (ids differ per signed-in account) and pass a Gemini
  id with `--model`.
- Which Gemini id: the one the user named; else the one your rules or owner profile name; else
  ask the user once, listing the Gemini ids, and keep that answer for the session.
- Visible: `omp-spawn --agy <gemini id>` starts it in its pane (`references/omp.md` §3). Never
  ask the user to start agy. If it shows a sign-in screen, tell the user. An agy pane the user
  started themselves runs the model they chose: use it as it is.

## Step 4. How many?

1. **The user gave a number**: use it. If there are fewer pieces than that, say so and ask the
   user whether to split the work smaller or start fewer.
2. **No number**: one subagent per piece. No extras "just in case".
3. Say it in one line before you start: "Saya spawn 3 omp (POWER-1/POWER-2): satu per modul."
   Then start them all at once (one `omp-spawn` call per agent, or every background process in
   one go), not one now and the rest later.
4. More than 6 pieces: start a first batch of up to 6, check it, then start the next.
5. An omp session takes about 0.5 GB of memory. If the user asks for more than 8, say what it
   costs (memory, quota) and ask whether to continue.

## Step 5. Write the brief

A subagent knows only what you send it. Write each brief to a file: a CLI or Herdr agent reads
it from there (`$(cat <file>)`, `--brief <file>`). Put it in `<repo>/.briefs/<name>.md` (make
sure `.briefs/` is git-ignored) or in a temporary folder outside the repo. A built-in subagent
gets the same text as its prompt.

**A long plan goes one milestone at a time.** Agents skip small items when they get a whole
plan: they mark a milestone done with parts missing and start the next, and the gaps cost more
at the end. So:

- One brief covers **one milestone**. The subagent may read the plan for context, but its brief
  names the milestone and says to stop when it is complete. Milestones that share no files and
  do not need each other's output may run in parallel, each with its own brief.
- Keep the plan in a file (`docs/specs/<feature>.md`, or `.briefs/plan.md`) where every
  milestone has a checklist with a box per item. Copy each item from the plan's own text, the
  small ones too: empty, loading and error states, messages, phone layout, cleanup, tests. Split
  a vague item ("polish the UI") until each item can be checked by a test, a command, a file or
  a screen.
- Only you tick a box, and only after checking it yourself (step 8).
- **The gate**: start milestone N+1 only when every box of N is ticked. An open item goes back
  to the subagent that did N, with the list of what is open; it does not move into N+1. An item
  that cannot be done now (it needs the user, an account, a decision) is marked parked in the
  plan with the reason, and you tell the user; N+1 may start only if it does not depend on it.
- Give each milestone a fresh session: in the same pane, `/new` (omp) then the next brief. The
  plan file and the earlier results carry the state; a long session gets compacted and drops
  small items.
- The same gate holds when you work through a plan yourself, without subagents.

Every brief has these seven parts:

1. **Goal and checklist**: what to do, and a numbered checklist of everything that must be true
   when it is done, each item with the check that proves it (a test passes, a command prints
   something, a file exists, a screen shows a state). For a milestone, the checklist is that
   milestone's items from the plan, all of them.
2. **Where**: the absolute path of the project or its worktree, the files or links to start
   from, and what is already ruled out.
3. **Limits**: what it must not touch. It commits on its own branch only if you allow it. It
   never pushes, merges, deploys or releases. It never edits the project's docs (`README`,
   `CLAUDE.md`/`AGENTS.md`, `docs/`, specs, ADRs, `GLOSSARY.md`, `DESIGN.md`): you write those.
   It cleans up only inside its own files, never removes branches or worktrees, and saves no
   memory.
4. **Time budget**: for example 30 minutes. Past it, it stops and reports `BLOCKED: time` with
   what it has.
5. **Skills to load**: for example `tdd` for a fix in a tested project.
6. **Result**: the file it writes its result to. While it works it appends a short progress
   line there after each checklist item, so a restart or compaction loses nothing. At the end
   the file holds every checklist item with `done` and its evidence, or `open` and why; how it
   checked; which docs need what change, or "no doc change". The last line is exactly `DONE`
   (only when every item is done) or `BLOCKED: <the open items>`.
7. **Stop and stay quiet**: do only this piece or milestone. When the checklist is complete,
   write the result and stop: no next milestone, no extras beyond the list, no messages to the
   lead (the lead is told when it stops, and reads the result file).

Never put secrets, passwords or tokens in a brief; name where a key lives instead.

Several subagents in one repo each get their own git worktree (`git worktree add
.worktrees/<name> -b <name>`, `.worktrees/` git-ignored; see `using-git-worktrees`) or their own
files, so no two edit the same lines. A worktree needs no permission from the user.

## Step 6. Start them

**Check what already runs in this project first.** Visible: `omp-spawn --status --cwd
"<project>"` (`references/omp.md` §3). Headless: the processes you started this session, and
`ps -axo pid,command | grep -E '(omp|agy|codex|claude|gemini) .*(-p|exec)'` with `lsof -a -p
<pid> -d cwd -Fn` for their folder. Idle ones you started: give them the next pieces instead of
starting new ones. Ones you started that are working: count them toward the total. Ones another
lead started: leave them alone, and if your pieces would touch the same files, tell the user
and ask whether to wait.

**Every subagent works in the project folder.** Agents treat the folder they start in as their
workspace; your own shell is often elsewhere (your home, `/`, another repo). Set `<project>` to
the absolute path of the project root or of the subagent's worktree
(`git -C <dir> rev-parse --show-toplevel`), and quote it: these paths often contain spaces.

**Built-in subagents** (Claude Code's Agent tool, or your harness's own): the brief is the
prompt. They start in your session's folder, so the brief names the project path and says to
work only there (absolute paths, or `cd "<project>"` in each shell command). Pick the cheapest
model that fits. A Claude Opus subagent runs at effort `medium` at most, never `high`, `xhigh`
or `max`.

**Visible.** `omp-spawn` starts omp and agy alike and places them by the owner's rule: up to 4
beside you, more in one tab `subagent-<project>` (an existing one is filled, never doubled). It
waits until each is ready, sends the brief, and starts a watcher. `references/omp.md` has the
details:

```sh
omp-spawn <n> --presets "<a> <b>" [--super] [--max-super N] --cwd "<project>" --brief <file>   # omp
omp-spawn <n> --agy <gemini id> --cwd "<project>" --brief <file>               # agy
```

Never open tabs, split, move or resize panes for subagents yourself, and never use
`terminal.park`. If `omp-spawn` fails, tell the user its message instead of improvising.

**Headless.** One process per subagent, output to its own log (`<name>-1.log`,
`<name>-2.log`); write down which subagent does which piece. Start it with your harness's
background option when it has one (Claude Code: `run_in_background`), so you are told when it
exits.

| Agent | Command | Notes |
|---|---|---|
| omp | `cd "<project>" && omp -p --preset <preset> "$(cat <brief>)" > <log> 2>&1` | Leave out `--preset` if the user chose none. |
| agy | `cd "<project>" && agy -p "$(cat <brief>)" --model <gemini id> --print-timeout 1800s < /dev/null > <log> 2>&1` | Model: step 3. Print mode cannot answer approval prompts: it hangs until the timeout unless `"toolPermission": "always-proceed"` is set in `~/.gemini/antigravity-cli/settings.json` or the command adds `--dangerously-skip-permissions`. All agy sessions on one machine share one sign-in: never switch accounts while one runs. |
| Codex | `cd "<project>" && codex exec "$(cat <brief>)" > <log> 2>&1` | Check `codex exec --help` if a flag fails. |
| Claude Code | `cd "<project>" && claude -p "$(cat <brief>)" > <log> 2>&1` | |
| Gemini CLI | `cd "<project>" && gemini -p "$(cat <brief>)" > <log> 2>&1` | |
| Anything else | Its non-interactive mode, in the background, output to a log | Unsure of the command: ask the user. |

**Check the folder once it runs**: a background process with `lsof -a -p <pid> -d cwd -Fn`; a
visible one as `references/omp.md` §4 says. Wrong folder: stop it and start it again.

**Keep a ledger** in your working notes: for each subagent its address or PID, piece or
milestone, brief file, result file and status. After a compaction, a resume or "lanjutkan",
read the ledger and the plan file first.

## Step 7. Watch them

While subagents build, **you supervise**: you watch, answer, review and merge. You do not code
a piece yourself alongside them; remaining implementation, including a piece you had started,
goes to a subagent.

How you hear that one stopped:

- **Built-in subagents** report back when they finish.
- **Visible**: the watcher types a line starting with `[omp-spawn]` into your terminal each
  time a watched pane stops (omp and agy alike). That line is a notification, not the user.
- **Headless**: the harness tells you when the process exits. Without that, check
  `ps -p <pid>` every few minutes; never in a tight loop. (`wait <pid>` does not work from a
  different shell call than the one that started the process.)

Read the **result file** first. Read the pane or log only for what the result file lacks, and
only its end (`hc read <t> | tail -n 40`, `tail -n 40 <log>`): whole screens and logs flood your
context.

**Stuck** means: past its time budget, or no new output in its log or pane for 10 minutes while
it is not running a long command (a build, a test suite, an install).

| What happens | What you do |
|---|---|
| It ends with `DONE` | Step 8. |
| `DONE`, but checklist items are open, missing from the result, or it started the next milestone | Not done. Send back the list of open items. Work beyond its milestone is outside the brief: keep it out of the merge until that milestone's own gate. |
| It ends with `BLOCKED: <reason>`, or asks a question | If your brief, the code or the rules answer it, answer it (visible: `hc send`; headless: restart it with a better brief). If only the user can answer, ask the user. |
| It errors (quota, rate limit, model error, crash) | Read the error. Retry at most once. Quota or rate limit: tell the user and ask whether to wait, switch preset, model or agent, or stop. |
| It is stuck | Read its log or screen. Interrupt it (visible: `hc interrupt <t>`; headless: `kill <pid>`) and restart it once with a smaller piece. |
| It finished without a result file or without the `DONE` line | Not done. Read its log to see why. |
| It changed files outside its brief | Do not keep those changes: restore them and tell the user. |
| Two subagents edited the same file | Stop the later one. Merge the first (step 9), then have the other redo its piece on top. |
| The user asks to stop | Stop every subagent you started (step 10) and report what was finished. |
| The watcher says one was "closed or crashed while working" | Check whether the user closed it (ask if unclear). Restart that piece only if it crashed; a pane the user closed stays closed until they say. |

Anything else (tests weakened to pass, stubs left in, the same failing fix three times, a push or
deploy it made, a lost result, your own context compacted mid-run, ...): look it up in
`references/failure-modes.md`.

## Step 8. Check the work

A subagent's `DONE` is a claim, not proof.

1. **Item by item.** Open the plan or brief checklist, not the subagent's summary, and check
   each item yourself: rerun the test or command, open the screen. An item in the plan that the
   result does not mention is open. Tick the boxes in the plan file as you confirm them.
2. **Read the diff** and rerun the project's checks (tests, lint, typecheck). In the diff, look
   for what a rushed agent leaves: `TODO`, `FIXME`, stubs, "not implemented", hard-coded or mock
   data, commented-out code, debug output, and tests that were deleted, skipped or loosened to
   pass. Each one is an open item.
3. A **big change** is one that spans several files or modules, adds a feature, or touches
   money, data or security. Have a **different** agent review a big change, read-only: any agent
   other than the one that wrote it, in the mode the user chose. Visible: write the review
   request below to a brief file and start it with `omp-spawn 1 --agy <gemini id> --cwd
   "<project>" --brief <file>`. Headless, with agy (`--mode plan` keeps it read-only; skipping
   permissions lets it run `git diff` with nobody there to approve):

   ```sh
   cd "<project>" && agy --mode plan --dangerously-skip-permissions --model <gemini id> --print-timeout 600s -p "$(cat <<'EOF'
   Review the uncommitted changes in this repository (git diff, plus new untracked files) against
   this task: <the task from the brief>. Read only; change nothing. List only real problems:
   bugs, missed requirements, broken or missing tests, security issues, each with file:line and
   why. End with one line: VERDICT: OK or VERDICT: FIX.
   EOF
   )" < /dev/null
   ```

   Plan mode cannot write files: a review that must write a result file runs without
   `--mode plan`, and its brief says "read only; write only the result file".
4. The reviewer's findings are claims too: check each one in the code before you act on it.
5. Some models cannot read images. Compare screenshots and designs yourself.
6. **Audit and research results** (findings with `file:line`, quoted UI text, sources): prove
   every citation before you use one. A subagent that read many files gets some paths and quotes
   wrong (in one app audit, 8 of 99).
   - Check by script that each cited file exists and the line is in range, then grep each quoted
     string in the code:

     ```sh
     grep -oE '[A-Za-z0-9_./$-]+\.[a-z]+:[0-9]+' <result file> | sort -u |
       while IFS=: read -r f n; do [ -f "$f" ] && [ "$(wc -l < "$f")" -ge "$n" ] || echo "CHECK $f:$n"; done
     ```

   - Fix each `CHECK` line by hand (often a path typo) or drop the finding.
   - Read every high or critical finding in the code yourself. Reproduce a bug before you fix it.
   - Measurements you did not re-run (contrast, pixel sizes, request counts) stay labelled as the
     subagent's.
   - Sort the proven findings: fix now (test first, one commit each), protected logic (report
     only), the user's decision (with your recommendation), queued bugs, into the redesign
     (`app-completeness` `references/audit.md` §6).
7. All items done: tick the last box and pass the gate (step 5). Items open: back to the same
   subagent with the list; not into the next milestone.

## Step 9. Merge the results

You merge, never a subagent, and only pieces that passed step 8. Skip this step when the
subagents only researched or reviewed.

1. **Each piece committed on its own branch.** In each worktree, `git -C <worktree> status
   --short`; commit what is left on that branch with a message that says what the piece does. A
   subagent that worked in the main folder: check `git status` and `git diff` and keep only the
   files its brief allowed.
2. **The task branch.** Merge into the branch for this task (`git switch -c <task-branch>` if
   there is none), never straight into the default branch unless the project's rules allow it.
   The task branch then goes branch → PR → merge as the rulebook's Shipping says.
3. **Order.** First the piece the others build on (a shared type, a schema, a migration, a
   helper), then the most independent ones, smallest first. A piece that uses something another
   piece adds goes after it; read the diffs when unsure.
4. **One branch at a time:** `git merge --no-ff <piece-branch> -m "merge <piece>: <what it does>"`,
   then the project's checks (its `check` command, or tests, lint and typecheck). Never merge the
   next piece while the checks are red.
5. **A conflict:** read both sides in `git status` and the files. Keep what both pieces need;
   never take a whole side (`git checkout --ours/--theirs`) without reading it. If you cannot
   tell which version is right, `git merge --abort` and ask the user, showing both versions.
   After resolving: `git add <files>`, `git commit`, the checks.
6. **Checks fail after a merge:** a small, clear cause: fix it on the task branch. Otherwise undo
   that merge (`git reset --hard HEAD~1` if nothing was pushed, else
   `git revert -m 1 <merge commit>`) and give the piece back with the error, or fix it yourself.
7. **All pieces in:** run the full checks again, read the whole diff against the start
   (`git diff <start>...HEAD`), and make sure it holds only what the task asked for.
8. **Docs, once:** write them yourself from that whole diff, using the doc changes each subagent
   listed (rulebook Workflow step 5), then commit them. Shipping is yours too.

## Step 10. Clean up

When the work is merged or read, close the subagents quietly. Every message you send a
subagent gets a reply, and every reply wakes you, so do not send thanks or "done" to them.

1. **Visible**: `omp-spawn --close --cwd "<project>"` closes your own subagents of the project
   and its `subagent-<project>` tab once empty (owner's rule, 2026-12-13: close when done).
   **Headless**: `kill` any process you started that is still running. **Built-in subagents**:
   nothing to stop.
2. Remove the worktrees and branches you merged (`git worktree remove <path>`,
   `git branch -d <piece-branch>`), and the briefs and logs you no longer need.
3. Never stop or close a session the user started or is looking at, or one another agent
   started.
4. A note that arrives after you closed them is old news: do not answer it or read the closed
   pane.
5. Report: which subagents ran, what each produced, what you checked, what is still open.
