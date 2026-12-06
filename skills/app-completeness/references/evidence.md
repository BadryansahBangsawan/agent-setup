# Why this skill exists: what AI agents leave out

Research note, 2026-12-06. It covers what AI coding agents (Claude Code, Cursor, Copilot, Lovable, Bolt, v0, Replit Agent) repeatedly get wrong when they build apps. Each number was checked against its source. Read this file when you change the skill, not during normal use.

## Root causes

- **Unstated requirements are guessed, badly.** LLMs infer requirements the prompt leaves out only about 41% of the time, and that behaviour is fragile across model and prompt changes. Source: Yang et al., "What Prompts Don't Say" (CMU, ACL Findings 2026), https://arxiv.org/abs/2505.13360
- **Literal instruction following.** Anthropic's prompting guide says newer Claude models do what is asked. If you want more than that ("above and beyond", more features and interactions), you have to ask for it explicitly. Source: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices
- **Done without end-to-end testing.** Anthropic observed Claude marking features complete without proper testing. Results improved once it was told to use browser automation and test "as a human user would". Source: https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents

## UI failures seen in generated apps

| Failure | Evidence |
|---|---|
| Happy path only: no loading, empty, error or permission states | A review of three Claude-generated screens found 0 of 3 passed, and 2 had no empty or failed state. https://www.crazydes.com/ux-blog/ai-generated-ui-review-checklist |
| Controls that render but do nothing (a filter that does not filter, a Save button with no action) | https://www.inbuild.io/blog/ai-dashboard-builders-compared |
| Destructive actions with only the browser `confirm()`, no undo, or no confirmation at all | Same crazydes test, plus https://jpcasabianca.com/journal/qa-pass-ai-generated-ui |
| Dead ends: no cancel, no back path | Same two sources |
| Mobile layout broken (a table lost its Delete column at 375 px) | crazydes test |
| Built only for tidy sample data | jpcasabianca |
| No 404 route, so an unknown URL shows a blank screen | https://www.rapidevelopers.com/lovable-issues/creating-and-customizing-404-pages-in-lovable |
| Invented controls with no logic behind them (export, filters, charts) | jpcasabianca |
| Inaccessible markup: div soup, no landmarks, not focusable | 541 semantic violations across 300 LLM-generated UIs (CHI 2026): https://dl.acm.org/doi/full/10.1145/3772363.3799364. A 29-line sidebar had 10 failures: https://frontendmasters.com/blog/ai-generated-ui-is-inaccessible-by-default/ |
| Same title and meta on every route, empty HTML before JS, placeholder copy, `localhost` links | https://squirrelscan.com/learn/seo-for-vibe-coded-sites |

## Production failures (handled by `production-patterns` and `security-audit`)

- Client-side-only auth, keys in client code, open tables, and internal tools exposed publicly: https://www.wiz.io/blog/common-security-risks-in-vibe-coded-apps
- Supabase RLS missing in 170 of 1,645 Lovable apps (CVE-2025-48757): https://nvd.nist.gov/vuln/detail/cve-2025-48757
- 2,038 critical vulnerabilities, 400+ leaked secrets and 175 PII exposures across about 1,400 vibe-coded apps: https://escape.tech/state-of-security-of-vibe-coded-apps
- 45% of AI-generated code samples failed security tests, and XSS failed in 86% of the relevant samples: https://www.veracode.com/blog/genai-code-security-report/
- AI-authored PRs had 1.7× more issues than human PRs, with error handling gaps nearly 2× more common (470 PRs): https://www.coderabbit.ai/blog/state-of-ai-vs-human-code-generation-report
- 19.7% of package references in generated code pointed to packages that do not exist: https://www.usenix.org/system/files/usenixsecurity25-spracklen.pdf

## Related tools looked at

- StateGuard enforces six state rules as a skill plus a linter: https://github.com/subinz1/stateguard-skill. It had 0 stars when checked and its scope is narrow, so this skill was written instead.
- 21st.dev publishes a 15-check review list for AI-generated UI: https://21st.dev/blog/ai-generated-ui-review-checklist
