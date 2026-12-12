#!/usr/bin/env bash
# Install one rulebook, an owner profile and a shared skill set for every coding agent on this
# computer: Claude Code, Codex, OpenCode, Gemini CLI, Cursor, omp, agy, Command Code, Droid, Amp.
# No agent is required; each one found is wired, the others are skipped.
#
#   ./install.sh                       interactive: asks which persona to use
#   ./install.sh --persona santai-id   non-interactive (personas: see personas/)
#   ./install.sh --skills-home DIR     the shared skills folder (default: ~/.agents/skills, the
#                                      cross-agent folder; an older install keeps ~/.claude/skills)
#   ./install.sh --update-skills       also replace installed skills with the newest versions
#                                      (never owner-profile)
#   ./install.sh --guards              also install the hard checks: global git hooks for every
#                                      agent (secret scan, no AI attribution), plus a Claude Code
#                                      guard and an omp skill guard when those agents are installed
#   ./install.sh --clean               switch fully to this setup: move every skill that is not
#                                      part of it (from all the folders the agents read), and the
#                                      old RULES.md, into ~/.agent-setup-backup/<date>/, disable
#                                      Claude plugins that bring their own skills, and refresh the
#                                      skills (implies --update-skills; owner-profile is kept)
#
# Safe to run again: existing files are kept, and rulebooks that sync-rules did not write are
# backed up before they are replaced. --clean moves files, it never deletes them.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PERSONA=""
UPDATE_SKILLS=0
GUARDS=0
CLEAN=0
SKILLS_OPT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --persona) PERSONA="${2:-}"; shift 2 ;;
    --update-skills) UPDATE_SKILLS=1; shift ;;
    --guards) GUARDS=1; shift ;;
    --clean) CLEAN=1; UPDATE_SKILLS=1; shift ;;
    --skills-home) SKILLS_OPT="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

for cmd in git python3; do
  command -v "$cmd" >/dev/null || { echo "install.sh needs $cmd" >&2; exit 1; }
done

RULES="$HOME/.agents/rules/RULES.md"
BIN="$HOME/.local/bin"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.agent-setup-backup/$STAMP"

# The shared skills folder: --skills-home, else the one an earlier install chose, else
# ~/.claude/skills when it already holds this setup (installs from before this choice existed),
# else ~/.agents/skills, which Codex, Gemini CLI, OpenCode and Cursor read by themselves.
HOME_FILE="$HOME/.agents/skills-home"
if [ -n "$SKILLS_OPT" ]; then
  SKILLS="$SKILLS_OPT"
elif [ -s "$HOME_FILE" ]; then
  SKILLS="$(head -n 1 "$HOME_FILE")"
elif [ -d "$HOME/.claude/skills/owner-profile" ] && [ ! -L "$HOME/.claude/skills" ]; then
  SKILLS="$HOME/.claude/skills"
else
  SKILLS="$HOME/.agents/skills"
