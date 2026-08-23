#!/usr/bin/env bash
# Run the whole kaboom test suite. Exits non-zero if anything failed.
set -u
TESTS_DIR="$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd -P)"

failed=0
for t in "$TESTS_DIR"/test_*.sh; do
  printf '== %s ==\n' "$(basename "$t")"
  if ! bash "$t"; then
    failed=1
  fi
done

if [ "$failed" -eq 0 ]; then
  printf '💥 all tests passed. nothing was damaged.\n'
else
  printf '💣 some tests failed.\n'
fi
exit "$failed"
