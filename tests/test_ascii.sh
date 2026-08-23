#!/usr/bin/env bash
# Tests for the ASCII art payloads: terminal-safe, UI-safe, UTF-8-safe.
set -u
# shellcheck disable=SC1091
. "$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd -P)/common.sh"

count=0
for art in "$REPO_DIR"/ascii/*.txt; do
  count=$((count + 1))
  name="$(basename "$art")"

  check "$name: not empty" test -s "$art"

  lines="$(wc -l < "$art" | tr -d ' ')"
  check "$name: at most 45 lines (got $lines)" test "$lines" -le 45

  check "$name: valid UTF-8" python3 -c '
import sys
open(sys.argv[1], encoding="utf-8").read()' "$art"

  check "$name: no line wider than 100 chars, no tabs" python3 -c '
import sys
for i, line in enumerate(open(sys.argv[1], encoding="utf-8"), 1):
    line = line.rstrip("\n")
    assert len(line) <= 100, f"line {i} is {len(line)} chars"
    assert "\t" not in line, f"line {i} contains a tab"' "$art"
done
check "at least 10 explosion styles exist (got $count)" test "$count" -ge 10

MSGS="$REPO_DIR/messages.txt"
check "messages.txt exists" test -s "$MSGS"
msg_count="$(grep -c . "$MSGS" | tr -d ' ')"
check "at least 10 one-liners (got $msg_count)" test "$msg_count" -ge 10
check "one-liners stay short" python3 -c '
import sys
for i, line in enumerate(open(sys.argv[1], encoding="utf-8"), 1):
    assert len(line.rstrip("\n")) <= 60, f"line {i} too long"' "$MSGS"

finish
