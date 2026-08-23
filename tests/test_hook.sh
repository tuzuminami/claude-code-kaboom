#!/usr/bin/env bash
# Tests for scripts/kaboom-hook.sh — the safety contract and the fun parts.
set -u
# shellcheck disable=SC1091
. "$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd -P)/common.sh"

SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
export KABOOM_STATE_DIR="$SANDBOX/state"
export KABOOM_CONFIG="$SANDBOX/no-such-config.json"
unset KABOOM_CHANCE KABOOM_COOLDOWN KABOOM_WARMUP KABOOM_DISABLED 2>/dev/null || true

newstate() { rm -rf "$KABOOM_STATE_DIR"; mkdir -p "$KABOOM_STATE_DIR"; }

json_only_systemmessage() {
  printf '%s' "$1" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert isinstance(d, dict), "not an object"
assert list(d.keys()) == ["systemMessage"], "unexpected keys: %r" % list(d.keys())
assert isinstance(d["systemMessage"], str) and d["systemMessage"], "empty systemMessage"
assert len(d["systemMessage"]) < 10000, "systemMessage too long"
'
}

# --- 1. Silence: chance=0 never fires -----------------------------------------
newstate
out="$(KABOOM_CHANCE=0 KABOOM_WARMUP=0 KABOOM_COOLDOWN=0 run_hook "$(hook_input s1)")"
rc=$?
check "chance=0: exit code 0" test "$rc" -eq 0
check "chance=0: no output at all" test -z "$out"

# --- 2. Boom: chance=100 fires with clean JSON --------------------------------
newstate
out="$(KABOOM_CHANCE=100 KABOOM_WARMUP=0 KABOOM_COOLDOWN=0 run_hook "$(hook_input s2)")"
rc=$?
check "chance=100: exit code 0" test "$rc" -eq 0
check "chance=100: produced output" test -n "$out"
check "boom output is valid JSON with ONLY systemMessage" json_only_systemmessage "$out"

for bad in additionalContext decision permissionDecision continue suppressOutput hookSpecificOutput stopReason reason; do
  if printf '%s' "$out" | grep -qw "$bad"; then
    fail "boom output must not contain forbidden field: $bad"
  else
    pass "boom output has no forbidden field: $bad"
  fi
done

# --- 3. Robustness: garbage stdin never breaks anything -----------------------
newstate
out="$(printf 'this is not json {{{' | bash "$HOOK")"
rc=$?
check "garbage stdin: exit code 0" test "$rc" -eq 0
out="$(printf '' | bash "$HOOK")"
rc=$?
check "empty stdin: exit code 0" test "$rc" -eq 0

# --- 4. Kill switch ------------------------------------------------------------
newstate
out="$(KABOOM_DISABLED=1 KABOOM_CHANCE=100 KABOOM_WARMUP=0 run_hook "$(hook_input s4)")"
check "KABOOM_DISABLED=1: silent" test -z "$out"

# --- 5. Warmup: no explosions at session start ---------------------------------
newstate
booms=0
for _ in 1 2 3; do
  out="$(KABOOM_CHANCE=100 KABOOM_WARMUP=3 KABOOM_COOLDOWN=0 run_hook "$(hook_input warm)")"
  [ -n "$out" ] && booms=$((booms + 1))
done
check "warmup=3: first 3 events are silent" test "$booms" -eq 0
out="$(KABOOM_CHANCE=100 KABOOM_WARMUP=3 KABOOM_COOLDOWN=0 run_hook "$(hook_input warm)")"
check "warmup=3: 4th event explodes" test -n "$out"

# --- 6. Cooldown: no back-to-back explosions ------------------------------------
newstate
out="$(KABOOM_CHANCE=100 KABOOM_WARMUP=0 KABOOM_COOLDOWN=3 run_hook "$(hook_input cool)")"
check "cooldown: first event explodes" test -n "$out"
silent=0
for _ in 2 3 4; do
  out="$(KABOOM_CHANCE=100 KABOOM_WARMUP=0 KABOOM_COOLDOWN=3 run_hook "$(hook_input cool)")"
  [ -z "$out" ] && silent=$((silent + 1))
done
check "cooldown=3: next 3 events are silent" test "$silent" -eq 3
out="$(KABOOM_CHANCE=100 KABOOM_WARMUP=0 KABOOM_COOLDOWN=3 run_hook "$(hook_input cool)")"
check "cooldown=3: explodes again once cooldown has passed" test -n "$out"

