#!/usr/bin/env bash
set -euo pipefail
CHECK="$(cd "$(dirname "$0")" && pwd)/check-target.sh"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OLD=3630e3c6386f4e1bc2cbe9a51f5b7b37e2fbbff2

RESULT="$(bash "$CHECK" "$OLD" automatic)"
[[ "$RESULT" == false ]] || { echo "old release must not be built" >&2; exit 1; }
if bash "$CHECK" "$OLD" recovery >/dev/null 2>&1; then
  echo "old release recovery must be refused" >&2
  exit 1
fi
[[ "$(bash "$CHECK" HEAD automatic)" == true ]]
[[ "$(bash "$CHECK" HEAD recovery)" == true ]]
if bash "$CHECK" not-a-commit automatic >/dev/null 2>&1; then
  echo "invalid commit must be refused" >&2
  exit 1
fi
echo "release target tests passed"
