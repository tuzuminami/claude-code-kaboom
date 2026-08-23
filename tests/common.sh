#!/usr/bin/env bash
# Shared helpers for kaboom tests. Sourced by every test_*.sh.

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)"
REPO_DIR="$(dirname "$TESTS_DIR")"
HOOK="$REPO_DIR/scripts/kaboom-hook.sh"

PASS=0
FAIL=0

pass() { PASS=$((PASS + 1)); printf '  ok    %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; }

check() {
  # check <description> <command...>  — pass/fail on the command's exit code.
  desc="$1"
  shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

finish() {
  printf '%s: %d passed, %d failed\n\n' "$(basename "$0")" "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
}

hook_input() {
  # hook_input <session_id> [tool_name] [file_path]
  session="${1:-testsession}"
  tool="${2:-Bash}"
  path="${3:-}"
  if [ -n "$path" ]; then
    printf '{"session_id":"%s","hook_event_name":"PostToolUse","tool_name":"%s","tool_input":{"file_path":"%s"},"tool_response":{"type":"text","text":"ok"}}' \
      "$session" "$tool" "$path"
  else
    printf '{"session_id":"%s","hook_event_name":"PostToolUse","tool_name":"%s","tool_input":{"command":"echo hi"},"tool_response":{"type":"text","text":"ok"}}' \
      "$session" "$tool"
  fi
}

run_hook() {
  # run_hook <stdin-string>
  printf '%s' "$1" | bash "$HOOK"
}
