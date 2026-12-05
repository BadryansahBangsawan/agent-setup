# omp subagents with omp-spawn (Herdr)

Read this when the agent you spawn is omp. It needs omp, the Herdr app, and `omp-spawn` on the PATH.

## 1. Presets

Presets live under `modelPresets` in `~/.omp/agent/config.yml`. Which preset to use is the
user's choice: if they did not name one, ask them (`SKILL.md`, step 3). A common setup is
`POWER-1` and `POWER-2` for everyday work and `SUPER-1` for heavier work, but the names are
whatever the user defined.

- `--presets "A B"` picks the presets `omp-spawn` alternates between (default: `POWER-1 POWER-2`).
  Each new session takes the one with fewer live omp sessions on this machine.
- `--super` makes the first session `SUPER-1` and starts it with the advisor on (`--advisor`).
- A name that is not under `modelPresets` stops `omp-spawn` before any pane opens:
  `preset X not found under modelPresets`. List the presets and ask the user again.
- **At most one SUPER per project**: in one project (one `--cwd` folder) never run more than one
  session whose preset starts with `SUPER`. `omp-spawn` gives the extra ones the other presets.
- Never run `/modelpreset switch` inside a subagent: it changes every omp session at once.
- If the chosen presets cannot read images, tell the subagents never to open image files.

## 2. Where the panes go (hard rule)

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

## 3. Spawn

```sh
omp-spawn <count> --presets "<preset> <preset>" [--super] --name <name> --cwd "<project>" [--task "<text>" | --brief <file>]
```

- `--name`: tab and pane name prefix. Say what the group does (`research`, `fix-login`).
- `--cwd`: the project folder the sessions work in. Always pass it, as the project root: the
  default is your shell's current folder, which is often not the project (your home, `/`, or
  another repo). It must exist, or `omp-spawn` stops. Every session is started as
  `sh -c 'cd "$0" && exec "$@"' <project> omp ...`, because Herdr's `pane.split` has no folder
  argument and a split pane would otherwise start in the caller's folder.
- To check where a session works, read its `argv` in `hc get <address> --json`: the folder is the
  4th entry. The `cwd` that `hc ls` and `hc get` show is the folder Herdr launched it from (often
  `/`), not the project, so do not judge by it.
- `--task`: the first message for every session. `--brief <file>`: every session is told to read
  that file and do what it says. Leave both out to start idle sessions and send tasks later.
- `--presets`: the presets the user chose (step 3 of `SKILL.md`). One name is fine: `--presets "POWER-1"`.
- `--super`: the first session is SUPER-1 (one per project; the rest use `--presets`).
- `--new-tab` (only on request for 4 or fewer; more than 4 always get a new tab), `--space <id>` for that tab's space, `--show` to switch to it.
- `--no-watch`: no finish notes (you wait on them yourself).

It prints one line per session: address (`t1a`), pane name (`research-1`), preset, tab id.
Keep the addresses; every later command uses them.

**How presets are shared out.** Each new session takes the preset from `--presets` that has
fewer live omp sessions on this machine; ties go to the first. From zero with two presets:
2 sessions = 1 + 1, 3 = 2 + 1, 4 = 2 + 2. With `--super` the first session is SUPER-1 unless the
project already has one running. `omp-spawn` writes each preset to `~/.omp/presets/<preset>.yml`
and starts the session with `omp --config <that file>`.

## 4. Finish notes, talking, reading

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

## 5. Clean up

When the group's work is finished and read:

```sh
herdr-app do pane.close '{"pane":"<pane id>"}'                 # one subagent (repeat for each)
herdr-app do tab.close '{"id":"<tab id>","confirmed":true}'   # an overflow tab
```

`herdr-app ls` shows tab and pane ids. Never close your own tab to clean up subagents beside
you: that ends you too. Leave sessions the user is still looking at, or that someone else
started, alone. Do not keep idle groups around that nothing will use.

## When it fails

- `cannot find the Herdr pane this was called from`: see section 2; do not fall back to a new
  tab.
- `herdr-app not found` or a window error: the Herdr app must be open on that machine.
- `preset … not found`: the name is missing under `modelPresets` in `~/.omp/agent/config.yml`.
- `task NOT confirmed`: the session did not show the message; `hc read <t>`, then `hc send` it
  again.
- No finish notes: look for a terminal named `omp-watch-<address>` in `hc ls` and
  `hc read` it.
