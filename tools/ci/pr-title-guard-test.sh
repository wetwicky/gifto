#!/usr/bin/env bash
set -euo pipefail
GUARD="$(dirname "$0")/pr-title-guard.sh"

expect() {
  local expected="$1" title="$2"
  if TITLE="$title" bash "$GUARD" >/dev/null 2>&1; then
    [[ "$expected" == pass ]] || { echo "unexpected pass: $title" >&2; exit 1; }
  else
    [[ "$expected" == fail ]] || { echo "unexpected failure: $title" >&2; exit 1; }
  fi
}

expect pass 'feat(events): add a draw'
expect pass 'fix!: change the API'
expect pass 'chore(main): release 1.1.0'
expect pass 'build(deps): update a dependency'
expect fail 'US-GFT-31: add a draw'
expect fail 'feature: add a draw'
expect fail 'feat: '
expect fail $'feat: add a draw\nextra line'
echo 'title guard tests passed'
