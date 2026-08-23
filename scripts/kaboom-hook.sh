#!/usr/bin/env bash
#
# kaboom-hook.sh — the entire product.
#
# A Claude Code PostToolUse hook that sometimes prints an ASCII explosion.
# That's it. That's the whole thing.
#
# Contract (the boring part that makes the joke safe):
#   * Always exits 0. Never blocks, never errors, never slows anything down.
#   * Output is either empty (no explosion) or a single JSON object with
#     ONLY the "systemMessage" field — which Claude Code renders to the
#     user and does NOT inject into the model context.
#   * Never emits: additionalContext, decision, continue, suppressOutput,
#     hookSpecificOutput, or anything else.
#   * Reads stdin only to (a) find the session id for cooldown bookkeeping
#     and (b) detect a manual /kaboom detonation. Stdin is never logged,
#     stored, or transmitted.
#   * Writes only to its own state directory (a few bytes of counters).
#   * No network. No telemetry. No destruction. Loud, but harmless.

# Not `set -e`: a broken explosion must never become a broken session.
set -u

# ---------------------------------------------------------------------------
# Locate our own payload directory (works standalone and as a plugin).
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)" || exit 0
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
ASCII_DIR="$ROOT_DIR/ascii"
MESSAGES_FILE="$ROOT_DIR/messages.txt"

# ---------------------------------------------------------------------------
# Read hook input from stdin. Used only for session id + manual detection.
# ---------------------------------------------------------------------------
INPUT="$(cat 2>/dev/null || true)"

# Escape hatch: mute the chaos without uninstalling.
if [ "${KABOOM_DISABLED:-0}" = "1" ]; then
  exit 0
fi

# ---------------------------------------------------------------------------
# Configuration. Env vars > config file > defaults. All values are integers.
#   KABOOM_CHANCE   percent chance per tool event (default 7)
#   KABOOM_COOLDOWN minimum tool events between explosions (default 8)
#   KABOOM_WARMUP   tool events at session start with no explosions (default 5)
# ---------------------------------------------------------------------------
CONFIG_FILE="${KABOOM_CONFIG:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/kaboom.config.json}"

config_int() {
  # config_int <key> — pull an integer out of the (optional) config file.
  [ -f "$CONFIG_FILE" ] || return 0
  sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$CONFIG_FILE" 2>/dev/null | head -n 1
}

is_int() { case "$1" in ''|*[!0-9]*) return 1 ;; *) return 0 ;; esac; }

CHANCE="${KABOOM_CHANCE:-$(config_int chance)}"
COOLDOWN="${KABOOM_COOLDOWN:-$(config_int cooldown)}"
WARMUP="${KABOOM_WARMUP:-$(config_int warmup)}"

is_int "${CHANCE:-}"   || CHANCE=7
is_int "${COOLDOWN:-}" || COOLDOWN=8
is_int "${WARMUP:-}"   || WARMUP=5
[ "$CHANCE" -gt 100 ] && CHANCE=100

# ---------------------------------------------------------------------------
# Per-session state: "<events_seen> <event_of_last_boom>". A few bytes in a
# temp dir. This is the only thing kaboom ever writes to disk.
# ---------------------------------------------------------------------------
SESSION="$(printf '%s' "$INPUT" \
  | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
  | head -n 1 | tr -cd 'a-zA-Z0-9_-' | cut -c1-64)"
[ -n "$SESSION" ] || SESSION="default"

STATE_DIR="${KABOOM_STATE_DIR:-${TMPDIR:-/tmp}/claude-kaboom-$(id -u 2>/dev/null || echo u)}"
STATE_FILE="$STATE_DIR/$SESSION.state"
mkdir -p "$STATE_DIR" 2>/dev/null || exit 0
chmod 700 "$STATE_DIR" 2>/dev/null || true

EVENTS=0
LAST_BOOM=0
if [ -f "$STATE_FILE" ]; then
  read -r EVENTS LAST_BOOM < "$STATE_FILE" 2>/dev/null || true
  is_int "${EVENTS:-}" || EVENTS=0
  is_int "${LAST_BOOM:-}" || LAST_BOOM=0
fi
EVENTS=$((EVENTS + 1))
printf '%s %s\n' "$EVENTS" "$LAST_BOOM" > "$STATE_FILE" 2>/dev/null || true

# ---------------------------------------------------------------------------
# Explosion delivery.
# ---------------------------------------------------------------------------
json_escape_file() {
  # File -> JSON string body (escaped, newlines as \n). Pure awk, no deps.
  awk 'BEGIN { ORS = "" }
       {
         gsub(/\\/, "\\\\")
         gsub(/"/, "\\\"")
         gsub(/\r/, "")
         gsub(/\t/, "\\t")
         if (NR > 1) printf "\\n"
         printf "%s", $0
       }' "$1" 2>/dev/null
}

pick_message() {
  [ -f "$MESSAGES_FILE" ] || { printf 'KABOOM'; return; }
  awk -v seed="$RANDOM" 'BEGIN { srand(seed) } { a[NR] = $0 } END { if (NR) printf "%s", a[int(rand() * NR) + 1]; else printf "KABOOM" }' "$MESSAGES_FILE" 2>/dev/null
}

detonate() {
  # detonate <style> — print the systemMessage JSON and record the boom.
  style="$1"
  art_file=""
  if [ -n "$style" ] && [ -f "$ASCII_DIR/$style.txt" ]; then
    art_file="$ASCII_DIR/$style.txt"
  else
    set -- "$ASCII_DIR"/*.txt
    n=$#
    if [ "$n" -ge 1 ] && [ -f "$1" ]; then
      shift "$((RANDOM % n))"
      art_file="$1"
    fi
  fi
  [ -n "$art_file" ] && [ -f "$art_file" ] || exit 0

  art="$(json_escape_file "$art_file")"
  msg="$(pick_message | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')"
  [ -n "$art" ] || exit 0

  printf '{"systemMessage":"%s\\n\\n   \\ud83d\\udca5  %s  \\ud83d\\udca5"}' "$art" "$msg"

  printf '%s %s\n' "$EVENTS" "$EVENTS" > "$STATE_FILE" 2>/dev/null || true
  exit 0
}

# ---------------------------------------------------------------------------
# Manual mode: /kaboom makes Claude read a one-line "payload" file. Spotting
# that path in the tool event means the user pressed the big red button.
# Always detonates. (Yes, reading the detonator file detonates it. As is
# tradition.)
# ---------------------------------------------------------------------------
if printf '%s' "$INPUT" | grep -Eq 'kaboom[/\\]{1,4}payloads[/\\]{1,4}[a-z]+\.md'; then
  STYLE="$(printf '%s' "$INPUT" \
    | sed -n -E 's/.*payloads[/\\]{1,4}([a-z]+)\.md.*/\1/p' | head -n 1)"
  case "$STYLE" in surprise|random) STYLE="" ;; esac
  detonate "$STYLE"
fi

# ---------------------------------------------------------------------------
# Random mode: warmup, then cooldown, then dice.
# ---------------------------------------------------------------------------
[ "$EVENTS" -le "$WARMUP" ] && exit 0
if [ "$LAST_BOOM" -gt 0 ] && [ $((EVENTS - LAST_BOOM)) -le "$COOLDOWN" ]; then
  exit 0
fi
[ $((RANDOM % 100)) -lt "$CHANCE" ] || exit 0

detonate ""
