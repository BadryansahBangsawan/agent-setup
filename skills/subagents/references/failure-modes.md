# What can go wrong with subagents, and what you do

Read this when something happens that `SKILL.md` step 7 does not cover. Find the row, do what
it says, and note it in your ledger. "Tell the user" means one plain line in their language:
what happened, what you did, what they must decide (if anything).

## Before you start

| What happens | What you do |
|---|---|
| The user asked for subagents, but the work does not split into independent pieces | Say so and propose fewer (often one, or none). Do not invent pieces to fill the count. |
| `omp-spawn --status` shows another lead's subagents in this project | Leave them alone. If your pieces touch the same files, tell the user and ask whether to wait. |
| The user wants visible subagents but `HC_TERMINAL_ID` is empty | Visible is impossible outside Herdr: say so and run headless. |
| The agent is not installed, not signed in (agy sign-in screen), or its provider fails (HTTP 401, expired MCP token) | Tell the user. Never sign in, switch accounts or change keys yourself. |
| The quota is nearly used up, or the user asks for many sessions | Say what it costs before starting (about 0.5 GB of memory per omp session, plus quota). |
| The repo has uncommitted changes that are not yours | A worktree starts from the last commit and does not see them. Ask the user whose they are before you base work on them. |
| Several subagents will run dev servers or test databases | Give each its own port or database name in its brief. |
| Each worktree needs its dependencies | Say in the brief to install them inside its worktree with the project's package manager. |

## While they run

| What happens | What you do |
|---|---|
| It asks a question or shows `BLOCKED` | Answer from the brief, the code or the rules (visible: `hc send`). Ask the user only when the answer is truly theirs. |
| It waits on an approval prompt | Visible: answer it if the action is inside its brief; refuse it otherwise. Headless print mode cannot answer: restart it with the permission setting `SKILL.md` step 6 names. |
| It tries the same failing fix three times, or goes in circles | Interrupt it. The piece or the design is wrong, not the last guess: rethink the piece, tell the user, then restart it with a better brief or take a different approach. |
| No new output for 10 minutes and it is not running a long command | Stuck: read the end of its pane or log, interrupt it, restart once with a smaller piece. |
| Quota, rate limit or model error | Retry once. Then tell the user and ask: wait, switch preset/model/agent, or stop. |
| Its context was compacted and it lost track | `/new` in the same pane (omp), then send the brief plus "your progress so far is in <result file>". |
| It edits files outside its brief, or starts the next milestone | Tell it to stop that. Restore files outside its brief; keep next-milestone work out of the merge until that milestone's gate. |
| Two subagents edit the same file | Stop the later one. Merge the first (`SKILL.md` step 9), then have the other redo its piece on top. |
| It adds dependencies or changes lockfiles, CI or config it was not asked to | Keep the change only if its piece really needs it and it says why; otherwise restore it. |
| It runs something destructive (`rm -rf`, `git reset --hard`, force push, dropping tables, deleting data) | Interrupt it at once. Check what was lost, restore what you can from git, and tell the user straight. |
| It touches production: deploys, runs a migration on live data, sends real messages or emails | Interrupt it at once and tell the user. A subagent never ships (`SKILL.md` step 9). |
| It pushed, merged, deployed or edited the project's docs | Tell the user. Do not undo a push with a force push without asking. Restore doc edits and take its notes for the docs you write. |
| A secret shows up in its pane, log or diff | Do not copy it anywhere. If it reached a commit, a log file or a remote, tell the user so they can rotate it. |
| The user types into a subagent's pane | The user is steering it. Do not override their message; read it and adjust your plan. |
| The user closes a subagent's pane | Do not restart it without asking. Ask whether that piece still matters. |
| The watcher says one was "closed or crashed while working" | Same as above if the user closed it. If it crashed, read the end of its pane and restart it once. |
| No finish notes arrive | Find the terminal `omp-watch-<address>` in `hc ls`. If it is gone, check the subagents with `hc get <t> --json` from time to time instead. |
| The Mac gets slow or runs low on memory | Do not start more. Let the running ones finish, then continue with fewer. |
| Your own context was compacted, or the user says "lanjutkan" | Read your ledger and the plan file first, then `omp-spawn --status`. Do not restart work that is already running. |
| You feel like coding a piece yourself while they run | Do not. Supervise: answer, check, merge. Give the piece to a subagent. |

## When one says it is finished

| What happens | What you do |
|---|---|
| `DONE`, but checklist items are open or missing from the result | Not done. Send back the list of open items. |
| No result file, or no `DONE`/`BLOCKED` line | Not done. Read the end of its log to see why. |
| Its checks pass for it but fail when you rerun them | Not done. Send it the exact output. |
| Tests were deleted, skipped, loosened, or snapshots updated to go green | Reject. A test may not be changed to hide a failure (rulebook, Tests). Send it back. |
| `TODO`, `FIXME`, stubs, mock or hard-coded data, debug output in the diff | Each is an open item. Send them back. |
| The result says "no doc change", but the behaviour changed | You decide the docs from the diff anyway (`SKILL.md` step 9). |
| Its branch is behind the task branch | Merge the task branch into it (or rebase it if it was never pushed) and rerun the checks before you merge it. |
| A reviewer reports problems | Check each one in the code. Fix the real ones, drop the wrong ones, and say which you dropped and why. |
| Merge conflict, or checks fail after a merge | `SKILL.md` step 9, items 5 and 6. |

## Closing

| What happens | What you do |
|---|---|
| The work is merged or read | `omp-spawn --close --cwd "<project>"` (visible) or `kill` your PIDs from the ledger (headless). Send no thanks or goodbyes: each gets a reply that wakes you. |
| A note arrives after you closed them | Old news. Do not answer it or read the closed pane. |
| Some subagents belong to another lead | Leave them running. Mention them to the user if they matter. |
| A headless process is still running after the work | Kill it by the PID in your ledger. Check `ps` for leftovers it started in the project (dev servers, watchers). |
| A worktree or branch still holds work that was not merged | Keep it and say so in the report. Remove only merged ones. |
| Briefs, logs, screenshots | Remove them once your report is written, unless the user wants them. |
