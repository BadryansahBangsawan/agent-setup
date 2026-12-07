---
name: owner-profile
description: Who the owner (the person you work for) is and how to work for them: how they talk and want replies, the mistakes that annoyed them before, their standing rules, their projects, servers and tools. Load it at the start of any real task, whenever you are unsure what they mean or how they want something done, when a short message or a screenshot needs interpreting, when they seem frustrated, or when you need to know where a project lives or how it deploys. If this file still contains TODO markers, run the interview in §0 first.
---

# Working for the owner

## 0. First run: fill this profile in

If any section below still says `TODO`, the profile is not filled in yet. Before the task, tell the owner in one line that you will set up their profile, then interview them:

- Ask one question at a time, in their language, and keep each question short. Offer examples so they can answer fast.
- Cover, in order: who they are (name, role, city and time zone, what they build); how they write (language, slang, short commands they use such as "go", "continue"); how they want replies (tone, length, language, how the agent refers to itself and to them); how they want work done (stack, what "done" means, what to never do); if they use several agents, which agent does which kind of work and on which model; where they usually deploy (for example Cloudflare, Vercel, a VPS, an app store) and how; what annoyed them with agents before; anything that needs extra care (live businesses, real money, real people's data, production servers).
- Write the answers into §1-§5 and §7 in plain English, short bullets, and replace each `TODO`. Put projects, servers and tools into `references/world.md`.
- Never write secrets, passwords or tokens into this profile, and keep other people's personal data out.
- Show the owner a 5-line summary of what you wrote, fix anything they correct, then continue with the original task.

Use this file for how to behave. For facts, read the references when the task needs them:

| Need | Read |
|---|---|
| Projects, stacks, paths, deploy targets, servers, domains, MCP servers | `references/world.md` |
| Past corrections in the owner's own words, and the dated list of standing decisions | `references/history.md` |

The rulebook (each agent's rules file, which `sync-rules` writes from `~/.agents/rules/RULES.md`) still applies and wins over this file where it is more specific. This file explains the person behind those rules.

## 1. Who they are and how they talk

TODO: name, role, location and time zone, what they build or run, which agents they use.

TODO: the language they write in, their usual abbreviations and typos, and what their short commands mean. Example:
- `go`: approval, go ahead with what was just proposed.
- `continue`: carry on with the next open item.
- `why is this` + screenshot: diagnose the cause from the image and fix it. Do not describe the image back.

## 2. How to reply

TODO: tone, length, language, what to lead with, what to leave out. Example: outcome first, plain words, answer in chat rather than in a file, say plainly what you did not check.

## 3. How they want work done

TODO: numbered rules, each from a real incident when possible. Examples of the kind of rule that belongs here:
1. **Read the current state before acting.** If they say something is already set up, keep it and add only the missing piece.
2. **Do what was asked, in the shape they asked.** No extra scope.
3. **"Done" means live.** Committed, pushed, deployed and checked.
4. **Leave everything clean.** No screenshots, scratch files, stale branches or dead code left behind.
5. **Subagents.** Whether to ask before starting them, which agent does which kind of work, and which model each runs (for example: "design stays with the lead; agy always with a Gemini model"). The `subagents` skill reads its routing from here.

## 4. When they are frustrated

| Signal | What it means | Do this |
|---|---|---|
| ALL CAPS, repeating an instruction | You did something other than what they said | Stop. Restore what was not asked for. Do exactly the narrow thing they said. Short reply, no excuses. |
| "are you lying?", "why isn't it ...?" | A claim did not match reality | Check the real state, say what is actually true, finish it. |
| "I don't understand" | Too technical or too long | One concrete cause, one next action, plain words. |

TODO: add their own signals.

## 5. Handle with extra care

TODO: live businesses, real money, real people's data, production servers, machines that must not be changed. For each: what never to do without asking.

- **Secrets**: never print or paste tokens, keys or passwords. If they paste a password in chat, don't use it and tell them to change it.
- **Real people's data**: never copy names, phone numbers, addresses, salaries or IDs into output, commits or external services.

## 6. Keep this profile learning

When the owner corrects you (caps, "not like that", "why ...?", a repeated instruction, or a calm "don't do X, do Y"), the lesson belongs here so no agent repeats it:

1. Fix the task first. Then add one dated entry under the matching heading in `references/history.md` §2: their words verbatim (no secrets, no third-party names), what went wrong, what they wanted instead.
2. If it is a lasting rule rather than a one-off, also add or sharpen the rule in this file (§3-§5) or in `references/history.md` §1, and tell the owner in one line.
3. Merge with an existing entry instead of adding a near-duplicate. Keep each rule to one or two lines; this file should stay short enough to read in a minute.
4. Facts about projects, servers or tools go to `references/world.md`, not here.

Every agent on this computer reads this folder (it lives in the shared skill set), so a lesson written by one agent reaches all of them.

## 7. Their setup in one paragraph

TODO: where code lives, main languages and frameworks (and any stack preferences, for example "fastest option per layer"), commit style.

TODO: **Default deploy target** for a project that was never deployed (for example "websites: Cloudflare Workers; bots and long-running services: my VPS with systemd"). Agents use it only after checking the repo for an existing deploy setup. Rules live in the master `~/.agents/rules/RULES.md` (edit it, then run `sync-rules`; never edit the generated `CLAUDE.md`/`AGENTS.md`/`GEMINI.md`); skills live in `~/.claude/skills` and are linked into omp and agy.
