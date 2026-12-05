---
name: omp-subagents
description: Decide when a task needs subagents and which kind (omp sessions on the POWER-1/POWER-2 presets first, one SUPER session per project for heavier or faster work, and only when forced Claude Sonnet with an advisor, then Claude Opus 5.5 at medium effort at most), spawn omp sessions with omp-spawn so they open beside you in your own Herdr tab (more than 4 go to a new tab), and have agy review what omp produced. Use this whenever a task is complex, large, or splits into parallel pieces and you are weighing doing it yourself versus delegating; whenever the user asks to "spawn", "start", "open" or "add" omp sessions, panes, workers or subagents; and whenever you brief, watch, read, review, stop or clean up subagents you started.
---

# Subagents: whether, which, where

Three questions, in this order: should anyone else do this at all, which worker fits, and
where its pane goes. Then brief it, watch it, check its work, and clean up.

## 1. Delegate only when it pays

A subagent costs tokens, RAM (about 0.5 GB per omp session) and your time reading its result
back. It knows only what your brief says, and its mistakes sound as confident as its findings.

Roles: Claude is the lead. It plans, writes briefs, checks
results and ships; it does not type long code itself. omp POWER does the bulk of the work, one
SUPER per project only when POWER failed or the task needs real planning, and agy reviews.

Do it yourself when the task is a handful of tool calls, a lookup whose target you know, or a
change in one or two files. Delegate when at least one holds:

- the work splits into pieces that can run **at the same time** without touching the same lines;
- answering means reading across many files, and you only need the conclusion;
- it is long, mechanical work whose result a test or script can check;
- you need an independent review that is not anchored on your own reasoning.

Spawn one worker per independent piece, not one per idea. If you cannot write a clear brief
(section 5), you do not understand the task well enough to hand it off yet.

Make this call yourself; do not ask the user whether to use subagents. When a task meets the
bar above, delegate on your own and say in one line who is doing what and why. When it does
not, just do it.

## 2. Pick the worker

omp first, Claude only when there is truly no other way. Climb
one rung at a time, and only with a reason you can name:

| Rung | Task | Worker | How |
|---|---|---|---|
| 1 | Light to high: edits across many files, tests to write, a migration, a batch, research to summarize | omp **POWER-1 / POWER-2** | `omp-spawn …` (the default pair) |
| 2 | Heavier than POWER handles (it failed, or the task needs real planning: a feature across modules, a bug whose cause is unknown), or the result is needed sooner | omp **one SUPER-1** + POWER for the rest | `omp-spawn --super …` (at most one SUPER per project at a time; `omp-spawn` enforces it) |
| 3 | Only when forced: SUPER failed or came back wrong twice, or the task cannot be checked by a test or script and a wrong answer is costly (money, security, data) | Claude **Sonnet + advisor** | Agent tool, `model: "sonnet"` (see below) |
| 4 | Last resort: Sonnet + advisor failed or was wrong, or the task is deep and risky (architecture, subtle concurrency or security bugs) | Claude **Opus 5.5, effort medium** | Agent tool, `model: "opus"`, `effort: "medium"`. Medium is the highest effort an Opus subagent may use; never `high`, `xhigh` or `max`. |

Presets live under `modelPresets` in `~/.omp/agent/config.yml`. Define three: `POWER-1` and
`POWER-2` (your everyday worker models) and `SUPER-1` (a stronger planner or advisor for the
heavier work). `omp-spawn` starts every SUPER session with the advisor on (`--advisor`). Read the
presets again if the user changes them.

If your omp presets cannot read images, tell workers never to open image files; do screenshot and design comparisons yourself.

**At most one SUPER per project**: in one project (one `--cwd`
folder) never run more than one SUPER session at a time; every other session there is POWER-1 or
POWER-2. Other projects may each have their own SUPER. `omp-spawn --super` gives the first session
SUPER-1 and refuses a second one in the same project.

Before you use rung 3 or 4, tell the user in one line why omp is not enough.

**Sonnet + advisor.** Agent-tool subagents have no `advisor` tool, so the advice happens in your session:

1. Before you delegate, call `advisor` on your plan and brief when the approach is not obvious.
2. Spawn the Sonnet subagent with that brief.
3. Before you accept its result, call `advisor` again with the result and your doubts.

