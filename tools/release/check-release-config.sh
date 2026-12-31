#!/usr/bin/env bash
# Validates the production client configuration before the release build, and the built APK afterwards.
#   check-release-config.sh              application id and the six repository variables
#   check-release-config.sh --apk <apk>  package, INTERNET permission and embedded configuration of the APK
# Reports every problem before exiting.
# Environment: GRADLE_FILE (default apps/gifto/android/app/build.gradle.kts),
# BUILD_TOOLS (Android build-tools folder; default $ANDROID_HOME/build-tools/36.0.0).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GRADLE_FILE="${GRADLE_FILE:-$ROOT/apps/gifto/android/app/build.gradle.kts}"
EXPECTED_ID="io.github.wetwicky.gifto"
problems=0
problem() { echo "::error::release configuration: $*"; problems=$((problems + 1)); }
finish() {
  if [ "$problems" -ne 0 ]; then
    echo "check-release-config: $problems problem(s)" >&2
    exit 1
  fi
  echo "check-release-config: ok"
  exit 0
}

# Prints the lowercase host of an https:// origin, or fails.
origin_host() {
  [[ "$1" =~ ^https://(\[[0-9A-Fa-f:]+\]|[A-Za-z0-9.-]+)(:[0-9]+)?$ ]] || return 1
  printf '%s\n' "${BASH_REMATCH[1]}" | tr 'A-Z' 'a-z'
}

check_build() {
  if [ ! -f "$GRADLE_FILE" ]; then
    problem "$GRADLE_FILE does not exist"
  else
    local app_id
    app_id="$(sed -n 's/^[[:space:]]*applicationId[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$GRADLE_FILE" | head -n 1)"
    [ "$app_id" = "$EXPECTED_ID" ] || problem "applicationId is '${app_id:-unset}', expected $EXPECTED_ID"
  fi

  local name value
  for name in FIREBASE_PROJECT_ID FIREBASE_API_KEY FIREBASE_APP_ID FIREBASE_MESSAGING_SENDER_ID API_BASE_URL SITE_BASE_URL; do
    [ -n "${!name:-}" ] || problem "$name is not set"
  done

  value="${FIREBASE_PROJECT_ID:-}"
  if [ -n "$value" ]; then
    if [[ "${value,,}" == demo-* ]]; then
      problem "FIREBASE_PROJECT_ID: a demo- project only exists on the emulator"
    elif [[ ! "$value" =~ ^[a-z][a-z0-9-]{4,28}[a-z0-9]$ ]]; then
      problem "FIREBASE_PROJECT_ID is not a valid Firebase project id"
    fi
  fi
  value="${FIREBASE_API_KEY:-}"
  if [ -n "$value" ] && [[ ! "$value" =~ ^AIza[0-9A-Za-z_-]{35}$ ]]; then
    problem "FIREBASE_API_KEY is not a production Firebase API key"
  fi
  value="${FIREBASE_APP_ID:-}"
  if [ -n "$value" ] && [[ ! "$value" =~ ^1:[0-9]+:android:[0-9a-f]+$ ]]; then
    problem "FIREBASE_APP_ID is not the Firebase app id of an Android app"
  fi
  value="${FIREBASE_MESSAGING_SENDER_ID:-}"
  if [ -n "$value" ]; then
    if [[ ! "$value" =~ ^[0-9]+$ ]] || [ "$value" = 000000000000 ]; then
      problem "FIREBASE_MESSAGING_SENDER_ID is not a production Firebase sender id"
    fi
  fi
  local host
  for name in API_BASE_URL SITE_BASE_URL; do
    value="${!name:-}"
    [ -n "$value" ] || continue
    if ! host="$(origin_host "$value")"; then
      problem "$name must be an https:// origin without a path or a trailing slash"
      continue
    fi
    case "$host" in
      localhost|*.localhost|127.0.0.1|10.0.2.2|'[::1]'|*.local)
        problem "$name points to a local host" ;;
    esac
  done
  if [ -n "${FIREBASE_AUTH_EMULATOR_HOST:-}" ]; then
    problem "FIREBASE_AUTH_EMULATOR_HOST is set: a release build never uses the Auth emulator"
  fi
  finish
}

check_apk() {
  local apk="$1"
  if [ ! -f "$apk" ]; then
    problem "$apk does not exist"
    finish
  fi
  local tools="${BUILD_TOOLS:-${ANDROID_HOME:-}/build-tools/36.0.0}"
  local badging package
  if ! badging="$("$tools/aapt2" dump badging "$apk")"; then
    problem "could not read the badging of $apk"
    finish
  fi
  package="$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<<"$badging" | head -n 1)"
  [ "$package" = "$EXPECTED_ID" ] || problem "APK package is '$package', expected $EXPECTED_ID"
  grep -qxF "uses-permission: name='android.permission.INTERNET'" <<<"$badging" \
    || problem "APK does not request android.permission.INTERNET"

  local name
  for name in FIREBASE_PROJECT_ID API_BASE_URL SITE_BASE_URL; do
    [ -n "${!name:-}" ] || problem "$name is not set"
  done
  local api_host site_host
  api_host="$(origin_host "${API_BASE_URL:-}" || true)"
  site_host="$(origin_host "${SITE_BASE_URL:-}" || true)"

  local tmp lib rel bad found
  tmp="$(mktemp -d)"
  unzip -q "$apk" 'lib/*/libapp.so' -d "$tmp" 2>/dev/null || true
  shopt -s nullglob
  local libs=("$tmp"/lib/*/libapp.so)
  if [ "${#libs[@]}" -eq 0 ]; then
    problem "APK contains no lib/*/libapp.so"
  fi
  for lib in "${libs[@]}"; do
    rel="${lib#"$tmp"/}"
    for bad in demo-gifto demo-api-key http://localhost http://127.0.0.1 10.0.2.2; do
      if grep -a -q -F -- "$bad" "$lib"; then
        problem "APK $rel contains the development value '$bad'"
      fi
    done
    for found in "${FIREBASE_PROJECT_ID:-}" "$api_host" "$site_host"; do
      if [ -n "$found" ] && ! grep -a -q -F -- "$found" "$lib"; then
        problem "APK $rel does not contain the production value '$found'"
      fi
    done
  done
  rm -rf "$tmp"
  finish
}

case "$#" in
  0) check_build ;;
  2) if [ "$1" = --apk ]; then check_apk "$2"; fi
     echo "usage: check-release-config.sh [--apk <apk>]" >&2; exit 2 ;;
  *) echo "usage: check-release-config.sh [--apk <apk>]" >&2; exit 2 ;;
esac
