# Visible subagents in Herdr: omp-spawn

Read this when the subagents run **visible** (`SKILL.md` step 2): each one gets a pane in the
Herdr app. It needs the Herdr app, `hc` (herdr-core), `herdr-app`, `omp-spawn` on the PATH, and
`omp` or `agy`. `omp-spawn` places, starts, briefs, watches and closes them; never build the
layout by hand.

## 1. Presets

Presets live under `modelPresets` in `~/.omp/agent/config.yml`. Which preset to use is the
user's choice (`SKILL.md` step 3). A common setup is `POWER-1` and `POWER-2` for everyday work
and `SUPER-1` for heavier work, but the names are whatever the user defined.

- `omp-spawn` writes each preset it uses to `~/.omp/presets/<preset in lower case>.yml` (for
  example `power-1.yml`) and starts the session with `omp --config <that file>`. Never run
  `/modelpreset switch` or `omp --preset` for a subagent in Herdr: in omp that switches every
  session at once.
- Each new session takes the preset from `--presets` that has fewer live omp sessions on this
  machine; ties go to the first. From zero with two presets: 2 sessions = 1 + 1, 3 = 2 + 1,
  4 = 2 + 2.
- `--super` makes the first session `SUPER-1` with the advisor on, unless the project already
  has a SUPER session live. **One SUPER per project by default** (one `--cwd` folder).
- The user asked for more SUPER sessions: start the number they asked for. `--max-super N` sets
  how many SUPER sessions the project may have, the live ones included, so N = the SUPER sessions
  already live there (`omp-spawn --status`) + the number asked for. Example, none live, user asked
  for 3: `omp-spawn 3 --presets "SUPER-1 SUPER-2" --max-super 3 --cwd "<project>" --brief <file>`.
- A preset name missing from `modelPresets` stops `omp-spawn` before any pane opens.
- If the chosen presets cannot read images, tell the subagents never to open image files.

## 2. Where the panes go (owner's rule, 2026-12-13)

- **Up to 4** subagents of the project: beside you, in your own tab. You keep the left half of
  your pane; they share the right half (1 full, 2 side by side, 3 one plus two stacked, 4 2x2).
- **More than 4**: all of them, the ones already beside you included, move into **one** tab
  named `subagent-<project>`, where `<project>` is the main repository's folder name (worktrees
  share it). A project tab that already exists is filled; a second one is never made.
- **When the work is done**, they are closed (§5).

`omp-spawn` applies this by itself. Never open a tab, split a pane, move, resize or "tidy" panes
for subagents yourself, and never use `terminal.park`. If `omp-spawn` fails or the layout looks
wrong, tell the user with its message and leave it.

## 3. Check, start, reuse

**1. Check first, every time.** Before you start anything:

```sh
omp-spawn --status --cwd "<project>"
```

It lists every live subagent of the project, from any lead agent, with its state, its lead and
its tab, and says how many are yours.

- Yours and idle: reuse them for the next pieces (below) instead of starting new ones.
- Yours and working: they count toward the total; start only the pieces that are left.
- Another lead's (`LEAD` is not you, or `-`): leave them alone. If your pieces would touch the
  same files, tell the user they are running and ask whether to wait.

**2. Start them, all in one call per agent.** Give the whole count at once, never one session
at a time:

```sh
omp-spawn <n> --presets "<a> <b>" [--super] [--max-super N] --cwd "<project>" --brief <file>   # omp
omp-spawn <n> --agy <gemini id> --cwd "<project>" --brief <file>               # agy
```

Both omp and agy for one task: two calls, the second right after the first; the count of both
decides where they go. `omp-spawn` waits until each session is ready (for agy it answers the
"Trust this folder?" question once), sends the brief, confirms it arrived, and starts a watcher
that tells you when each one stops (§4). It prints one line per session: address, pane name
(`subagent-<project>-<n>`), preset or `agy`, tab.

**Reuse an idle pane of yours** with the next brief:

```sh
hc keys <t> esc / n e w enter                 # omp only: a fresh session in the same pane
hc send <t> "Read <brief file> and do what it says."
hc read <t> | tail -n 20                      # check the message arrived; send again if not
```

`hc send` wraps text in `<hc>` tags, so `/new` must go as keys, as above. A reused pane keeps
its preset or model; for another one, start a new session instead. Its watcher keeps running
while the pane lives.

## 4. Options, finish notes, talking

- `--cwd`: the project folder. Always pass it: the default is your shell's folder. Sessions start
  as `zsh -lic 'cd "$0" && exec "$@"' <project> <agent> ...`: `pane.split` has no folder argument
  and gives a bare `PATH`, and the login shell loads the user's profile first. To see where one
  works, read the entry after `cd "$0" && exec "$@"` in its `argv` (`hc get <t> --json`); the
  `cwd` Herdr shows is where it launched from.
- `--task "<text>"` instead of `--brief`; leave both out for idle sessions you brief later.
- `--name` replaces `subagent-<project>`; leave it out. `--new-tab` forces the project tab even
  for 4 or fewer; use it only when the user asks. `--no-watch` drops the finish notes.
- Every session is labelled `role=subagent`, `project=<root>`, `lead=<your terminal>`; that is
  how `--status` and `--close` find them.

The watcher types one line into **your** terminal when watched panes finish a turn, block or
error; stops that come close together share one line. Closing a pane after its work types
nothing; only a pane that vanishes while working or blocked is reported:

```
[omp-spawn] subagent-shop-2 (t1b) finished its turn. Read with: hc read <address> | tail -n 60
```

That line is a notification, not the user, and it arrives once your own turn is over. On each
one, read the result file first; the pane only for what the file lacks, and only its end
(`hc read <t> | tail -n 40`). A session with the
advisor on can report a finished turn and keep working while the advisor reviews it: it is done
only when `hc get <t> --json` shows a status other than `working` and the result file exists.

```sh
hc send <t> "<text>"            # answer a blocked one, a follow-up, or the next task
hc interrupt <t>                # stop its current turn
hc read <t> | tail -n 60        # its screen and history
hc get <t> --json               # status: working / idle / done / blocked
```

## 5. Close them when the work is done

Once their work is merged or read (`SKILL.md` step 10):

```sh
omp-spawn --close --cwd "<project>"
```

It stops their watchers (so closing types nothing into your terminal), closes the panes of
**your own** subagents of the project, then the `subagent-<project>` tab once it is empty, and lists any it left running because another lead started them. Never close
those, your own pane, or a pane the user started. Close one pane early only when its piece is
finished and nothing else will use it: `herdr-app do pane.close '{"pane":"<pane id>"}'`.

## 6. When it fails

| Message | Cause and fix |
|---|---|
| `cannot find the Herdr pane this was called from` | `HC_TERMINAL_ID` is unset or stale: run `omp-spawn` from your own Herdr pane. |
| `herdr-app not found`, or a window error | The Herdr app must be open on this machine. |
| `preset … not found under modelPresets` | The name is not in `~/.omp/agent/config.yml`: list the presets and ask the user again. |
| `task NOT confirmed` | The session did not show the message: `hc read <t>`, then `hc send` it again. |
| agy shows a sign-in screen | Tell the user; never sign in or switch agy accounts yourself. |
| No finish notes | Find the terminal `omp-watch-<address>` in `hc ls` and `hc read` it. |
