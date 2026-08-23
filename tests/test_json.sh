#!/usr/bin/env bash
# Every JSON file in the repo must parse. That includes the plugin manifests.
set -u
# shellcheck disable=SC1091
. "$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd -P)/common.sh"

found=0
while IFS= read -r f; do
  found=$((found + 1))
  check "valid JSON: ${f#"$REPO_DIR"/}" python3 -m json.tool "$f"
done < <(find "$REPO_DIR" -name '*.json' -not -path '*/.git/*' -type f | sort)

check "found the expected JSON files" test "$found" -ge 3

finish
