#!/usr/bin/env bash
set -euo pipefail
REF="${1:?usage: check-target.sh <commit> <automatic|recovery>}"
MODE="${2:?usage: check-target.sh <commit> <automatic|recovery>}"
[[ "$MODE" == automatic || "$MODE" == recovery ]] || exit 1
SHA="$(git rev-parse --verify "$REF^{commit}")"
for FILE in tools/release/version.sh tools/release/check-release-config.sh tools/release/sign-apk.sh; do
  if ! git cat-file -e "$SHA:$FILE" 2>/dev/null; then
    MESSAGE="Release $SHA predates $FILE. Leave its draft unpublished and use a newer release; tags are not rewritten."
    if [[ "$MODE" == recovery ]]; then
      echo "::error::$MESSAGE" >&2
      exit 1
    fi
    echo "::notice::$MESSAGE" >&2
    if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
      printf '%s\n' "$MESSAGE" >> "$GITHUB_STEP_SUMMARY"
    fi
    echo false
    exit 0
  fi
done
echo true
