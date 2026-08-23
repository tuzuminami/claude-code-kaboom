#!/usr/bin/env bash
# Tests for install.sh / uninstall.sh — they must never damage user settings.
set -u
# shellcheck disable=SC1091
. "$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd -P)/common.sh"

SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
export HOME="$SANDBOX/home"
export CLAUDE_CONFIG_DIR="$SANDBOX/claude"
mkdir -p "$HOME"

SETTINGS="$CLAUDE_CONFIG_DIR/settings.json"

kaboom_entries() {
  python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
n = 0
for e in d.get("hooks", {}).get("PostToolUse", []):
    if any("kaboom-hook" in (h.get("command") or "") for h in e.get("hooks", [])):
        n += 1
print(n)' "$SETTINGS"
}

# --- 1. Fresh install: no settings.json exists ---------------------------------
bash "$REPO_DIR/install.sh" >/dev/null
check "fresh: settings.json created" test -f "$SETTINGS"
check "fresh: settings.json is valid JSON" python3 -m json.tool "$SETTINGS"
check "fresh: exactly one kaboom hook entry" test "$(kaboom_entries)" -eq 1
check "fresh: skill symlink installed" test -L "$CLAUDE_CONFIG_DIR/skills/kaboom"
check "fresh: SKILL.md reachable through link" test -f "$CLAUDE_CONFIG_DIR/skills/kaboom/SKILL.md"
check "fresh: matcher is wildcard" python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
e = [e for e in d["hooks"]["PostToolUse"]
     if any("kaboom-hook" in (h.get("command") or "") for h in e.get("hooks", []))][0]
assert e["matcher"] == "*"
assert e["hooks"][0]["type"] == "command"' "$SETTINGS"

# --- 2. Idempotent: installing twice registers once -----------------------------
bash "$REPO_DIR/install.sh" >/dev/null
check "double install: still exactly one kaboom hook entry" test "$(kaboom_entries)" -eq 1

# --- 3. Existing settings with other hooks are preserved ------------------------
rm -rf "$CLAUDE_CONFIG_DIR"
mkdir -p "$CLAUDE_CONFIG_DIR"
cat > "$SETTINGS" <<'JSON'
{
  "model": "opus",
  "permissions": {
    "allow": ["Bash(npm run test:*)"]
  },
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [{ "type": "command", "command": "echo precious-pre-hook" }]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [{ "type": "command", "command": "echo precious-post-hook" }]
      }
    ]
  }
}
JSON
bash "$REPO_DIR/install.sh" >/dev/null
check "merge: settings still valid JSON" python3 -m json.tool "$SETTINGS"
check "merge: kaboom hook added once" test "$(kaboom_entries)" -eq 1
check "merge: everything else preserved" python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
assert d["model"] == "opus"
assert d["permissions"]["allow"] == ["Bash(npm run test:*)"]
pre = d["hooks"]["PreToolUse"]
assert len(pre) == 1 and pre[0]["hooks"][0]["command"] == "echo precious-pre-hook"
post = d["hooks"]["PostToolUse"]
others = [e for e in post if not any("kaboom-hook" in (h.get("command") or "") for h in e["hooks"])]
assert len(others) == 1 and others[0]["hooks"][0]["command"] == "echo precious-post-hook"
assert others[0]["matcher"] == "Edit|Write"' "$SETTINGS"
backup_count="$(find "$CLAUDE_CONFIG_DIR" -name 'settings.json.kaboom-backup-*' | wc -l | tr -d ' ')"
check "merge: backup was created" test "$backup_count" -ge 1

# --- 4. Uninstall removes only kaboom -------------------------------------------
bash "$REPO_DIR/uninstall.sh" >/dev/null
check "uninstall: settings still valid JSON" python3 -m json.tool "$SETTINGS"
check "uninstall: kaboom hook gone" test "$(kaboom_entries)" -eq 0
check "uninstall: other hooks survive" python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
assert d["model"] == "opus"
assert d["hooks"]["PreToolUse"][0]["hooks"][0]["command"] == "echo precious-pre-hook"
assert d["hooks"]["PostToolUse"][0]["hooks"][0]["command"] == "echo precious-post-hook"' "$SETTINGS"
check "uninstall: skill symlink removed" test ! -e "$CLAUDE_CONFIG_DIR/skills/kaboom"

# --- 5. Uninstall when kaboom was the only hook: cleans empty containers ---------
rm -rf "$CLAUDE_CONFIG_DIR"
bash "$REPO_DIR/install.sh" >/dev/null
bash "$REPO_DIR/uninstall.sh" >/dev/null
check "solo uninstall: settings valid" python3 -m json.tool "$SETTINGS"
check "solo uninstall: no empty hook containers left" python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
assert "PostToolUse" not in d.get("hooks", {})' "$SETTINGS"

# --- 6. Uninstall with no settings at all: exits cleanly --------------------------
rm -rf "$CLAUDE_CONFIG_DIR"
check "uninstall on empty config: exits 0" bash "$REPO_DIR/uninstall.sh"

finish
