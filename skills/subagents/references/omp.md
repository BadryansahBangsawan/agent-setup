# Subagents in Herdr: omp-spawn and the `subagents` tab

Read this in Herdr mode (`HC_TERMINAL_ID` is set). It needs the Herdr app, `hc` (herdr-core),
`herdr-app`, and for omp sessions `omp` and `omp-spawn` on the PATH.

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
  has a SUPER session live. **At most one SUPER per project** (one `--cwd` folder).
- A preset name missing from `modelPresets` stops `omp-spawn` before any pane opens.
- If the chosen presets cannot read images, tell the subagents never to open image files.

## 2. The `subagents` tab

Every subagent of a project lives in one tab named `subagents` in your Herdr space, never beside
you. Its panes stay open and are reused. Find it with `herdr-app ls`: the tab in your space
whose name is `subagents` (or starts with `subagents `, see below). Each terminal there has a
`terminal` address (`t1b`) and a `pane` id.

**Create it** (only when your space has no such tab):

```sh
omp-spawn <count> --new-tab --name subagents --presets "<a> <b>" [--super] --cwd "<project>" --brief <file>
```

The sessions fill the new tab as a grid (1: whole tab, 2: halves, 3: one left and two right,
4: 2x2, 5: 2x2 with the bottom-right cell split). More than 5 need more tabs: `omp-spawn` names
them `subagents 1`, `subagents 2`, ..., the only case with more than one tab. It prints one line
per session: address, pane name (`subagents-1`), preset, tab id. Keep the addresses.

When the first subagent is agy (no omp session to start the tab with), open the tab with agy
itself, in a login shell (see "Add a pane" step 2 for why), with the Gemini id from `SKILL.md`
step 3 and agy's absolute path (`command -v agy`). Your space id is the `herdr.space` label in
`hc get "$HC_TERMINAL_ID" --json`:

```sh
herdr-app do tab.new '{"name":"subagents","space":"<space id>","folder":"<project>","focus":false,"argv":["/bin/zsh","-lic","cd \"$0\" && exec \"$@\"","<project>","<agy path>","--model","<gemini id>"]}'
```

The reply holds the new `tab` and `terminal`. Label it, send the task once agy is up and give it
a watcher, as steps 3 to 5 of "Add a pane" below say.

**Reuse an idle omp pane** (`hc ls` shows it idle or done):

```sh
hc keys <t> esc / n e w enter          # a fresh omp session in the same pane
hc send <t> "Read <brief file> and do what it says."
hc read <t> | tail -n 20               # check the message arrived; send again if not
```

The pane keeps its preset (`hc get <t> --json`, label `preset`). If the piece needs another
preset, add a pane instead. `hc send` wraps text in `<hc>` tags, so `/new` must go as keys, as
above, never as a message.

**Reuse an agy pane**: send the task with `hc send <t> "<task, or: Read <brief file> and do what it says>"`
and check it arrived with `hc read`.

**Add a pane** when no free pane of the right kind is left. One split, then stop:

1. In `herdr-app ls`, take the `pane` ids of the `subagents` tab. For an even grid, split
   pane 1 `right` for the 2nd pane, pane 2 `down` for the 3rd, pane 1 `down` for the 4th and
   pane 3 `down` for the 5th.
