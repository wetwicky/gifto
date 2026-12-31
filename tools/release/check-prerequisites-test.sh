#!/usr/bin/env bash
# Checks tools/release/check-prerequisites.sh, which refuses to build the release APK while a
# production prerequisite is missing: the application id, or the release client configuration.
set -uo pipefail
CHECK="$(cd "$(dirname "$0")" && pwd)/check-prerequisites.sh"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
failures=0

gradle() { # gradle <applicationId>
  printf 'android {\n    defaultConfig {\n        applicationId = "%s"\n    }\n}\n' "$1" > "$WORK/build.gradle.kts"
}

run() { # run <expected pass|fail> <case name> [env...]
  local want="$1" name="$2"; shift 2
  local got=fail
  if env -u FIREBASE_PROJECT_ID -u FIREBASE_API_KEY -u FIREBASE_APP_ID -u FIREBASE_MESSAGING_SENDER_ID \
      -u API_BASE_URL -u SITE_BASE_URL GRADLE_FILE="$WORK/build.gradle.kts" "$@" \
      bash "$CHECK" > "$WORK/out" 2>&1; then got=pass; fi
  if [ "$got" = "$want" ]; then
    echo "ok   $want  $name"
  else
    echo "FAIL want $want, got $got  $name"; sed 's/^/     /' "$WORK/out"; failures=$((failures + 1))
  fi
}

names() { # names <text that the output must contain>
  if grep -qF -- "$1" "$WORK/out"; then echo "ok   names '$1'"; else echo "FAIL output does not name '$1'"; failures=$((failures + 1)); fi
}

FULL=(FIREBASE_PROJECT_ID=gifto-prod FIREBASE_API_KEY=key FIREBASE_APP_ID=1:2:android:3 FIREBASE_MESSAGING_SENDER_ID=2
      API_BASE_URL=https://api.example.test SITE_BASE_URL=https://site.example.test)

gradle io.github.wetwicky.gifto
run pass "all prerequisites present" "${FULL[@]}"
run fail "no client configuration" 
names FIREBASE_PROJECT_ID
names API_BASE_URL
run fail "demo Firebase project" "${FULL[@]}" FIREBASE_PROJECT_ID=demo-gifto
names "demo-"
run fail "API URL is not https" "${FULL[@]}" API_BASE_URL=http://localhost:5080
names API_BASE_URL
run fail "site URL is not https" "${FULL[@]}" SITE_BASE_URL=http://localhost:4280
names SITE_BASE_URL
run fail "missing Firebase app id" "${FULL[@]}" FIREBASE_APP_ID=
names FIREBASE_APP_ID

gradle org.example.placeholder
run fail "placeholder application id" "${FULL[@]}"
names org.example.placeholder

gradle io.github.wetwicky.gifto
run fail "missing Gradle file" "${FULL[@]}" GRADLE_FILE="$WORK/missing.gradle.kts"

if grep -q 'applicationId = "io.github.wetwicky.gifto"' "$ROOT/apps/gifto/android/app/build.gradle.kts"; then
  echo "ok   the repository application id is io.github.wetwicky.gifto"
else
  echo "FAIL the repository application id is not io.github.wetwicky.gifto"; failures=$((failures + 1))
fi

if [ "$failures" -ne 0 ]; then echo "$failures case(s) failed"; exit 1; fi
echo "all cases passed"
