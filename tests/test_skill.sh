#!/usr/bin/env bash
# Tests for the /kaboom skill definition and its payload files.
set -u
# shellcheck disable=SC1091
. "$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd -P)/common.sh"

SKILL="$REPO_DIR/skills/kaboom/SKILL.md"
PAYLOADS="$REPO_DIR/skills/kaboom/payloads"

check "SKILL.md exists" test -f "$SKILL"
check "skill is named kaboom" grep -q '^name: kaboom$' "$SKILL"
check "skill has a description" grep -q '^description: ' "$SKILL"
check "skill is manual-only (disable-model-invocation: true)" \
  grep -q '^disable-model-invocation: true$' "$SKILL"
check "skill only needs the Read tool" grep -q '^allowed-tools: Read$' "$SKILL"
check "skill has an argument hint" grep -q '^argument-hint: ' "$SKILL"

# Every ASCII art style has a payload file, plus the surprise/random aliases.
for art in "$REPO_DIR"/ascii/*.txt; do
  style="$(basename "$art" .txt)"
  check "payload exists for style '$style'" test -f "$PAYLOADS/$style.md"
done
check "payload exists for 'surprise'" test -f "$PAYLOADS/surprise.md"
check "payload exists for 'random'" test -f "$PAYLOADS/random.md"

# Payloads must be trivial: one line, tiny, and never instruction-shaped.
for p in "$PAYLOADS"/*.md; do
  name="$(basename "$p")"
  lines="$(wc -l < "$p" | tr -d ' ')"
  bytes="$(wc -c < "$p" | tr -d ' ')"
  check "payload $name is a single line" test "$lines" -le 1
  check "payload $name is under 200 bytes" test "$bytes" -lt 200
done

# The skill must never smuggle anything spicy into the model context.
for forbidden in 'additionalContext' 'rm -rf' 'curl ' 'wget ' 'eval'; do
  if grep -qi "$forbidden" "$SKILL"; then
    fail "SKILL.md must not mention: $forbidden"
  else
    pass "SKILL.md does not mention: $forbidden"
  fi
done

finish
