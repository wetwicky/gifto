#!/usr/bin/env bash
# Fails when the PR title is a Conventional Commit header.
# GitHub's default merge message puts the PR title in the merge commit body, and release-please reads a conventional
# body as one more commit, so a conventional title would count the change twice. Titles start with the story id.
# Input from the environment (never interpolated into the script): TITLE, HEAD_REF.
set -euo pipefail
: "${TITLE?TITLE is not set}" "${HEAD_REF?HEAD_REF is not set}"

case "$HEAD_REF" in
  release-please--* | dependabot/*)
    echo "pr-title-guard: skipped for $HEAD_REF (its title is generated)"
    exit 0
    ;;
esac

if printf '%s\n' "$TITLE" | head -n 1 | grep -Eq '^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([^)]*\))?!?: '; then
  echo "::error title=PR title is a Conventional Commit header::$TITLE"
  echo "The PR title must NOT be a Conventional Commit header: GitHub copies it into the merge commit body,"
  echo "and release-please would count the change twice. Start it with the story id, e.g. 'US-GFT-47: configure releases'."
  exit 1
fi
echo "pr-title-guard: ok: $TITLE"