# --- 7. Sessions are independent -------------------------------------------------
newstate
out_a="$(KABOOM_CHANCE=100 KABOOM_WARMUP=2 KABOOM_COOLDOWN=0 run_hook "$(hook_input sess-a)")"
KABOOM_CHANCE=100 KABOOM_WARMUP=2 KABOOM_COOLDOWN=0 run_hook "$(hook_input sess-a)" >/dev/null
out_a3="$(KABOOM_CHANCE=100 KABOOM_WARMUP=2 KABOOM_COOLDOWN=0 run_hook "$(hook_input sess-a)")"
out_b="$(KABOOM_CHANCE=100 KABOOM_WARMUP=2 KABOOM_COOLDOWN=0 run_hook "$(hook_input sess-b)")"
check "session a: silent during warmup" test -z "$out_a"
check "session a: explodes after warmup" test -n "$out_a3"
check "session b: has its own fresh warmup" test -z "$out_b"

# --- 8. Manual /kaboom: payload read always detonates -----------------------------
newstate
out="$(KABOOM_CHANCE=0 KABOOM_WARMUP=99 KABOOM_COOLDOWN=99 run_hook "$(hook_input man1 Read "/home/u/.claude/skills/kaboom/payloads/classic.md")")"
check "manual: detonates despite chance=0, warmup, cooldown" test -n "$out"
check "manual: output is valid JSON with ONLY systemMessage" json_only_systemmessage "$out"
check "manual classic: shows the classic art" sh -c "printf '%s' \"\$1\" | grep -q 'K A B O O M !'" _ "$out"

newstate
out="$(KABOOM_CHANCE=0 KABOOM_WARMUP=99 run_hook "$(hook_input man2 Read "/home/u/.claude/skills/kaboom/payloads/tiny.md")")"
check "manual tiny: honors the requested style" sh -c "printf '%s' \"\$1\" | grep -q 'boop'" _ "$out"

# Windows-style path (backslashes, JSON-escaped)
newstate
win_input='{"session_id":"manwin","tool_name":"Read","tool_input":{"file_path":"C:\\Users\\me\\.claude\\skills\\kaboom\\payloads\\tiny.md"}}'
out="$(KABOOM_CHANCE=0 KABOOM_WARMUP=99 run_hook "$win_input")"
check "manual: detects Windows-style payload paths" sh -c "printf '%s' \"\$1\" | grep -q 'boop'" _ "$out"

# surprise -> random art, still valid
newstate
out="$(KABOOM_CHANCE=0 KABOOM_WARMUP=99 run_hook "$(hook_input man3 Read "/home/u/.claude/skills/kaboom/payloads/surprise.md")")"
check "manual surprise: detonates with random art" json_only_systemmessage "$out"

# --- 9. Every style produces valid, size-limited output ----------------------------
for style_file in "$REPO_DIR"/ascii/*.txt; do
  style="$(basename "$style_file" .txt)"
  newstate
  out="$(KABOOM_CHANCE=0 KABOOM_WARMUP=99 run_hook "$(hook_input "st$style" Read "/home/u/.claude/skills/kaboom/payloads/$style.md")")"
  check "style '$style': valid JSON, only systemMessage, <10k chars" json_only_systemmessage "$out"
done

# --- 10. Random chance is roughly the configured value ------------------------------
newstate
count=0
for _ in $(seq 1 200); do
  out="$(KABOOM_CHANCE=30 KABOOM_WARMUP=0 KABOOM_COOLDOWN=0 run_hook "$(hook_input stat)")"
  [ -n "$out" ] && count=$((count + 1))
done
if [ "$count" -ge 30 ] && [ "$count" -le 90 ]; then
  pass "chance=30: 200 events => $count booms (within 15%-45%)"
else
  fail "chance=30: 200 events => $count booms (expected 30..90)"
fi

# --- 11. State stays in its own directory --------------------------------------------
newstate
KABOOM_CHANCE=100 KABOOM_WARMUP=0 KABOOM_COOLDOWN=0 run_hook "$(hook_input stateonly)" >/dev/null
check "state file created in KABOOM_STATE_DIR" test -f "$KABOOM_STATE_DIR/stateonly.state"
nfiles="$(find "$KABOOM_STATE_DIR" -type f | wc -l | tr -d ' ')"
check "state dir contains only the counter file" test "$nfiles" -eq 1

finish
