#!/usr/bin/env bash
# Checks tools/release/version.sh: prints "VERSION BUILD_NUMBER" from version.txt,
# with BUILD_NUMBER = major * 10000 + minor * 100 + patch.
set -uo pipefail
VERSION_SH="$(cd "$(dirname "$0")" && pwd)/version.sh"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
failures=0

expect() { # expect <version.txt content> <expected output> <expected exit 0|nonzero>
  local content="$1" want="$2" want_exit="$3" got status
  printf '%s\n' "$content" > "$WORK/version.txt"
  got="$(bash "$VERSION_SH" "$WORK/version.txt" 2>"$WORK/err")"; status=$?
  if [ "$want_exit" = 0 ]; then
    if [ "$status" -eq 0 ] && [ "$got" = "$want" ]; then echo "ok   $content -> $got"; return; fi
  elif [ "$status" -ne 0 ]; then
    echo "ok   $content rejected: $(tr '\n' ' ' < "$WORK/err")"; return
  fi
  echo "FAIL $content: exit $status, output '$got'"; failures=$((failures + 1))
}

expect 1.0.0 "1.0.0 10000" 0
expect 1.1.0 "1.1.0 10100" 0
expect 1.1.1 "1.1.1 10101" 0
expect 2.0.0 "2.0.0 20000" 0
expect 1.99.99 "1.99.99 19999" 0
expect $'1.1.0\n' "1.1.0 10100" 0
expect 1.100.0 "" 1
expect 1.0.100 "" 1
expect 1.1 "" 1
expect 1.1.0-beta "" 1
expect "" "" 1

if [ "$failures" -ne 0 ]; then echo "$failures case(s) failed"; exit 1; fi
echo "all cases passed"
