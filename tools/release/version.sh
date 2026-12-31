#!/usr/bin/env bash
# Prints "VERSION BUILD_NUMBER" read from version.txt (or the file given as argument).
# BUILD_NUMBER = major * 10000 + minor * 100 + patch; minor and patch must be <= 99,
# so the build number strictly increases as long as the version increases.
# Usage: version.sh [version-file]
set -euo pipefail
FILE="${1:-$(dirname "$0")/../../version.txt}"
VERSION="$(tr -d '[:space:]' < "$FILE")"
if [[ ! "$VERSION" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
  echo "::error::$FILE says '$VERSION', which is not MAJOR.MINOR.PATCH" >&2
  exit 1
fi
MAJOR="${BASH_REMATCH[1]}" MINOR="${BASH_REMATCH[2]}" PATCH="${BASH_REMATCH[3]}"
if (( 10#$MINOR > 99 || 10#$PATCH > 99 )); then
  echo "::error::version $VERSION: minor and patch must be <= 99" >&2
  exit 1
fi
echo "$VERSION $((10#$MAJOR * 10000 + 10#$MINOR * 100 + 10#$PATCH))"
