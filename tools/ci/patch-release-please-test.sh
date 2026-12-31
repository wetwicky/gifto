#!/usr/bin/env bash
# Runs patch-release-please.sh on the vendored release-please dist/index.js and on copies with 0 or 2 occurrences
# of the author user lookup. Needs the vendored copy to be unpatched only for the success case.
set -uo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
PATCH="$REPO/tools/ci/patch-release-please.sh"
DIST="$REPO/.github/actions/release-please/dist/index.js"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
failures=0

occurrences() { python3 -c 'import sys; print(sys.stdin.read().count(sys.argv[1]))' "$LOOKUP" < "$1"; }

LOOKUP=$'                    user {\n                      login\n                    }\n'

expect() { # expect <pass|fail> <file> <case name>
  local want="$1" file="$2" name="$3" got
  if "$PATCH" "$file" >"$WORK/out" 2>&1; then got=pass; else got=fail; fi
  if [ "$got" = "$want" ]; then
    echo "ok   $want  $name"
  else
    echo "FAIL want $want, got $got  $name"
    failures=$((failures + 1))
  fi
}

check() { # check <condition name> <command...>
  local name="$1"; shift
  if "$@"; then echo "ok   $name"; else echo "FAIL $name"; failures=$((failures + 1)); fi
}

# Pristine upstream file, if the committed copy is still unpatched; otherwise rebuild it from git.
if [ "$(occurrences "$DIST")" = 1 ]; then cp "$DIST" "$WORK/one.js"; else git -C "$REPO" show "$(git -C "$REPO" log --format=%H --diff-filter=A -- .github/actions/release-please/dist/index.js | tail -n 1):.github/actions/release-please/dist/index.js" > "$WORK/one.js"; fi
cp "$WORK/one.js" "$WORK/before.js"

expect pass "$WORK/one.js" "exactly one occurrence"
if [ "$(occurrences "$WORK/one.js")" != 0 ]; then check "the lookup is gone" false; else check "the lookup is gone" true; fi
changed="$(diff "$WORK/before.js" "$WORK/one.js" | grep -c '^[<>]')"
added="$(diff "$WORK/before.js" "$WORK/one.js" | grep -c '^>')"
if [ "$changed" = 3 ] && [ "$added" = 0 ]; then check "only the 3 lookup lines are removed" true; else check "only the 3 lookup lines are removed" false; fi
check "the author name and email stay" grep -qF $'                  author {\n                    name\n                    email\n                  }' "$WORK/one.js"

expect fail "$WORK/one.js" "already patched (0 occurrences)"

cp "$WORK/before.js" "$WORK/two.js"
printf '%s' "$LOOKUP" >> "$WORK/two.js"
cp "$WORK/two.js" "$WORK/two-before.js"
expect fail "$WORK/two.js" "2 occurrences"
check "2 occurrences: file left unchanged" cmp -s "$WORK/two.js" "$WORK/two-before.js"

expect fail "$WORK/missing.js" "missing file"

if [ "$failures" -ne 0 ]; then
  echo "$failures case(s) failed"
  exit 1
fi
echo "all cases passed"
