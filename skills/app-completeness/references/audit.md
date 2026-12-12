# Auditing an existing app

Read this when the user asks to audit, review or "deep scan" an app that already exists, or says
its UX, hierarchy, UI or flows are a mess. It is the method that took a live workforce app from
broken to production-ready (2026-12). The audit itself changes nothing: it finds, proves and
sorts. Fixes come after, each through the normal steps of `SKILL.md`.

## 1. Set up

- Run the app locally against a local backend with **seeded fake data**. Never audit with real
  people's data; when live data matters (who uses what), read aggregates only, never names,
  phones or emails.
- List what to cover from the code, not from memory:
  - **every route** (the router's route files);
  - **every role** and the permission differences between them (the permission model);
  - **sizes**: phone 390×844, tablet if the app supports it, desktop 1440×900;
  - **themes**: light and dark, if the app has dark mode.
- Name the areas (auth and onboarding, the core flow, money, people, settings, reports, admin
  console, ...). One area is one piece of work, and one subagent if the user approved subagents
  (`subagents`).

## 2. Screen pass: how it looks and reads

Screenshot every screen at every size and theme, for each role whose screen differs (a
temporary folder, never the repo). For each screen, list what is wrong in plain words under the
same headings:

- **Hierarchy**: what is most important, and does it look it? Competing titles, too many sizes.
- **Alignment**: against `visual-rules.md` §1.
- **Density**: wasted space, cramped rows, content stretched across a wide desktop.
- **Navigation**: can a user tell where they are and get back? Peer conventions:
  `placement.md`.
- **States**: loading, empty, error, offline, no permission, long data (long names, big
  amounts, 300 rows), success feedback; one pattern each (`visual-rules.md` §2).
- **Readability**: type roles, contrast, touch targets (`visual-rules.md` §3-4); dark theme
  (§5).
- **Copy**: unclear labels, technical messages reaching users, icons without labels.

## 3. Feature walk: how it works

Walk each area end to end **as each role**, at phone and desktop. Report:

- unclear UX and dead ends (a screen with no way forward, a form that can never be saved);
- missing or wrong states;
- inconsistent behaviour between screens doing the same thing;
- wrong permissions: the UI shows what the server refuses, or hides what the role may do;
- flawed or broken logic: wrong numbers, double records on retry, stale data after a change.

## 4. One finding, one format

```
<area> F<n>: <one-line title>
Severity: critical | high | medium | low
Kind: UX | logic | permission | copy
Where: <role>, <size>, <theme>; <file:line>
Repro: <numbered steps from a fresh session>
Expected / actual: <one line each>
Proposed fix: <one or two lines>
```

- **critical**: data loss, wrong money, a security hole, or the app unusable for a role.
- **high**: a core task blocked or giving a wrong result for some role.
- **medium**: a task is confusing or harder than it should be; a missing state.
- **low**: polish.

A measurement (contrast ratio, pixel size, request count) says who measured it and how.

## 5. Prove the findings

Before acting on any finding, check it as `subagents` step 8 says for audit results: every
`file:line` and quoted string checked by script, every high or critical finding read in the
code, a bug reproduced before it is fixed. Measurements you did not re-run stay labelled as the
auditor's.

## 6. Sort and report

Put every proven finding in exactly one bucket, and report them in this order:

| Bucket | What happens |
|---|---|
| **Fix now** | Logic and permission bugs that are clear and safe: a test that fails on the old code, then the fix, one commit or PR each. A bug that touches money, stock, retries or double submits, permissions or personal data is fixed with the pattern `production-patterns` names for it, and its proving test. |
| **Protected, report only** | Anything in logic the user marked as untouchable (a core business rule): report it, change nothing. |
| **Needs the user's decision** | A table: finding, the question, your recommendation. |
| **Queued bugs** | Real bugs not fixed yet, each with its finding ID. |
| **Into the redesign** | UX, layout, copy and state findings, fixed screen by screen in the redesign, not as separate patches. |

Never delete a feature because a finding calls it bad UX: replace it with something clear, or ask.
Write the full list where the project keeps such notes (for example `docs/research/` or
`docs/audit/`), and give the user the summary, the counts per severity and the decision table in
chat.
