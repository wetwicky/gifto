#!/usr/bin/env bash
# Runs sign-apk.sh on a real unsigned release APK with a throwaway key (never the release key).
#   BUILD_TOOLS=<android-sdk>/build-tools/36.0.0 tools/release/sign-apk-test.sh apps/gifto/build/app/outputs/apk/release/app-release-unsigned.apk
# Needs keytool, openssl and the build tools. The version.txt given to sign-apk.sh is the APK versionName.
set -uo pipefail
SIGN="$(cd "$(dirname "$0")" && pwd)/sign-apk.sh"
APK="$(realpath "${1:?usage: sign-apk-test.sh <unsigned.apk>}")"
: "${BUILD_TOOLS:?BUILD_TOOLS is not set}"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
failures=0
check() { # check <description> <command...>
  local what="$1"; shift
  if "$@"; then echo "ok   $what"; else echo "FAIL $what"; failures=$((failures + 1)); fi
}

PASS="$(openssl rand -hex 16)"
keytool -genkeypair -keystore "$WORK/test.p12" -storetype PKCS12 -alias gifto-release -keyalg RSA -keysize 2048 \
  -validity 2 -dname "CN=Test" -storepass "$PASS" -keypass "$PASS" >/dev/null 2>&1
FINGERPRINT="$(keytool -exportcert -rfc -keystore "$WORK/test.p12" -alias gifto-release -storepass "$PASS" 2>/dev/null \
  | openssl x509 -noout -fingerprint -sha256 | sed 's/.*=//; s/://g' | tr 'A-F' 'a-f')"
printf -- '- Certificate SHA-256: %s\n' "$FINGERPRINT" > "$WORK/right.md"
printf -- '- Certificate SHA-256: %s\n' "$(printf '0%.0s' $(seq 64))" > "$WORK/wrong.md"
VERSION="$("$BUILD_TOOLS/aapt2" dump badging "$APK" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p")"
printf '%s\n' "$VERSION" > "$WORK/version.txt"
printf '0.0.1\n' > "$WORK/other-version.txt"

run() { # run <name> <signing doc> <previous version> [env...]; output in $WORK/<name>/
  local name="$1" doc="$2" previous="$3"; shift 3
  mkdir -p "$WORK/$name/runner" "$WORK/$name/out"
  env KS_BASE64="$(base64 -w0 "$WORK/test.p12")" KS_PASS="$PASS" KEY_PASS="$PASS" BUILD_TOOLS="$BUILD_TOOLS" \
    SIGNING_DOC="$doc" VERSION_FILE="$WORK/version.txt" PREVIOUS_VERSION="$previous" RUNNER_TEMP="$WORK/$name/runner" "$@" \
    "$SIGN" "$APK" "$WORK/$name/out" > "$WORK/$name/log" 2>&1
}

run good "$WORK/right.md" 0.1.0
check "signs with the right key" test "$?" -eq 0
OUT="$WORK/good/out/gifto-$VERSION.apk"
check "writes gifto-$VERSION.apk" test -f "$OUT"
# shellcheck disable=SC2016 # $1 expands in the inner bash
check "writes gifto-$VERSION.apk.sha256 that matches the APK" \
  bash -c 'cd "$(dirname "$1")" && sha256sum -c --status "$(basename "$1").sha256"' _ "$OUT"
VERIFY="$("$BUILD_TOOLS/apksigner" verify --print-certs -v --min-sdk-version 26 "$OUT" 2>/dev/null)"
check "v1 off" grep -q "Verified using v1 scheme (JAR signing): false" <<<"$VERIFY"
check "v2 on" grep -q "Verified using v2 scheme (APK Signature Scheme v2): true" <<<"$VERIFY"
check "v3 on" grep -q "Verified using v3 scheme (APK Signature Scheme v3): true" <<<"$VERIFY"
check "signed by the throwaway key" grep -q "certificate SHA-256 digest: $FINGERPRINT" <<<"$VERIFY"
check "zip-aligned" "$BUILD_TOOLS/zipalign" -c -P 16 4 "$OUT"
check "the decoded key is deleted" test -z "$(ls -A "$WORK/good/runner")"
# shellcheck disable=SC2016 # $1 and $2 expand in the inner bash
check "the password is not in the log" bash -c '! grep -qF "$1" "$2"' _ "$PASS" "$WORK/good/log"

run wrong-key "$WORK/wrong.md" 0.1.0
check "refuses a key whose certificate is not the recorded one" test "$?" -ne 0
check "leaves no APK after a refused key" test -z "$(ls -A "$WORK/wrong-key/out")"
check "the decoded key is deleted after a refusal" test -z "$(ls -A "$WORK/wrong-key/runner")"

run same-version "$WORK/right.md" "$VERSION"
check "refuses a versionCode that is not above the previous release" test "$?" -ne 0
check "says why" grep -q "not above" "$WORK/same-version/log"

run other-version "$WORK/right.md" 0.1.0 VERSION_FILE="$WORK/other-version.txt"
check "refuses a versionName that differs from version.txt" test "$?" -ne 0
check "says why" grep -q "does not match version.txt" "$WORK/other-version/log"

run no-password "$WORK/right.md" 0.1.0 -u KS_PASS
check "refuses to run without KS_PASS" test "$?" -ne 0

if [ "$failures" -ne 0 ]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
