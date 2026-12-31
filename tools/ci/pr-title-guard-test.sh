#!/usr/bin/env bash
set -euo pipefail
GUARD="$(dirname "$0")/pr-title-guard.sh"
failures=0

expect() { # expect <pass|fail> <head ref> <title>
  local expected="$1" head="$2" title="$3"
  if TITLE="$title" HEAD_REF="$head" bash "$GUARD" >/dev/null 2>&1; then
    [[ "$expected" == pass ]] || { echo "unexpected pass: [$head] $title" >&2; failures=$((failures + 1)); }
  else
    [[ "$expected" == fail ]] || { echo "unexpected failure: [$head] $title" >&2; failures=$((failures + 1)); }
  fi
}

expect pass feature/example 'US-GFT-47: configure releases'
expect pass feature/example 'US-GFT-47: feat: add the screen'
expect pass feature/example 'Add a draw'
expect pass feature/example 'Fix: capital letter is not a type'
expect fail feature/example 'feat(events): add a draw'
expect fail feature/example 'fix!: change the API'
expect fail feature/example 'chore(main): release 1.1.0'
expect fail feature/example 'build(deps): update a dependency'
expect fail feature/example 'refactor(core)!: rename a type'
expect pass release-please--branches--main 'chore(main): release 1.1.0'
expect pass dependabot/pub/apps/gifto/some-package-1.2.3 'build(deps): bump some-package'

message="$(TITLE='feat(events): add a draw' HEAD_REF=feature/example bash "$GUARD" 2>&1 || true)"
grep -qF 'feat(events): add a draw' <<<"$message" || { echo "the error does not name the offending title" >&2; failures=$((failures + 1)); }

if [ "$failures" -ne 0 ]; then
  echo "$failures case(s) failed" >&2
  exit 1
fi
echo 'title guard tests passed'
