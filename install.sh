#!/usr/bin/env bash
#
# install.sh — arm the kaboom.
#
# What this does (and ALL it does):
#   1. Backs up ~/.claude/settings.json (if it exists).
#   2. Adds ONE PostToolUse hook entry pointing at scripts/kaboom-hook.sh.
#      Every other setting and hook you have is preserved byte-for-byte.
#   3. Symlinks ~/.claude/skills/kaboom -> <this repo>/skills/kaboom
#      so you get the /kaboom command.
#
# Idempotent: running it twice does not double-register anything.
# Respects $CLAUDE_CONFIG_DIR if you use a non-default Claude config dir.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)"
CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SETTINGS="$CONFIG_DIR/settings.json"
SKILLS_DIR="$CONFIG_DIR/skills"
HOOK_SCRIPT="$REPO_DIR/scripts/kaboom-hook.sh"
HOOK_COMMAND="\"$HOOK_SCRIPT\""

say() { printf '%s\n' "$*"; }

[ -f "$HOOK_SCRIPT" ] || { say "error: $HOOK_SCRIPT not found. Run install.sh from inside the cloned repo."; exit 1; }
chmod +x "$REPO_DIR"/scripts/*.sh "$REPO_DIR"/install.sh "$REPO_DIR"/uninstall.sh 2>/dev/null || true

mkdir -p "$CONFIG_DIR" "$SKILLS_DIR"

# --- 1. Backup ---------------------------------------------------------------
if [ -f "$SETTINGS" ]; then
  BACKUP="$SETTINGS.kaboom-backup-$(date +%Y%m%d-%H%M%S)"
  cp "$SETTINGS" "$BACKUP"
  say "• Backed up settings to $BACKUP"
fi

# --- 2. Register the hook (via python3 or node; never sed on your JSON) ------
merge_with_python() {
  python3 - "$SETTINGS" "$HOOK_COMMAND" <<'PYEOF'
import json, os, sys

path, cmd = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(path):
    with open(path, encoding="utf-8") as f:
        text = f.read().strip()
    if text:
        data = json.loads(text)
if not isinstance(data, dict):
    sys.exit("error: settings.json is not a JSON object; not touching it.")

hooks = data.setdefault("hooks", {})
if not isinstance(hooks, dict):
    sys.exit("error: settings.json 'hooks' is not an object; not touching it.")
ptu = hooks.setdefault("PostToolUse", [])
if not isinstance(ptu, list):
    sys.exit("error: settings.json 'hooks.PostToolUse' is not a list; not touching it.")

def is_kaboom(entry):
    return isinstance(entry, dict) and any(
        isinstance(h, dict) and "kaboom-hook" in (h.get("command") or "")
        for h in entry.get("hooks", [])
    )

ptu[:] = [e for e in ptu if not is_kaboom(e)]
ptu.append({
    "matcher": "*",
    "hooks": [{"type": "command", "command": cmd, "timeout": 10}],
})

tmp = path + ".kaboom-tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
os.replace(tmp, path)
PYEOF
}

merge_with_node() {
  node - "$SETTINGS" "$HOOK_COMMAND" <<'JSEOF'
const fs = require("fs");
const [path, cmd] = process.argv.slice(2);
let data = {};
if (fs.existsSync(path)) {
  const text = fs.readFileSync(path, "utf8").trim();
  if (text) data = JSON.parse(text);
}
if (typeof data !== "object" || data === null || Array.isArray(data)) {
  console.error("error: settings.json is not a JSON object; not touching it.");
  process.exit(1);
}
data.hooks = data.hooks || {};
data.hooks.PostToolUse = data.hooks.PostToolUse || [];
const isKaboom = (e) =>
  e && Array.isArray(e.hooks) &&
  e.hooks.some((h) => h && typeof h.command === "string" && h.command.includes("kaboom-hook"));
data.hooks.PostToolUse = data.hooks.PostToolUse.filter((e) => !isKaboom(e));
data.hooks.PostToolUse.push({
  matcher: "*",
  hooks: [{ type: "command", command: cmd, timeout: 10 }],
});
fs.writeFileSync(path + ".kaboom-tmp", JSON.stringify(data, null, 2) + "\n");
fs.renameSync(path + ".kaboom-tmp", path);
JSEOF
}

if command -v python3 >/dev/null 2>&1; then
  merge_with_python
elif command -v node >/dev/null 2>&1; then
  merge_with_node
else
  say "error: need python3 or node to safely edit settings.json."
  say "Manual install: add this to \"hooks\".\"PostToolUse\" in $SETTINGS:"
  say "  {\"matcher\": \"*\", \"hooks\": [{\"type\": \"command\", \"command\": $HOOK_COMMAND, \"timeout\": 10}]}"
  exit 1
fi
say "• Registered PostToolUse hook in $SETTINGS"

# --- 3. Install the /kaboom skill (symlink, so git pull updates it) ----------
SKILL_LINK="$SKILLS_DIR/kaboom"
if [ -L "$SKILL_LINK" ]; then
  ln -snf "$REPO_DIR/skills/kaboom" "$SKILL_LINK"
elif [ -e "$SKILL_LINK" ]; then
  say "error: $SKILL_LINK already exists and is not a symlink. Move it aside and rerun."
  exit 1
else
  ln -s "$REPO_DIR/skills/kaboom" "$SKILL_LINK"
fi
say "• Linked /kaboom skill -> $SKILL_LINK"

say ""
say "  ✅ armed. Restart Claude Code (or start a new session)."
say "     Random explosions: ~7% per tool call after a short warmup."
say "     Manual detonation: /kaboom"
say ""
say "  It does nothing. Loudly."