fi
SKILLS="${SKILLS/#\~/$HOME}"
case "$SKILLS" in /*) ;; *) echo "--skills-home needs an absolute path" >&2; exit 2 ;; esac
mkdir -p "$SKILLS" "$(dirname "$RULES")" "$BIN"
echo "$SKILLS" > "$HOME_FILE"
echo "skills   $SKILLS (shared by every agent)"

has_claude() { command -v claude >/dev/null || [ -d "$HOME/.claude" ]; }
has_omp() { command -v omp >/dev/null || [ -d "$HOME/.omp" ]; }
has_agy() { command -v agy >/dev/null || [ -d "$HOME/.gemini/antigravity-cli" ]; }
has_droid() { command -v droid >/dev/null || [ -d "$HOME/.factory" ]; }
same_dir() { [ -d "$1" ] && [ "$(cd "$1" && pwd -P)" = "$(cd "$SKILLS" && pwd -P)" ]; }

# Folders that get one link per skill: agents that do not read the shared folder by themselves.
# ~/.agents/skills is always one of them, for the agents that read it (Codex, Gemini CLI,
# OpenCode, Cursor).
LINK_DIRS=("$HOME/.agents/skills")
has_claude && LINK_DIRS+=("$HOME/.claude/skills")
has_omp && LINK_DIRS+=("$HOME/.omp/agent/skills")
has_agy && LINK_DIRS+=("$HOME/.gemini/config/skills")
has_droid && LINK_DIRS+=("$HOME/.factory/skills")

stash() { # move $1 into $BACKUP, keeping its path under $HOME
  local rel="${1#"$HOME"/}"
  mkdir -p "$BACKUP/$(dirname "$rel")"
  mv "$1" "$BACKUP/$rel"
  echo "moved    $1 -> $BACKUP/$rel"
}

# 1. Master rulebook, with the chosen persona.
if [ -f "$RULES" ] && [ "$CLEAN" -eq 0 ]; then
  echo "kept     $RULES (already exists)"
else
  if [ -z "$PERSONA" ]; then
    if [ -t 0 ]; then
      echo "Personas:"; ls "$ROOT/personas" | sed 's/\.md$//; s/^/  /'
      read -r -p "Persona [plain-en]: " PERSONA
    fi
    PERSONA="${PERSONA:-plain-en}"
  fi
  [ -f "$ROOT/personas/$PERSONA.md" ] || { echo "no persona named $PERSONA" >&2; exit 2; }
  [ -f "$RULES" ] && stash "$RULES"
  python3 - "$ROOT/rules/RULES.md" "$ROOT/personas/$PERSONA.md" "$RULES" <<'PY'
import sys
template, persona, out = sys.argv[1:]
text = open(template).read()
assert "<!-- persona -->" in text
open(out, "w").write(text.replace("<!-- persona -->", open(persona).read().rstrip("\n")))
PY
  echo "written  $RULES (persona: $PERSONA)"
fi

# 2. sync-rules and omp-spawn.
for tool in sync-rules omp-spawn; do
  cp "$ROOT/bin/$tool" "$BIN/$tool" && chmod +x "$BIN/$tool"
  echo "written  $BIN/$tool"
done

# 2b. --clean: move away every skill that is not part of this setup, from every folder that
#     Claude Code, omp or agy reads skills from, and disable Claude plugins that ship skills
#     (omp loads those too). owner-profile, Claude.ai's synced/ folder and dot entries
#     (such as Codex's built-in .system) stay.
if [ "$CLEAN" -eq 1 ]; then
  KEEP=" owner-profile "
  for dir in "$ROOT"/skills/*/; do KEEP+="$(basename "$dir") "; done
  while IFS=$'\t' read -r name _; do [ -n "$name" ] && KEEP+="$name "; done < <(grep -v '^#' "$ROOT/skills.tsv")
  in_set() { case "$KEEP" in *" $1 "*) return 0 ;; esac; return 1; }

  # The shared folder: keep this setup's skills, Claude.ai's synced/ folder and dot entries.
  for entry in "$SKILLS"/*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    name="$(basename "$entry")"
    [ "$name" = synced ] || in_set "$name" || stash "$entry"
  done
  # Folders of links: keep only links to this skill set (and Claude.ai's synced/); step 5 links
  # the rest again. A folder that is itself a link to the shared folder is left alone.
  for folder in "${LINK_DIRS[@]}"; do
    [ -L "$folder" ] && continue
    same_dir "$folder" && continue
    for entry in "$folder"/*; do
      [ -e "$entry" ] || [ -L "$entry" ] || continue
      name="$(basename "$entry")"
      [ "$name" = synced ] && continue
      [ -L "$entry" ] && in_set "$name" && [ "$(readlink "$entry")" = "$SKILLS/$name" ] || stash "$entry"
    done
  done
  # Other places agents read skills from, which this setup does not link into (their agents
  # also read ~/.agents/skills): npx skills, Codex, Gemini CLI, OpenCode, omp auto-learn.
  for folder in "$HOME/.agent/skills" "$HOME/.codex/skills" "$HOME/.omp/agent/managed-skills" \
    "$HOME/.gemini/skills" "$HOME/.config/opencode/skills" "$HOME/.config/opencode/skill"; do
    # A folder that is a link (for example to the shared folder, for an agent wired by hand) is
    # left alone: emptying it would move the shared skills themselves.
    [ -L "$folder" ] && continue
    same_dir "$folder" && continue
    for entry in "$folder"/*; do
      [ -e "$entry" ] || [ -L "$entry" ] || continue
      stash "$entry"
    done
  done
  [ -f "$HOME/.agents/.skill-lock.json" ] && stash "$HOME/.agents/.skill-lock.json"
  # Command Code: step 5 turns ~/.commandcode/skills into one link to the skill set.
  if [ -e "$HOME/.commandcode/skills" ] && [ ! -L "$HOME/.commandcode/skills" ]; then
    stash "$HOME/.commandcode/skills"
  fi

  if command -v claude >/dev/null; then
    claude plugin list --json 2>/dev/null | python3 -c '
import json, os, sys
try:
    plugins = json.load(sys.stdin)
except ValueError:
    plugins = []
for p in plugins:
    if p.get("enabled") and os.path.isdir(os.path.join(p.get("installPath", ""), "skills")):
        print(p["id"], p.get("scope", "user"))
' | while read -r id scope; do
      if claude plugin disable "$id" --scope "$scope" >/dev/null 2>&1; then
        echo "disabled Claude plugin $id (it ships its own skills; undo: claude plugin enable $id)"
      else
        echo "FAILED   could not disable Claude plugin $id; disable it with /plugin" >&2
      fi
    done
  elif [ -f "$HOME/.claude/plugins/installed_plugins.json" ]; then
    # Claude Code is gone but its plugins are still registered, and omp loads their skills.
    # omp honours enabledPlugins in ~/.claude/settings.json, so turn them off there.
    SETTINGS="$HOME/.claude/settings.json"
    [ -f "$SETTINGS" ] && cp "$SETTINGS" "$SETTINGS.bak-$STAMP"
    python3 - "$HOME/.claude/plugins/installed_plugins.json" "$SETTINGS" <<'PY'
import json, os, sys
registry, path = sys.argv[1:]
plugins = json.load(open(registry)).get("plugins", {})
ids = [pid for pid, entries in plugins.items()
       if any(os.path.isdir(os.path.join(e.get("installPath", ""), "skills")) for e in entries)]
data = json.load(open(path)) if os.path.exists(path) else {}
enabled = data.setdefault("enabledPlugins", {})
todo = [pid for pid in ids if enabled.get(pid) is not False]
if todo:
    for pid in todo:
        enabled[pid] = False
    json.dump(data, open(path, "w"), indent=2)
    open(path, "a").write("\n")
for pid in todo:
    print(f"disabled Claude plugin {pid} in {path} (it ships its own skills; omp loads it)")
PY
    if [ -f "$SETTINGS.bak-$STAMP" ]; then
      if cmp -s "$SETTINGS" "$SETTINGS.bak-$STAMP"; then rm "$SETTINGS.bak-$STAMP"; else echo "backup   $SETTINGS.bak-$STAMP"; fi
    fi
  fi
fi

# 3. This repo's own skills (owner-profile template, subagents, ...), into the shared folder.
#    An existing folder is kept; with --update-skills it is replaced, except owner-profile,
#    which holds your own answers and is never overwritten.
for dir in "$ROOT"/skills/*/; do
  name="$(basename "$dir")"
  if [ -e "$SKILLS/$name" ] && { [ "$UPDATE_SKILLS" -eq 0 ] || [ "$name" = owner-profile ]; }; then
    echo "kept     $SKILLS/$name (already exists)"
  else
    rm -rf "$SKILLS/$name"
    cp -R "$dir" "$SKILLS/$name"
    echo "written  $SKILLS/$name"
  fi
