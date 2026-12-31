#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
: "${COMMITLINT_HOME:?Set COMMITLINT_HOME to a directory containing commitlint and its conventional config}"
LINT="$COMMITLINT_HOME/node_modules/.bin/commitlint"
WORK="$(mktemp -d "$COMMITLINT_HOME/commitlint-test.XXXXXX")"
trap 'rm -f -- "$WORK/commitlint.config.mjs"; rmdir -- "$WORK"' EXIT
cp "$ROOT/commitlint.config.mjs" "$WORK/commitlint.config.mjs"

expect() {
  local expected="$1" message="$2"
  if printf '%s\n' "$message" | "$LINT" --config "$WORK/commitlint.config.mjs" >/dev/null 2>&1; then
    [[ "$expected" == pass ]] || { echo "unexpected pass: $message" >&2; exit 1; }
  else
    [[ "$expected" == fail ]] || { echo "unexpected failure: $message" >&2; exit 1; }
  fi
}

expect pass 'feat(events): add a draw'
expect pass 'fix!: change the API'
expect pass 'chore(main): release 1.1.0'
expect pass "Merge branch 'main' into feat/example"
expect fail 'fixed stuff'
expect fail 'feature: add a draw'
expect fail 'feat: '
echo 'commitlint config tests passed'