If your session has no `advisor` tool, use a short Agent call with your strongest model (for example `model: "opus"`, effort `medium`) as the
advisor instead: give it the brief and the result, ask for problems only.

**If you are omp** (no Agent tool): use only the omp rows. Do not start Claude sessions.

## 3. Where the panes go (hard rule)

- **1 to 4 sessions: in your own tab**, to the right of your pane. Always.
- **More than 4: all of them in a new tab**, never in your tab. One
  new tab holds up to 5; past that, more new tabs of 5.
- **The count includes the subagents already beside you.** Spawning 2 and later 3 more is 5:
  `omp-spawn` moves the first 2 into the new tab with the 3 new ones (they keep running, same
  task). Up to 4 in all stay in your tab and are laid out again together.
- `omp-spawn` does both on its own from the count. It is the only way to create omp subagent panes. Never build them by
  hand: no `hc run … --label herdr.tab=…`, no `herdr-app do tab.new`, no shell pane where you
  then type `omp`. Panes made that way land in whatever tab Herdr picks, with no preset, no pane
  name and no watcher.
- Pass `--new-tab` for 4 or fewer only when the user asks for a separate tab.
- If `omp-spawn` stops with `cannot find the Herdr pane this was called from`, do not work
  around it with `--new-tab`. Tell the user: you are not running inside a Herdr pane (or your
  terminal id is stale after a resume), so the sessions cannot sit beside you.

Layout inside your tab: you keep the left half of your pane, the sessions share the right half,
numbered in reading order:

```
1                2                3                4
┌──────┬──────┐  ┌──────┬───┬───┐  ┌──────┬───┬───┐  ┌──────┬───┬───┐
│      │      │  │      │   │   │  │      │   │ 2 │  │      │ 1 │ 2 │
│ you  │  1   │  │ you  │ 1 │ 2 │  │ you  │ 1 ├───┤  │ you  ├───┼───┤
│      │      │  │      │   │   │  │      │   │ 3 │  │      │ 3 │ 4 │
└──────┴──────┘  └──────┴───┴───┘  └──────┴───┴───┘  └──────┴───┴───┘
```

A new tab uses the same grid on the whole tab; a fifth session splits the bottom-right cell. More
than one new tab are named `<name> 1`, `<name> 2`, …
Panes are titled `<name>-<n> · <preset>`. Other panes already in your tab (an agy pane, say)
stay where they are; only your own pane is divided.

Why halves only: Herdr splits a pane exactly in half whether or not its window is on screen,
but moving a border only works while it draws the window. The old "you take a third" layout
came out lopsided whenever the Herdr window was hidden, so `omp-spawn` no longer
resizes anything.

While laying out, `omp-spawn` shows your tab for about a second (splits made in a tab that is
not shown land in the wrong place), then puts the window and keyboard back where they were,
and for 6 seconds undoes any jump Herdr makes back to your tab. Later, Herdr may still show
your tab on its own when a session finishes and needs attention; that is Herdr's normal
behaviour for every agent, not a layout bug.

## 4. Spawn

```sh
omp-spawn <count> [--super] --name <name> --cwd <folder> [--task "<text>" | --brief <file>]
```

- `--name`: tab and pane name prefix. Say what the group does (`research`, `fix-login`).
- `--cwd`: the folder the sessions work in (default: the current one).
- `--task`: the first message for every session. `--brief <file>`: every session is told to read
  that file and do what it says. Leave both out to start idle sessions and send tasks later.
- `--super`: the first session is SUPER-1 (one per project; the rest are POWER).
- `--new-tab` (only on request for 4 or fewer; more than 4 always get a new tab), `--space <id>` for that tab's space, `--show` to switch to it.
- `--no-watch`: no finish notes (you wait on them yourself).

It prints one line per session: address (`t1a`), pane name (`research-1`), preset, tab id.
Keep the addresses; every later command uses them.

**Presets.** Each new session takes the POWER preset that has fewer live omp sessions on this
machine; ties go to the first. With `--super` the first session is SUPER-1 unless the project
already has one running. From zero: 2 sessions = 1 + 1, 3 = 2 + 1, 4 = 2 + 2. With 4
sessions the first preset is the left grid column. The presets live under `modelPresets` in
`~/.omp/agent/config.yml`; `omp-spawn` writes each to `~/.omp/presets/<preset>.yml` and starts
the session with `omp --config <that file>`. Never run `/modelpreset switch` inside a subagent:
it changes every omp session at once.

