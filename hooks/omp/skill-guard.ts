// Skill guard for omp: makes the required skills in ~/.omp/agent/AGENTS.md hold at runtime.
// Installed by agent-setup's `install.sh --guards` into ~/.omp/agent/extensions/.
//
// The rules file only asks the model to load a skill. This extension watches tool calls and
// blocks the ones that need a skill the session has not read yet. The blocked call returns an
// error that names the skill, so the model reads it and tries again.
//
// Blocks (the call does not run):
//   1. Any edit to a frontend file (.tsx .jsx .vue .svelte .css .scss .html) before one of
//      impeccable, hyperframes, or tdd is read.
//   2. `git commit` or `git push` before `skill://verification-before-completion` is read.
//
// Reminds (the call runs, a note goes to the model once per session):
//   3. The first edit to a frontend file when `skill://app-completeness` has not been read.
//   4. The first edit to any other code file when no skill has been read yet.
//
// A skill counts as read when the session reads `skill://<name>` or the skill's SKILL.md file.
// Turn it off for one run with OMP_SKILL_GUARD=0. Every block and reminder is logged to
// ~/.omp/agent/skill-guard.log.
// @ts-nocheck

import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const LOG_FILE = path.join(os.homedir(), ".omp", "agent", "skill-guard.log");

const WRITE_TOOLS = new Set(["edit", "write", "multiedit", "patch", "ast_edit"]);
const SKILL_URL = /skill:\/\/([a-z0-9][a-z0-9-]*)/gi;
const SKILL_FILE = /skills\/([a-z0-9][a-z0-9-]*)\/SKILL\.md/gi;
const GIT_PUBLISH = /\bgit\s+(commit|push)\b/;
const FRONTEND_FILE = /\.(tsx|jsx|vue|svelte|css|scss|sass|less|html)$/i;
const CODE_FILE = /\.(ts|tsx|js|jsx|mjs|cjs|vue|svelte|css|scss|html|py|go|rs|rb|php|java|kt|swift|c|cc|cpp|h|hpp|cs|sh|sql)$/i;
const FRONTEND_SKILLS = ["impeccable", "tdd", "hyperframes"];

function log(sessionId, kind, detail) {
  try {
    fs.appendFileSync(LOG_FILE, `${new Date().toISOString()} ${sessionId ?? "-"} ${kind} ${detail}\n`);
  } catch {
    // Logging is best effort; the guard must never break a session.
  }
}

export function newState() {
  return { loaded: new Set(), reminded: false };
}

function textOf(input) {
  if (!input || typeof input !== "object") return String(input ?? "");
  return Object.values(input)
    .map((value) => (typeof value === "string" ? value : Array.isArray(value) ? value.join(" ") : ""))
    .join(" ");
}

function filesOf(input) {
  const files = [];
  for (const key of ["path", "file_path", "file", "paths", "files"]) {
    const value = input?.[key];
    if (typeof value === "string") files.push(value);
    else if (Array.isArray(value)) files.push(...value.filter((item) => typeof item === "string"));
  }
  return files;
}

/** Records the skills a call reads. Returns the names it found. */
export function recordReads(state, input) {
  const text = textOf(input);
  const found = [];
  for (const pattern of [SKILL_URL, SKILL_FILE]) {
    pattern.lastIndex = 0;
    for (const match of text.matchAll(pattern)) found.push(match[1].toLowerCase());
  }
  for (const name of found) state.loaded.add(name);
  return found;
}

/** Decides what to do with one tool call: { block, reason } or { note } or {}. */
export function decide(state, toolName, input) {
  const name = String(toolName ?? "").toLowerCase();
  recordReads(state, input);

  if (name === "bash" || name === "shell") {
    const command = String(input?.command ?? "");
    if (GIT_PUBLISH.test(command) && !state.loaded.has("verification-before-completion")) {
      return {
        block: true,
        reason:
          "[skill-guard] Blocked: git commit and git push need the verification skill first. " +
          "Read skill://verification-before-completion, run the checks it asks for, then commit again.",
      };
    }
    return {};
  }

  if (!WRITE_TOOLS.has(name)) return {};
  const files = filesOf(input);

  const frontend = files.find((file) => FRONTEND_FILE.test(file));
  if (frontend && !FRONTEND_SKILLS.some((skill) => state.loaded.has(skill))) {
    return {
      block: true,
      reason:
        `[skill-guard] Blocked: ${path.basename(frontend)} is a frontend file, and no required skill has been read. ` +
        "Read skill://impeccable for new or restyled UI, skill://hyperframes for a HyperFrames video, or skill://tdd for a tested feature, then edit again.",
    };
  }

  if (frontend && !state.completenessReminded && !state.loaded.has("app-completeness") && !state.loaded.has("hyperframes")) {
    state.completenessReminded = true;
    return {
      note:
        "[skill-guard] You are editing UI and have not read skill://app-completeness. Read it now: it lists the standard behaviours this screen needs " +
        "(states, working controls, sidebar toggle, form errors, phone layout) and the browser check required before you report done.",
    };
  }

  if (!state.reminded && state.loaded.size === 0 && files.some((file) => CODE_FILE.test(file))) {
    state.reminded = true;
    return {
      note:
        "[skill-guard] You are editing code and have read no skill this session. Check the Skills table in your rules: " +
        "a bug needs skill://diagnosing-bugs, a security question needs skill://security-audit, a feature or fix in a tested project needs skill://tdd, a module interface change needs skill://codebase-design. " +
        "If one applies, read it before your next edit. If none applies, say so in your report.",
    };
  }
  return {};
}

export default function skillGuard(pi) {
  if (process.env.OMP_SKILL_GUARD === "0") return;
  const states = new Map();

  const stateFor = (ctx) => {
    let id = "session";
    try {
      id = ctx?.sessionManager?.getSessionId?.() ?? id;
    } catch {
      // Fall back to one shared state.
    }
    let state = states.get(id);
    if (!state) {
      state = newState();
      states.set(id, state);
    }
    return { id, state };
  };

  pi.on("tool_call", (event, ctx) => {
    try {
      const { id, state } = stateFor(ctx);
      const result = decide(state, event.toolName, event.input);
      if (result.block) {
        log(id, "block", result.reason.slice(0, 120));
        return { block: true, reason: result.reason };
      }
      if (result.note) {
        log(id, "note", result.note.slice(0, 120));
        return { additionalContext: result.note };
      }
      return undefined;
    } catch (error) {
      log("-", "error", String(error).slice(0, 200));
      return undefined;
    }
  });
}