done

# 4. Upstream skills, fetched from their own repositories.
CACHE="$(mktemp -d)"
trap 'rm -rf "$CACHE"' EXIT
grep -v '^#' "$ROOT/skills.tsv" | while IFS=$'\t' read -r name repo path _license; do
  [ -n "$name" ] || continue
  dest="$SKILLS/$name"
  if [ -e "$dest" ] && [ "$UPDATE_SKILLS" -eq 0 ]; then
    echo "kept     $dest (already exists)"; continue
  fi
  clone="$CACHE/${repo//\//__}"
  if [ ! -d "$clone" ]; then
    git clone --quiet --depth 1 --filter=blob:none --sparse "https://github.com/$repo.git" "$clone" \
      || { echo "FAILED   $name: cannot clone $repo" >&2; continue; }
  fi
  git -C "$clone" sparse-checkout add "$path" || { echo "FAILED   $name: cannot fetch $path from $repo" >&2; continue; }
  if [ ! -f "$clone/$path/SKILL.md" ]; then
    echo "FAILED   $name: $repo has no $path/SKILL.md" >&2; continue
  fi
  rm -rf "$dest"
  cp -RL "$clone/$path" "$dest"
  echo "written  $dest (from $repo)"
done

# 5. Show the skills to every agent: one link per skill in each folder of LINK_DIRS.
link_skills() { # $1 = agent skill folder
  if same_dir "$1"; then return; fi  # the shared folder itself, or a link to it
  mkdir -p "$1"
  for dir in "$SKILLS"/*/; do
    [ -f "$dir/SKILL.md" ] || continue
    name="$(basename "$dir")"
    target="$1/$name"
    if [ -L "$target" ] || [ ! -e "$target" ]; then
      ln -sfn "$SKILLS/$name" "$target"
    else
      echo "kept     $target (a real folder, not linked)"
    fi
  done
  echo "linked   $1 -> $SKILLS"
}
for folder in "${LINK_DIRS[@]}"; do link_skills "$folder"; done

# Command Code skips skill folders that are links, so its whole skills folder becomes one link
# to the skill set instead.
if [ -d "$HOME/.commandcode" ] || command -v commandcode >/dev/null || command -v command-code >/dev/null; then
  CC="$HOME/.commandcode/skills"
  mkdir -p "$HOME/.commandcode"
  if [ -L "$CC" ] || [ ! -e "$CC" ] || { [ -d "$CC" ] && [ -z "$(ls -A "$CC")" ]; }; then
    if [ -d "$CC" ] && [ ! -L "$CC" ]; then rmdir "$CC"; fi
    ln -sfn "$SKILLS" "$CC"
    echo "linked   $CC -> $SKILLS"
  else
    echo "kept     $CC (a real folder with skills; --clean replaces it with a link)"
  fi
fi

# 6. Generate the rulebooks (sync-rules backs up any it did not write).
"$BIN/sync-rules"

# 7. Optional hard checks (--guards).
if [ "$GUARDS" -eq 1 ] && ! has_claude; then
  echo "skipped  Claude Code guard (Claude Code not installed)"
fi
if [ "$GUARDS" -eq 1 ] && has_claude; then
  # Claude Code: a PreToolUse guard on Bash and file-edit calls, and no Claude attribution in commits or PRs.
  mkdir -p "$HOME/.claude/hooks"
  cp "$ROOT/hooks/claude/guard.py" "$HOME/.claude/hooks/guard.py"
  echo "written  $HOME/.claude/hooks/guard.py"
  SETTINGS="$HOME/.claude/settings.json"
  [ -f "$SETTINGS" ] && cp "$SETTINGS" "$SETTINGS.bak-$STAMP" && echo "backup   $SETTINGS.bak-$STAMP"
  python3 - "$SETTINGS" <<'PY'
import json, os, sys
path = sys.argv[1]
data = json.load(open(path)) if os.path.exists(path) else {}
command = "python3 ~/.claude/hooks/guard.py"
pre = data.setdefault("hooks", {}).setdefault("PreToolUse", [])
for matcher in ("Bash", "Edit|Write|MultiEdit"):
    if not any(entry.get("matcher") == matcher and any(h.get("command") == command for h in entry.get("hooks", [])) for entry in pre):
        pre.append({"matcher": matcher, "hooks": [{"type": "command", "command": command, "timeout": 10}]})
data.setdefault("attribution", {"commit": "", "pr": "", "sessionUrl": False})
json.dump(data, open(path, "w"), indent=2)
open(path, "a").write("\n")
PY
  echo "written  $SETTINGS (PreToolUse guard, attribution off)"
fi

if [ "$GUARDS" -eq 1 ]; then
  # omp: an extension that blocks frontend edits and commits until the required skill is read.
  if [ -d "$HOME/.omp" ]; then
    EXT="$HOME/.omp/agent/extensions/skill-guard.ts"
    mkdir -p "$(dirname "$EXT")"
    if [ -f "$EXT" ] && ! cmp -s "$EXT" "$ROOT/hooks/omp/skill-guard.ts"; then
      cp "$EXT" "$EXT.bak-$STAMP" && echo "backup   $EXT.bak-$STAMP"
    fi
    cp "$ROOT/hooks/omp/skill-guard.ts" "$EXT"
    echo "written  $EXT"
  fi

  # Git, for every agent: global hooks that also run each repository's own hooks.
  HOOKS="$HOME/.config/git/hooks"
  current="$(git config --global core.hooksPath || true)"
  if [ -n "$current" ] && [ "$current" != "$HOOKS" ]; then
    echo "skipped  global git hooks: core.hooksPath is already $current"
  else
    mkdir -p "$HOOKS"
    cp "$ROOT/hooks/git/_dispatch" "$HOOKS/_dispatch" && chmod +x "$HOOKS/_dispatch"
    for hook in applypatch-msg pre-applypatch post-applypatch pre-commit pre-merge-commit \
      prepare-commit-msg commit-msg post-commit pre-rebase post-checkout post-merge pre-push post-rewrite; do
      ln -sfn _dispatch "$HOOKS/$hook"
    done
    git config --global core.hooksPath "$HOOKS"
    echo "written  $HOOKS (core.hooksPath)"
    command -v gitleaks >/dev/null || echo "  Note: install gitleaks (brew install gitleaks) or the secret scan is skipped."
  fi
fi

if [ "$CLEAN" -eq 1 ] && [ -d "$BACKUP" ]; then
  echo
  echo "Old skills and rules are in $BACKUP"
  echo "  To bring one back, move it to the same path under your home folder."
fi

cat <<MSG

Done. Next:
  1. Open the agent you use and say: "set up my owner profile".
     The agent interviews you and fills in $SKILLS/owner-profile.
  2. To change a rule, edit $RULES and run: sync-rules
MSG
case ":$PATH:" in *":$BIN:"*) ;; *) echo "  Note: add $BIN to your PATH to run sync-rules." ;; esac
