#!/usr/bin/env python3
"""PreToolUse guard: turns a few rulebook rules into hard checks.

Bash calls:

- git commit/push only after the verification-before-completion skill was loaded.
- ssh/scp/rsync/sftp to a host listed in ~/.claude/hooks/guard.json ("ssh_skills": {host regex: skill})
  only after that skill was loaded.
- No --no-verify, `git commit -n`, or core.hooksPath override (skips the secret scan).
- `defaults write/delete` on the global domain is denied; other domains ask.
- `npx skills add ... -y` is denied (third-party skills are read before install).
- Force-push is denied: a hook "ask" is not documented to prompt in bypassPermissions mode.

Edit/Write calls:
- Editing a frontend file before the app-completeness skill was loaded adds a reminder (no block).

Fails open: any error in this script lets the call through.
"""
import json
import os
import re
import shlex
import sys

OPERATORS = {"&&", "||", ";", "|", "&", "|&", ";;", "(", ")"}
GIT_OPTS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path"}
SSH_TOOLS = {"ssh", "scp", "sftp", "rsync", "mosh"}
GLOBAL_DOMAINS = {"-g", "-globalDomain", "NSGlobalDomain"}
CONFIG = os.path.expanduser("~/.claude/hooks/guard.json")
WRITE_TOOLS = {"Edit", "Write", "MultiEdit"}
FRONTEND_FILE = re.compile(r"\.(tsx|jsx|vue|svelte|css|scss|sass|less|html)$", re.I)


def ssh_skills():
    try:
        with open(CONFIG, encoding="utf-8") as handle:
            return {re.compile(r"(^|@)(%s)$" % host, re.I): skill for host, skill in json.load(handle).get("ssh_skills", {}).items()}
    except (OSError, ValueError):
        return {}


def segments(command):
    lexer = shlex.shlex(command.replace("\n", " ; "), posix=True, punctuation_chars=";&|()")
    lexer.whitespace_split = True
    current = []
    for token in lexer:
        if token in OPERATORS:
            if current:
                yield current
            current = []
        else:
            current.append(token)
    if current:
        yield current


def strip_prefix(tokens):
    i = 0
    while i < len(tokens) and (re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", tokens[i]) or tokens[i] in {"sudo", "command", "env", "exec", "time", "nohup"}):
        i += 1
    return tokens[i:]


def skill_loaded(transcripts, name):
    pattern = re.compile(
        r'"skill":\s*"(?:[\w-]+:)?%s"|Base directory for this skill: [^"\\]*/%s\b|skills/%s/SKILL\.md'
        % ((re.escape(name),) * 3)
    )
    for path in transcripts:
        try:
            with open(path, encoding="utf-8", errors="replace") as handle:
                if any(pattern.search(line) for line in handle):
                    return True
        except OSError:
            continue
    return False


def transcripts_of(data):
    """Main transcript, plus the subagent's own one when a subagent makes the call."""
    main = data.get("transcript_path") or ""
    paths = [main] if main else []
    agent_id = data.get("agent_id")
    if main and agent_id and re.fullmatch(r"[\w-]+", str(agent_id)):
        paths.insert(0, "%s/subagents/agent-%s.jsonl" % (main[:-len(".jsonl")] if main.endswith(".jsonl") else main, agent_id))
    return paths


def check_git(tokens, transcript):
    i = 1
    hooks_override = False
    while i < len(tokens) and tokens[i].startswith("-"):
        if tokens[i] == "-c" and i + 1 < len(tokens) and tokens[i + 1].lower().startswith("core.hookspath"):
            hooks_override = True
        i += 2 if tokens[i] in GIT_OPTS_WITH_VALUE else 1
    if i >= len(tokens):
        return None
    sub, args = tokens[i], tokens[i + 1:]
    if sub not in {"commit", "push", "merge", "rebase", "am", "cherry-pick"}:
        return None
    if hooks_override:
        return ("deny", "Overriding core.hooksPath skips the global secret scan and attribution check. Commit without it.")
    if "--no-verify" in args or (sub == "commit" and any(re.fullmatch(r"-[a-zA-Z]*n[a-zA-Z]*", a) for a in args)):
        return ("deny", "--no-verify / -n skips the global pre-commit secret scan. Fix what the hook reports instead of skipping it.")
    if sub not in {"commit", "push"}:
        return None
    if sub == "push" and any(a in {"-f", "--force", "--force-with-lease", "--force-if-includes"} or a.startswith("--force-with-lease=") or (a.startswith("+") and len(a) > 1) for a in args):
        return ("deny", "Force-push rewrites remote history. Ask the user first; if they agree, they run it themselves with `! <command>`.")
    if not skill_loaded(transcript, "verification-before-completion"):
        return ("deny", "Load the verification-before-completion skill (Skill tool) and run its checks before git %s. Rulebook: Shipping / Verify." % sub)
    return None


def check(tokens, transcript):
    tokens = strip_prefix(tokens)
    if not tokens:
        return None
    prog = tokens[0].rsplit("/", 1)[-1]
    if prog == "git":
        return check_git(tokens, transcript)
    if prog in SSH_TOOLS:
        hosts = [t.split(":", 1)[0] for t in tokens[1:] if not t.startswith("-")]
        for pattern, skill in ssh_skills().items():
            if any(pattern.search(h) for h in hosts) and not skill_loaded(transcript, skill):
                return ("deny", "Load the %s skill (Skill tool) before working on this host." % skill)
        return None
    if prog == "defaults" and len(tokens) > 2 and tokens[1] in {"write", "delete", "rename", "import"}:
        if tokens[2] in GLOBAL_DOMAINS:
            return ("deny", "defaults %s on the global domain changes settings for the whole Mac (an agent once switched its language this way). Not allowed." % tokens[1])
        return ("ask", "defaults %s changes a real app's settings on the owner's Mac." % tokens[1])
    if prog in {"npx", "bunx", "pnpx"} and "skills" in tokens[1:3] and "add" in tokens and any(t in {"-y", "--yes"} for t in tokens):
        return ("deny", "Read every file of a third-party skill before installing it; never `npx skills add -y`. Copy it into ~/.claude/skills after reading.")
    return None


def remind_ui(data):
    path = (data.get("tool_input") or {}).get("file_path") or ""
    if not FRONTEND_FILE.search(path):
        return
    transcript = transcripts_of(data)
    if skill_loaded(transcript, "app-completeness") or skill_loaded(transcript, "hyperframes"):
        return
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "additionalContext": "guard: you are editing UI and have not loaded the app-completeness skill. Load it now: it lists the "
        "standard behaviours this screen needs (states, working controls, sidebar toggle, form errors, phone layout) and the "
        "browser check required before you report done.",
    }}))


def main():
    data = json.load(sys.stdin)
    if data.get("tool_name") in WRITE_TOOLS:
        remind_ui(data)
        return
    if data.get("tool_name") != "Bash":
        return
    command = (data.get("tool_input") or {}).get("command") or ""
    transcript = transcripts_of(data)
    decision = None
    for tokens in segments(command):
        result = check(tokens, transcript)
        if result and (decision is None or result[0] == "deny"):
            decision = result
        if decision and decision[0] == "deny":
            break
    if decision:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": decision[0],
            "permissionDecisionReason": "guard: " + decision[1],
        }}))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass
    sys.exit(0)
