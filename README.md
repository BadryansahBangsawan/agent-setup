# agent-setup

One rulebook, one owner profile and one shared skill set for **Claude Code**, **omp**, **agy** (Antigravity CLI) and **Command Code**, so every agent you use works the same way, talks to you the way you like, and learns from your corrections.

What you get:

| Piece | Where it goes | What it does |
|---|---|---|
| Master rulebook (`rules/RULES.md`) | `~/.agents/rules/RULES.md` | How agents work: understand → look → plan → act → verify → report → remember, research before answering when unsure and before building a feature, honest reporting, safety, git, shipping (and finding where a project deploys before the first deploy). |
| Persona (`personas/`) | merged into the rulebook | How agents talk to you. `santai-id` = casual Gen Z Indonesian, `plain-en` = plain, friendly English. Add your own. |
| `sync-rules` (`bin/`) | `~/.local/bin/sync-rules` | Generates `~/.claude/CLAUDE.md`, `~/.omp/agent/AGENTS.md`, `~/.gemini/GEMINI.md` and `~/.commandcode/AGENTS.md` from the master, adjusted per agent (only for the agents you have). Any other agent: add `<name> <path of its rules file>` to `~/.agents/rules/targets`. |
| `subagents` skill + `omp-spawn` (`bin/`) | `~/.claude/skills/subagents`, `~/.local/bin/omp-spawn` | When to delegate, to which agent (built-in subagents, omp, agy, Codex, ...; the agent asks you when you did not say), which omp preset or agy model, and how many. The lead agent supervises: it briefs, watches, reviews and merges. In Herdr all subagents of a project share one `subagents` tab whose panes are reused; `omp-spawn` opens the omp workers there and reports when each finishes. |
| `production-patterns` skill (`skills/`) | `~/.claude/skills/production-patterns` | Makes agents apply the production patterns a feature needs (idempotency, locking, ledgers, outbox, timeouts and retries, rate limiting, tenant isolation, field encryption, zero-downtime deploys) and keep out the heavy ones it does not (CQRS, event sourcing, sharding, microservices). |
| Guards, optional (`hooks/`, `--guards`) | `~/.claude/hooks/guard.py` + `~/.claude/settings.json`, `~/.omp/agent/extensions/skill-guard.ts`, `~/.config/git/hooks` | Turns a few rules into hard checks. Claude Code: no `git commit`/`push` before the `verification-before-completion` skill ran, no `--no-verify`, no force-push, no `defaults write -g`, no `npx skills add -y`, a reminder to load `app-completeness` before editing UI files, and Claude attribution off. omp: no frontend edit before `impeccable`, `tdd` or `hyperframes` is read, no `git commit`/`push` before `verification-before-completion`, a one-time reminder for `app-completeness` on UI files and one for the Skills table on the first code edit. Git, for every agent: a [gitleaks](https://github.com/gitleaks/gitleaks) secret scan before each commit and no AI attribution in commit messages, while each repository's own hooks still run. |
| `app-completeness` skill (`skills/`) | `~/.claude/skills/app-completeness` | Makes agents finish what they build: a catalogue of the standard behaviours users expect per building block (sidebar toggle and mobile drawer, loading/empty/error states, form errors and double-submit guard, dialog focus, confirm or undo for deletes, 404 pages, titles and meta, phone layout) and a required click-through with `playwright-cli` at desktop and phone size before UI work is called done. |
| `category-conventions` skill (`skills/`) | `~/.claude/skills/category-conventions` | Puts every page, menu item and action where users of this kind of product expect it. Before building or reviewing navigation, agents name the user's main job and the product's deliverable, read how 3 to 5 products of the same category lay out their menus (from source, docs or Mobbin, with sources), count the conventions, and follow them: a top task is never made harder to reach than in the peers unless the request or spec asks, and the deliverable (an API key, a link, a code) never lives only in Settings. |
| Owner profile (`skills/owner-profile/`) | `~/.claude/skills/owner-profile` | A template about **you**. On first use the agent interviews you and fills it in. It does not rewrite itself afterwards: you edit it when something should change. |
| 28 more skills (`skills.tsv`) | `~/.claude/skills`, linked into omp, agy and Command Code | Fetched from their original authors (MIT / Apache-2.0), not copied into this repo. |

## Quick start: let your AI agent do it

Open the coding agent you use (any agent that can run shell commands: Claude Code, omp, agy, Command Code, Codex, OpenCode, Gemini CLI, Cursor, ...) and paste this prompt. It works out which agents you have and sets up the ones you use.

````text
You are going to install "agent-setup" on my computer: https://github.com/BadryansahBangsawan/agent-setup
It gives every coding agent I use one shared rulebook and one shared skill set. Do not assume
which agents I use: find out, and set up only the ones I choose.

Follow these steps in order. Do not skip a step, and do not guess.

RULES FOR YOU
- Talk to me in the language I write in.
- If you are not sure about anything (a path, a tool, an option, whether something already exists,
  what I would prefer), STOP and ask me one short question. Offer choices when you can.
  Asking is always better than guessing.
- Never delete anything. Before you replace or move a file that already exists, show me what it is
  and ask me; move old files into ~/.agent-setup-backup/<date>/ (keeping their path under my home).
- Never print secrets, API keys or tokens.
- If a command fails, show me the error and ask me what to do. Do not invent a workaround.

HOW THE SETUP WORKS (read this first)
- Skills: ONE shared folder, `~/.claude/skills`, even if I do not use Claude Code (it is only the
  folder name). Every agent sees that folder through a link, so a skill exists once.
- Rules: ONE master file, `~/.agents/rules/RULES.md`. `sync-rules` writes each agent's own global
  rules file from it. Never edit the generated files; edit the master and run `sync-rules`.
- install.sh wires these agents by itself when they are installed: Claude Code (`~/.claude`),
  omp (`~/.omp`), agy (`~/.gemini`), Command Code (`~/.commandcode`). Any other agent is wired
  by you in step 4.

STEP 1 - Check my machine and tell me what you found
- My operating system. install.sh needs bash, git and python3. On Windows this means WSL or
  Git Bash; if I have neither, stop and ask me.
- Whether git and python3 are installed (`git --version`, `python3 --version`).
- Which coding agents are installed. Check at least: Claude Code (`claude`, ~/.claude),
  omp (`omp`, ~/.omp), agy (`agy`, ~/.gemini/antigravity-cli), Command Code (`commandcode`,
  ~/.commandcode), Codex (`codex`, ~/.codex), OpenCode (`opencode`, ~/.config/opencode),
  Gemini CLI (`gemini`), Cursor (~/.cursor), and any other agent I name.
- For each agent found: its global rules file (if it exists) and the skills it already has.
  Look in every folder agents read skills from: ~/.claude/skills, ~/.omp/agent/skills,
  ~/.omp/agent/managed-skills, ~/.gemini/config/skills, ~/.gemini/skills, ~/.agents/skills,
  ~/.agent/skills, ~/.codex/skills, ~/.config/opencode/skills, ~/.commandcode/skills, and the
  skills folder of any other agent found. Also list plugins that bring their own skills (Claude
  Code: `claude plugin list`, or ~/.claude/plugins/installed_plugins.json if Claude Code is gone;
  agy: ~/.gemini/config/plugins/*/skills; omp: ~/.omp/plugins).
Show me a short table: agent, installed or not, its rules file, how many skills it has.

STEP 2 - Ask me before installing
Ask me these, one at a time:
1. Which of the agents you found I actually use. Set up only those.
2. If I already have skills, rules or skill plugins: switch fully to this setup (`--clean`), or keep
   them next to it? `--clean` moves every skill that is not part of this setup, and my old
   `~/.agents/rules/RULES.md`, into `~/.agent-setup-backup/<date>/`, turns off Claude Code plugins
   that ship skills, and refreshes all skills. It empties the other agents' skill folders listed in
   step 1 (folders that are links are left alone), so any agent you wire in step 4 gets its skills
   back through the shared folder. Show me what it would move before I answer. Without `--clean`
   my old skills keep showing up next to the new ones.
3. Which persona: `santai-id` (casual Gen Z Indonesian) or `plain-en` (plain English), or my own.
4. If an agent I use already has a global rules file: it is backed up as `<file>.bak-<date>` and
   replaced by the generated rulebook. Is that OK? If I want to keep my own rules, offer to merge
   them into `~/.agents/rules/RULES.md` after the install.
5. Skip this if I chose `--clean`: if I already have skills with the same names as in
   `skills.tsv`, keep mine (default) or replace them with the upstream versions (`--update-skills`)?
6. The guards (`--guards`), explained in plain words: global git hooks (git `core.hooksPath`) for
   every repository on this computer, which scan each commit for secrets with gitleaks and reject
   AI attribution lines; plus, only for the agents I use, a Claude Code hook (no commit or push
   before the verification skill, no skipping git hooks, no force-push, no global macOS
   `defaults write`) and an omp extension (no frontend edit or commit before the required skill).
   If `core.hooksPath` is already set, the git part is skipped. Default: no, unless I say yes.

STEP 3 - Install
- Clone the repo into a folder I agree on (suggest `~/agent-setup`):
  `git clone https://github.com/BadryansahBangsawan/agent-setup.git ~/agent-setup`
- Read `install.sh` before running it, and tell me in 3 lines what it will do.
- Run: `cd ~/agent-setup && ./install.sh --persona <my choice>` (add `--clean`, `--update-skills`
  and `--guards` only if I asked for them). It downloads 28 skills from GitHub and can take a few
  minutes. If I chose the guards and `gitleaks` is missing, offer to install it
  (`brew install gitleaks` on macOS).
- If `~/.local/bin` is not on my PATH, tell me and offer to add it to my shell profile.
- If I use omp with the Herdr terminal app: the `subagents` skill's `omp-spawn` needs omp presets
  named POWER-1, POWER-2 and SUPER-1 under `modelPresets` in `~/.omp/agent/config.yml`. If they are
  missing, ask me which models I want and help me add them. Do not pick models for me.

STEP 4 - Wire every other agent I use (one that install.sh does not handle)
For each one:
a. Find in its official documentation where it reads (1) global, user-level instructions and
   (2) user-level skills (folders with a SKILL.md). Show me the doc links. If you cannot find
   them, ask me; do not guess paths.
b. Rules: add a line `<name> <path of its global rules file>` to `~/.agents/rules/targets`
   (example: `codex ~/.codex/AGENTS.md`), then run `sync-rules`. It backs up a file it did not write.
c. Skills: if the agent reads a skills folder, make it show `~/.claude/skills`. Move what is in
   that folder now to the backup first (ask me unless I chose `--clean`). Prefer replacing the
   whole folder with ONE link to `~/.claude/skills`: some agents skip skill folders that are
   links, so a folder of per-skill links can hide every skill. If it already reads a folder that
   another agent here shares (such as ~/.agents/skills), linking that one folder is enough.
   If the agent has no skills support, tell me: it gets the rules only.
d. Prove it: use the agent's own skill list (a command like /skills, or a non-interactive run) to
   confirm it lists the setup's skills. If you cannot check, say so plainly.

STEP 5 - Check that it worked
- `sync-rules --check` (or `~/.local/bin/sync-rules --check`): every line `ok` or `skipped`,
  exit code 0, and there is a line for every agent I use.
- Every folder in `~/.claude/skills` has a `SKILL.md`.
- For every agent I use, its skills folder shows the setup's skills: omp and agy hold per-skill
  links to `~/.claude/skills` (`~/.omp/agent/skills`, `~/.gemini/config/skills`); Command Code's
  `~/.commandcode/skills` is ONE link to `~/.claude/skills`; agents from step 4 as you set them up.
- If I chose `--clean`: `~/.claude/skills` holds only this setup's skills (the repo's `skills/`
  folder and `skills.tsv`, plus `owner-profile`, and Claude.ai's `synced` if I use Claude Code),
  the other skill folders from step 1 are empty or links to the shared folder (dot folders such as
  Codex's `.system` may stay), and no plugin that ships skills is still on.
- If I chose the guards: `git config --global core.hooksPath` prints the full path of
  `~/.config/git/hooks`; with Claude Code,
  `echo '{"tool_name":"Bash","tool_input":{"command":"git commit --no-verify"}}' | python3 ~/.claude/hooks/guard.py`
  prints a `deny` decision; with omp, `~/.omp/agent/extensions/skill-guard.ts` exists.
Show me the results. If anything failed, show the exact output and ask me what to do.

STEP 6 - Fill in my owner profile
- Open `~/.claude/skills/owner-profile/SKILL.md` and follow its section 0: interview me one
  question at a time and fill in the profile. Do not invent answers; if I skip a question,
  leave that TODO in place.

STEP 7 - Report
Tell me: which agents are set up and how, what was installed, what was backed up or moved (with
paths, including `~/.agent-setup-backup/<date>/`), which plugins were turned off, what you
skipped, anything that failed, and that I must restart every agent I use so it loads the new
rules and skills.
````

## Update: get the newest version

Already installed and want the latest changes? Paste this into your agent:

````text
Update my "agent-setup" install (https://github.com/BadryansahBangsawan/agent-setup) to the
newest version.

RULES FOR YOU
- Talk to me in the language I write in.
- If you are not sure about anything, STOP and ask me one short question with choices.
  Never guess.
- Before you overwrite or delete anything, show me what it is and ask me.
- Never touch my owner profile (~/.claude/skills/owner-profile): it holds my own answers.
- Never print secrets, API keys or tokens.
- If a command fails, show me the exact error and ask me what to do.

STEP 1 - Find the repo and see what changed
- Find where I cloned agent-setup (probably ~/agent-setup). If you cannot find it, ask me.
- If `git -C <repo> status --short` shows local changes, show them and ask me what to do
  before you continue.
- Save the current commit: `OLD=$(git -C <repo> rev-parse HEAD)`.
- Run `git -C <repo> pull`, then show me the new commits: `git -C <repo> log --oneline $OLD..HEAD`.
  If there are none, tell me I am already up to date and stop.

STEP 2 - Update scripts and skills
- Ask me: "Update the skills to the newest versions too? (Recommended: yes)". Explain that this
  replaces the skill folders in ~/.claude/skills with the newest versions, except my
  owner-profile, so any edits I made to those skill folders by hand are lost.
- Run `cd <repo> && ./install.sh --update-skills` if I said yes, or `./install.sh` if I said no.
  It always updates `sync-rules` and `omp-spawn`, and never changes my RULES.md or owner profile.
- If `~/.claude/hooks/guard.py` exists, I installed the guards before: add `--guards` so they are
  updated too. If it does not exist, ask me whether I want them now (explain them as in the
  install prompt; default no).

STEP 3 - Remove what was renamed
- If `~/.claude/skills/omp-subagents` exists, it is the old name of the `subagents` skill. Ask me,
  then remove it and its links: `~/.omp/agent/skills/omp-subagents` and
  `~/.gemini/config/skills/omp-subagents` (only the links, if they exist).

STEP 4 - Bring the rule changes into my rulebook
The installer never changes my `~/.agents/rules/RULES.md`, because I may have edited it.
- Show me what changed in the template: `git -C <repo> diff $OLD..HEAD -- rules/RULES.md personas/`.
  If nothing changed, skip to step 5.
- Apply the same changes to my `~/.agents/rules/RULES.md`, keeping my own edits. Show me the
  result before you save. If a change conflicts with something I wrote, ask me which to keep.
- Run `sync-rules` (or `~/.local/bin/sync-rules`).

STEP 5 - Check
- `sync-rules --check`: every line says `ok` or `skipped`, exit code 0.
- Every folder in `~/.claude/skills` has a `SKILL.md`.
- If omp or agy is installed, the folders in `~/.omp/agent/skills` and
  `~/.gemini/config/skills` are links to `~/.claude/skills`; add any that are missing.
- If Command Code is installed, `~/.commandcode/skills` is one link to `~/.claude/skills`.
- Agents I wired by hand (listed in `~/.agents/rules/targets`): `sync-rules --check` has an `ok`
  line for each, and each one's skills folder still shows `~/.claude/skills`.
- If I started using a new agent since the install, offer to wire it as step 4 of the install
  prompt says (official docs for its rules and skills paths, a line in
  `~/.agents/rules/targets`, its skills folder as one link to `~/.claude/skills`).
Show me the results.

STEP 6 - Report
Tell me which commits came in, what was updated, what you changed in RULES.md, what you removed,
anything you skipped or that failed, and that I should restart my agents.
````

## Manual install

```bash
git clone https://github.com/BadryansahBangsawan/agent-setup.git ~/agent-setup
cd ~/agent-setup
./install.sh                      # asks which persona
./install.sh --persona santai-id  # or choose directly
./install.sh --guards             # optional: Claude Code and omp guards + global git hooks
./install.sh --clean              # switch fully: move old skills and rules out of the way
```

Then open your agent and say **"set up my owner profile"**. Needs `bash`, `git` and `python3`.

The installer is safe to run again: it keeps an existing `RULES.md`, owner profile and skills, and backs up any `CLAUDE.md` / `AGENTS.md` / `GEMINI.md` that `sync-rules` did not write. Add `--update-skills` to refresh the upstream skills.

Coming from another setup (other skill packs, superpowers, your own rules) and want only this one? Use `--clean`. It moves every skill that is not part of this setup out of all the folders Claude Code, omp and agy read skills from (`~/.claude/skills`, `~/.omp/agent/skills`, `~/.gemini/config/skills`, `~/.gemini/skills`, `~/.agents/skills`, `~/.agent/skills`, `~/.codex/skills`, `~/.config/opencode/skills`, omp's auto-learned `~/.omp/agent/managed-skills`, Command Code's `~/.commandcode/skills`), plus your old `RULES.md`, into `~/.agent-setup-backup/<date>/`. It also disables Claude Code plugins that ship their own skills (omp loads those too; `claude plugin enable <id>` undoes it; without Claude Code installed it sets them to `false` under `enabledPlugins` in `~/.claude/settings.json`, which omp honours) and refreshes every skill to the upstream version. Your `owner-profile`, Claude.ai's `synced` folder and dot folders such as Codex's `.system` stay. Nothing is deleted: to bring a file back, move it to the same path under your home folder. Skills inside a project (`<repo>/.claude/skills`) are not touched.

## Daily use

- **Change a rule:** edit `~/.agents/rules/RULES.md`, then run `sync-rules`. Never edit the generated `CLAUDE.md` / `AGENTS.md` / `GEMINI.md`; they are overwritten.
- **Per-agent wording:** in the master, `{{key}}` is replaced per agent (see the table in `bin/sync-rules`), and `[[omp]]...[[/omp]]` keeps text only for the listed agents (`claude`, `omp`, `agy`, `commandcode`; agents from `~/.agents/rules/targets` get neutral wording).
- **Check for drift:** `sync-rules --check` exits 1 if a generated file was edited by hand.
- **Profile:** when you correct an agent, it writes the lesson into `owner-profile` so every agent learns it.

## Subagents

The `subagents` skill decides when to delegate, asks which agent to use when you did not say
(built-in subagents, omp, agy, Codex, ...), and starts as many as the work needs.

For omp, `omp-spawn` needs [omp](https://github.com/can1357/oh-my-pi) and the Herdr terminal app. Define three presets under `modelPresets` in `~/.omp/agent/config.yml`: `POWER-1` and `POWER-2` (everyday workers) and `SUPER-1` (stronger planner/advisor). Then `omp-spawn 2 --new-tab --name subagents --cwd "<project>" --task "..."` opens two workers in a new tab named `subagents`, both working in that project folder (always pass `--cwd`; the default is your current folder). Agents keep that tab and reuse its panes for the next task. Details: `skills/subagents/references/omp.md`.

For agy as a subagent, agy's print mode cannot answer its own approval prompts, so set `"toolPermission": "always-proceed"` in `~/.gemini/antigravity-cli/settings.json` (the same as `--dangerously-skip-permissions`; see agy's `docs/permissions.md`). Without it, an agy subagent waits on the first command until its timeout.

## Before you rely on it

- The **Shipping** section lets agents commit, push, merge and deploy without asking once checks pass. Remove or soften it in `RULES.md` if you want to approve every push.
- The rulebook forbids AI attribution in commits (no `Co-Authored-By` lines). Delete that line if you want it, and with `--guards` also the `commit-msg` block in `~/.config/git/hooks/_dispatch` and the `attribution` key in `~/.claude/settings.json`.
- With `--guards`, Claude Code cannot commit or push until it has loaded the `verification-before-completion` skill in that session. If it is blocked, it is told why. To map SSH hosts to a skill that must be loaded first, add `~/.claude/hooks/guard.json` with `{"ssh_skills": {"<host regex>": "<skill name>"}}`. In omp the same checks come from `~/.omp/agent/extensions/skill-guard.ts` (turn it off for one run with `OMP_SKILL_GUARD=0`; blocks are logged to `~/.omp/agent/skill-guard.log`). A hook "ask" is not documented to prompt in `bypassPermissions` mode, so risky commands are denied outright and you run them yourself with `! <command>`.
- The `owner-profile` you fill in is personal. Don't publish it.

## Skills

| Skill | From | License |
|---|---|---|
| code-review, codebase-design, diagnosing-bugs, improve-codebase-architecture, tdd, grilling, domain-modeling, to-spec | [mattpocock/skills](https://github.com/mattpocock/skills) | MIT |
| architecture-review | [getsentry/warden](https://github.com/getsentry/warden) | Apache-2.0 |
| cloudflare, web-perf | [cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 |
| hono | [honojs/skills](https://github.com/honojs/skills) | MIT |
| tanstack-query-best-practices | [deckardger/tanstack-agent-skills](https://github.com/deckardger/tanstack-agent-skills) | MIT |
| playwright-cli | [microsoft/playwright-cli](https://github.com/microsoft/playwright-cli) | Apache-2.0 |
| navigation-3, jetpack-compose-performance, r8-analyzer, anr-audit-and-fix | [android/skills](https://github.com/android/skills) | Apache-2.0 |
| mcp-builder | [anthropics/skills](https://github.com/anthropics/skills) | Apache-2.0 |
| documentation-and-adrs | [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | MIT |
| verification-before-completion, using-git-worktrees | [obra/superpowers](https://github.com/obra/superpowers) | MIT |
| find-skills | [vercel-labs/skills](https://github.com/vercel-labs/skills) | MIT |
| impeccable | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) | Apache-2.0 |
| hyperframes | [heygen-com/hyperframes](https://github.com/heygen-com/hyperframes) | Apache-2.0 |
| frontend-slides | [zarazhangrui/frontend-slides](https://github.com/zarazhangrui/frontend-slides) | MIT |
| logo-design | [kaankiziltug/logo-design-skill](https://github.com/kaankiziltug/logo-design-skill) | MIT |
| security-audit | [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) | MIT |
| rust-anything | [erkamyaman/rust-anything](https://github.com/erkamyaman/rust-anything) (the skill drives its CLI: `brew install erkamyaman/tap/rust-anything` or `cargo install rust-anything`) | MIT |

The skills are downloaded from these repositories at install time and keep their own licenses. To add or remove one, edit `skills.tsv` and the Skills table in `rules/RULES.md`.

The browser check in `app-completeness` drives `playwright-cli`, which uses Google Chrome by default. Without Chrome, run `playwright-cli install-browser chromium` once and add `export PLAYWRIGHT_MCP_BROWSER=chromium` to your shell profile (`~/.zshenv` and `~/.bashrc`).

TanStack Start and TanStack Router have no global skill here: their official skills ship inside the npm packages, matched to the installed version, and the rulebook tells agents to load them with [TanStack Intent](https://tanstack.com/intent) (`bunx @tanstack/intent@latest list`). Plain `install.sh` does not remove a skill dropped from `skills.tsv`: remove its folder from `~/.claude/skills` and its links in omp and agy by hand, or run `install.sh --clean`, which moves it to the backup folder (and also replaces your `RULES.md`).

## License

MIT for the files in this repository (rulebook, personas, `sync-rules`, `omp-spawn`, `install.sh`, guard and git hooks, owner-profile template, subagents, production-patterns, app-completeness and category-conventions skills). See [LICENSE](LICENSE).
