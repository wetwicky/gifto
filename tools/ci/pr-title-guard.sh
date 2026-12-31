#!/usr/bin/env bash
set -euo pipefail
: "${TITLE?TITLE is not set}"

if [[ "$TITLE" == *$'\n'* ]] ||
   ! printf '%s\n' "$TITLE" | grep -Eq '^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([^()]+\))?!?: [^[:space:]].*$'; then
  echo "::error::PR title must use Conventional Commits syntax"
  exit 1
fi
echo "pr-title-guard: ok"
