#!/usr/bin/env bash
#
# uninstall.sh — disarm the kaboom.
#
# Removes ONLY what install.sh added:
#   * the kaboom PostToolUse hook entry in settings.json
#   * the ~/.claude/skills/kaboom symlink
#   * kaboom's tiny counter files in the temp state dir
# Everything else in your settings (other hooks included) is preserved.
# Backups created by install.sh are left in place.

set -euo pipefail

CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SETTINGS="$CONFIG_DIR/settings.json"
SKILL_LINK="$CONFIG_DIR/skills/kaboom"

say() { printf '%s\n' "$*"; }

# --- 1. Remove the hook entry -------------------------------------------------
remove_with_python() {
  python3 - "$SETTINGS" <<'PYEOF'
import json, os, sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    text = f.read().strip()
data = json.loads(text) if text else {}
if not isinstance(data, dict):
    sys.exit("error: settings.json is not a JSON object; not touching it.")

def is_kaboom(entry):
    return isinstance(entry, dict) and any(
        isinstance(h, dict) and "kaboom-hook" in (h.get("command") or "")
        for h in entry.get("hooks", [])
    )

hooks = data.get("hooks")
if isinstance(hooks, dict) and isinstance(hooks.get("PostToolUse"), list):
    hooks["PostToolUse"] = [e for e in hooks["PostToolUse"] if not is_kaboom(e)]
    if not hooks["PostToolUse"]:
        del hooks["PostToolUse"]
    if not hooks:
        del data["hooks"]

tmp = path + ".kaboom-tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
os.replace(tmp, path)
PYEOF
}

remove_with_node() {
  node - "$SETTINGS" <<'JSEOF'
const fs = require("fs");
const path = process.argv[2];
const text = fs.readFileSync(path, "utf8").trim();
const data = text ? JSON.parse(text) : {};
const isKaboom = (e) =>
  e && Array.isArray(e.hooks) &&
  e.hooks.some((h) => h && typeof h.command === "string" && h.command.includes("kaboom-hook"));
if (data.hooks && Array.isArray(data.hooks.PostToolUse)) {
  data.hooks.PostToolUse = data.hooks.PostToolUse.filter((e) => !isKaboom(e));
  if (data.hooks.PostToolUse.length === 0) delete data.hooks.PostToolUse;
  if (Object.keys(data.hooks).length === 0) delete data.hooks;
}
fs.writeFileSync(path + ".kaboom-tmp", JSON.stringify(data, null, 2) + "\n");
fs.renameSync(path + ".kaboom-tmp", path);
JSEOF
}

if [ -f "$SETTINGS" ]; then
  if command -v python3 >/dev/null 2>&1; then
    remove_with_python
  elif command -v node >/dev/null 2>&1; then
    remove_with_node
  else
    say "error: need python3 or node to safely edit settings.json."
    exit 1
  fi
  say "• Removed kaboom hook from $SETTINGS"
else
  say "• No settings.json found; nothing to remove there."
fi

# --- 2. Remove the skill symlink ----------------------------------------------
if [ -L "$SKILL_LINK" ]; then
  rm "$SKILL_LINK"
  say "• Removed skill symlink $SKILL_LINK"
elif [ -e "$SKILL_LINK" ]; then
  say "• Skipping $SKILL_LINK (not a symlink; kaboom did not create it)."
fi

# --- 3. Remove kaboom's own state counters ------------------------------------
STATE_DIR="${KABOOM_STATE_DIR:-${TMPDIR:-/tmp}/claude-kaboom-$(id -u 2>/dev/null || echo u)}"
if [ -d "$STATE_DIR" ]; then
  rm -f "$STATE_DIR"/*.state 2>/dev/null || true
  rmdir "$STATE_DIR" 2>/dev/null || true
  say "• Cleared kaboom state counters"
fi

say ""
say "  🕊️  disarmed. Your sessions are safe from unnecessary explosions."
say "     (Your code was always safe. That was the whole point.)"