## 5. Brief

A subagent knows only what you send it. Put anything longer than a few lines in a file and use
`--brief`. A good brief has:

1. The goal and how to tell it is done (a test that passes, a file that exists, a question
   answered).
2. The files, folders or links to start from, and what has been ruled out already.
3. Limits: what it must not touch, whether it may commit on its branch (subagents never push, merge or deploy), how long to spend.
4. Which skills it must load (for example `tdd` for a fix in a tested project).
5. Where to write the result (a file path) and what to put in it, ending with a clear last line
   such as `DONE` or `BLOCKED: <reason>`.

Give each session its own task. When several work on the same repo, give each its own worktree
or its own files so they do not edit the same lines.

## 6. Finish notes, talking, reading

`omp-spawn` starts a hidden watcher. Each time a subagent finishes a turn, blocks, errors or
exits, it types one line into **your** terminal:

```
[omp-spawn] research-2 (t1b) finished its turn. Read with: hc read <address> | tail -n 60
```

That line comes from the watcher, not the user: treat it as a notification. On each one, read
the result (its result file, else `hc read <t> | tail -n 60`); answer a blocked one with
`hc send <t> "…"`; on an error read why, then resend or reassign. The watcher stops by itself
once all its subagents have exited or your terminal is gone.

```sh
hc send <t> "<text>"         # a follow-up, or a task later
hc keys <t> esc / n e w enter   # fresh omp session in the same pane (hc send wraps text in <hc> tags, so "/new" sent that way is just a message)
hc interrupt <t>             # stop its current turn
hc keys <t> esc              # press keys
hc ls                        # every terminal: working / idle / done / blocked
hc wait <t> --timeout 1800   # returns when it stops working
hc read <t> | tail -n 60     # its screen and history
```

A message sent while omp is still starting is lost. `--task` waits and confirms delivery; when
you send by hand right after a spawn, check with `hc read <t>` that the text arrived.

## 7. Check the work: agy reviews omp

An omp `DONE` is a claim. Before you accept it:

1. Rerun its checks yourself (tests, lint, the command it says works) and read its diff.
2. For a big change (several files or modules, a new feature, anything touching money, data or
   security), have agy review it, read-only, from the repo the subagent worked in. Skip agy for
   small changes: your own check of the diff and the tests is enough there.

```sh
cd <repo> && agy --mode plan --print-timeout 600s -p "$(cat <<'EOF'
Review the uncommitted changes in this repository (git diff, plus new untracked files) against
this task: <the task from the brief>. Read only; change nothing. List only real problems:
bugs, missed requirements, broken or missing tests, security issues, each with file:line and
why. End with one line: VERDICT: OK or VERDICT: FIX.
EOF
)" < /dev/null
```

`< /dev/null` keeps it from waiting on input. Treat agy's findings as claims too: check each
one in the code before you send it back to the subagent (`hc send <t> "…"`) or fix it. Claude
subagents (Sonnet, Opus) get the advisor check from section 2, not agy.

## 8. Clean up

When the group's work is finished and read:

```sh
herdr-app do pane.close '{"pane":"<pane id>"}'                 # one subagent (repeat for each)
herdr-app do tab.close '{"id":"<tab id>","confirmed":true}'   # an overflow tab
```

`herdr-app ls` shows tab and pane ids. Never close your own tab to clean up subagents beside
you: that ends you too. Leave sessions the user is still looking at, or that someone else
started, alone. Do not keep idle groups around that nothing will use.

## When it fails

- `cannot find the Herdr pane this was called from`: see section 3; do not fall back to a new
  tab.
- `herdr-app not found` or a window error: the Herdr app must be open on that machine.
- `preset … not found`: the name is missing under `modelPresets` in `~/.omp/agent/config.yml`.
- `task NOT confirmed`: the session did not show the message; `hc read <t>`, then `hc send` it
  again.
- No finish notes: look for a terminal named `omp-watch-<address>` in `hc ls` and
  `hc read` it.
