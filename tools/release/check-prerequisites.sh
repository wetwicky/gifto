#!/usr/bin/env bash
# Refuses to build the release APK while a production prerequisite is missing, and names each missing item.
# Checks, before the build:
#   - applicationId in the Android Gradle file is io.github.wetwicky.gifto;
#   - FIREBASE_PROJECT_ID is set and is not a demo- project;
#   - FIREBASE_API_KEY, FIREBASE_APP_ID and FIREBASE_MESSAGING_SENDER_ID are set;
#   - API_BASE_URL and SITE_BASE_URL are set and start with https://.
# The client configuration comes from repository variables, passed by the release workflow.
# Environment: GRADLE_FILE (default apps/gifto/android/app/build.gradle.kts).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GRADLE_FILE="${GRADLE_FILE:-$ROOT/apps/gifto/android/app/build.gradle.kts}"
EXPECTED_ID="io.github.wetwicky.gifto"
problems=0
problem() { echo "::error::release prerequisite: $*"; problems=$((problems + 1)); }

if [ ! -f "$GRADLE_FILE" ]; then
  problem "$GRADLE_FILE does not exist"
else
  APP_ID="$(sed -n 's/^[[:space:]]*applicationId[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$GRADLE_FILE" | head -n 1)"
  if [ "$APP_ID" != "$EXPECTED_ID" ]; then
    problem "applicationId is '${APP_ID:-unset}', expected $EXPECTED_ID"
  fi
fi

PROJECT_ID="${FIREBASE_PROJECT_ID:-}"
if [ -z "$PROJECT_ID" ]; then
  problem "FIREBASE_PROJECT_ID is not set"
elif [[ "${PROJECT_ID,,}" == demo-* ]]; then
  problem "FIREBASE_PROJECT_ID is '$PROJECT_ID': a demo- project only exists on the emulator"
fi
for name in FIREBASE_API_KEY FIREBASE_APP_ID FIREBASE_MESSAGING_SENDER_ID; do
  [ -n "${!name:-}" ] || problem "$name is not set"
done
for name in API_BASE_URL SITE_BASE_URL; do
  value="${!name:-}"
  if [ -z "$value" ]; then
    problem "$name is not set"
  elif [[ "$value" != https://* ]]; then
    problem "$name is '$value', expected an https:// URL"
  fi
done

if [ "$problems" -ne 0 ]; then
  echo "check-prerequisites: $problems missing prerequisite(s); no APK is built" >&2
  exit 1
fi
echo "check-prerequisites: ok"
