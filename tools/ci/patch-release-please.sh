#!/usr/bin/env bash
# Removes the optional `user { login }` lookup from the commit author block of the merge-commit GraphQL query
# in the vendored release-please-action (.github/actions/release-please/dist/index.js).
# GitHub answers NOT_FOUND for author.user when the author's account is unavailable, and release-please fails.
# Fails, and leaves the file unchanged, unless the lookup appears exactly once, so an action upgrade gets reviewed.
# Not idempotent on purpose: on an already patched file it finds 0 occurrences and fails.
# Usage: tools/ci/patch-release-please.sh [dist/index.js]
set -euo pipefail
FILE="${1:-$(dirname "$0")/../../.github/actions/release-please/dist/index.js}"

if [ ! -f "$FILE" ]; then
  echo "patch-release-please: $FILE does not exist" >&2
  exit 1
fi

python3 - "$FILE" <<'PY'
import sys

path = sys.argv[1]
lookup = "                    user {\n                      login\n                    }\n"
with open(path, encoding="utf-8", newline="") as f:
    text = f.read()

count = text.count(lookup)
if count != 1:
    print(f"patch-release-please: expected exactly 1 occurrence of the author user lookup in {path}, found {count}; nothing changed", file=sys.stderr)
    sys.exit(1)

with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text.replace(lookup, "", 1))
print(f"patch-release-please: removed the author user lookup from {path}")
PY