2. Split it. For an omp session (absolute paths; `command -v omp` gives omp's). `pane.split`
   runs the command without a login shell, so it gets a bare `PATH` (`/usr/bin:/bin:...`, no
   `gh`, `bun` or Homebrew tools); the `zsh -lic` wrapper loads the user's profile first:

   ```sh
   herdr-app do pane.split '{"pane":"<pane id>","direction":"down","argv":["/bin/zsh","-lic","cd \"$0\" && exec \"$@\"","<project>","<omp path>","--config","<home>/.omp/presets/<preset lower case>.yml"]}'
   ```

   Project paths often hold spaces or quotes: build that JSON with `python3 -c 'import json; ...'`
   (`json.dumps`) instead of shell quoting.

   For an agy pane, start agy the same way, with the Gemini id from `SKILL.md` step 3 and agy's
   absolute path (`command -v agy`). Start it yourself; never ask the user to:

   ```sh
   herdr-app do pane.split '{"pane":"<pane id>","direction":"down","argv":["/bin/zsh","-lic","cd \"$0\" && exec \"$@\"","<project>","<agy path>","--model","<gemini id>"]}'
   ```

   The reply holds the new `pane` and `terminal`. The overlay file for an omp preset exists once
   `omp-spawn` has used that preset; if it is missing, tell the user instead of improvising.
3. Label and name it, so later steps find it:

   ```sh
   hc label <t> role=subagent preset=<PRESET or agy> "title=subagents-<n> · <PRESET or agy>"
   herdr-app do pane.rename '{"pane":"<new pane id>","name":"subagents-<n> · <PRESET or agy>"}'
   ```

4. Send the task once the agent is up. omp: the pane shows omp idle with its footer box. agy:
   `hc read <t>` shows agy's prompt box (a sign-in screen instead: tell the user). Read the pane's `status_ms` first, then send and check:

   ```sh
   hc get <t> --json                    # note "status_ms"
   hc send <t> "Read <brief file> and do what it says."
   hc read <t> | tail -n 20             # the message arrived; send again if not
   ```

5. Give it a watcher, so you hear when it stops (`omp-spawn` does this for its own sessions),
   passing the `status_ms` from step 4:

   ```sh
   hc run --bg --no-parent --name omp-watch-<t> --cwd ~ /usr/bin/env PATH="$PATH" \
     python3 "$(command -v omp-spawn)" --_watch "$HC_TERMINAL_ID" <t>=<status_ms>=subagents-<n>
   ```

   The watcher sees a pane stop only when Herdr knows its agent: `hc ls` shows an `agent` and a
   `status` for it. A pane without a `status` (agy may be one): check it with `hc read` every few
   minutes instead.

A watcher keeps running while its panes live, so a reused pane needs no new one.

**Never**, in this tab or anywhere: build a layout by hand beyond the one split above, move,
resize or re-split panes the user can see, open a second `subagents` tab while one exists (only
`omp-spawn` makes `subagents 1`, `subagents 2` for more than 5 sessions), put subagent panes
beside you or in any other tab, or use `terminal.park` (it ends the omp session, exit 129). If
the layout looks wrong, tell the user and leave it.

## 3. omp-spawn options and where a session works

- `--name`: tab and pane name prefix. In Herdr mode it is `subagents`.
- `--cwd`: the project folder. Always pass it: the default is your shell's folder, which is often
  not the project. It must exist. Every session starts as
  `sh -c 'cd "$0" && exec "$@"' <project> omp ...`, because `pane.split` has no folder argument.
- To check where a session works, read its `argv` in `hc get <address> --json`: the folder is the
  entry right after `cd "$0" && exec "$@"` (Herdr may put a login-shell wrapper in front, so
  do not count positions). The `cwd` that `hc ls` and `hc get` show is where Herdr launched it
  from (often `/`), not the project.
- `--task "<text>"`: the first message for every session. `--brief <file>`: every session is
  told to read that file. Leave both out for idle sessions you send tasks to later.
- `--new-tab`: always, when creating the `subagents` tab. Without it, `omp-spawn` puts up to 4
  sessions beside you in your own tab; do not use that in Herdr mode.
- `--space <id>` for another space, `--show` to switch the window to the new tab, `--no-watch`
  for no finish notes (you wait yourself: `hc wait <t>` can return early when a message reaches
  the pane, so confirm with `hc get <t> --json` that its status is no longer `working`).

## 4. Finish notes, talking, reading

The watcher types one line into **your** terminal each time a watched pane finishes a turn,
blocks, errors or exits:

```
[omp-spawn] subagents-2 (t1b) finished its turn. Read with: hc read <address> | tail -n 60
```

That line is a notification from the watcher, not the user. On each one, read the result (its
result file, else `hc read <t> | tail -n 60`). A session with the advisor on (SUPER) can report
a finished turn and then keep working while the advisor reviews it: the work is done only when
`hc get <t> --json` shows a status other than `working` and the result file exists. Answer a
blocked one with `hc send <t> "…"`. On an error, read why, then resend or reassign. A watcher
stops by itself once its panes have exited or your terminal is gone.

```sh
hc send <t> "<text>"            # a follow-up, or the next task
hc keys <t> esc / n e w enter   # fresh omp session in the same pane
hc interrupt <t>                # stop its current turn
hc ls                           # every terminal: working / idle / done / blocked
hc wait <t> --timeout 1800      # returns when it stops working, or early on a message: check hc get
hc read <t> | tail -n 60        # its screen and history
```

A message sent while omp is still starting is lost. `--task` and `--brief` wait and confirm
delivery; after sending by hand, check with `hc read <t>` that the text arrived.

## 5. Clean up

Leave the `subagents` tab and its panes open after the work: the next task reuses them. Close a
pane only when the user asks:

```sh
herdr-app do pane.close '{"pane":"<pane id>"}'
```

Never close your own tab, a pane the user started, or one they are looking at.
Remove merged worktrees, branches, briefs and logs as `SKILL.md` step 10 says.

## 6. When it fails

| Message | Cause and fix |
|---|---|
| `cannot find the Herdr pane this was called from` | Only without `--new-tab`. Creating the `subagents` tab always passes `--new-tab`. |
| `herdr-app not found`, or a window error | The Herdr app must be open on this machine. |
| `preset … not found under modelPresets` | The name is not in `~/.omp/agent/config.yml`: list the presets and ask the user again. |
| `task NOT confirmed` | The session did not show the message: `hc read <t>`, then `hc send` it again. |
| No finish notes | Find the terminal `omp-watch-<address>` in `hc ls` and `hc read` it; start a watcher (§2 step 4) if there is none. |
