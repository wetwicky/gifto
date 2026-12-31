#!/usr/bin/env bash
# Signs the unsigned release APK in the sign job of release.yml (environment release).
#   sign-apk.sh <unsigned.apk> <out-dir>
# Environment: KS_BASE64 (the PKCS12 keystore in base64), KS_PASS, KEY_PASS, BUILD_TOOLS (Android build-tools folder),
# PREVIOUS_VERSION (X.Y.Z of the highest other v* tag, empty for none), SIGNING_DOC (default docs/release-signing.md),
# VERSION_FILE (default version.txt),
# KEY_ALIAS (default gifto-release), RUNNER_TEMP (where the key is decoded, then deleted).
# Writes <out-dir>/gifto-<versionName>.apk and gifto-<versionName>.apk.sha256. Never prints a password.
set -euo pipefail
IN="${1:?usage: sign-apk.sh <unsigned.apk> <out-dir>}"
OUT_DIR="${2:?usage: sign-apk.sh <unsigned.apk> <out-dir>}"
: "${KS_BASE64:?KS_BASE64 is not set}" "${KS_PASS:?KS_PASS is not set}" "${KEY_PASS:?KEY_PASS is not set}"
: "${BUILD_TOOLS:?BUILD_TOOLS is not set}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SIGNING_DOC="${SIGNING_DOC:-$ROOT/docs/release-signing.md}"
VERSION_FILE="${VERSION_FILE:-$ROOT/version.txt}"
KEY_ALIAS="${KEY_ALIAS:-gifto-release}"
PREVIOUS_VERSION="${PREVIOUS_VERSION:-}"
fail() { echo "sign-apk: $*" >&2; exit 1; }

version_code() { # major*10000 + minor*100 + patch, minor and patch below 100
  [[ "$1" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || fail "'$1' is not MAJOR.MINOR.PATCH"
  local major="${BASH_REMATCH[1]}" minor="${BASH_REMATCH[2]}" patch="${BASH_REMATCH[3]}"
  (( 10#$minor < 100 && 10#$patch < 100 )) || fail "'$1': minor and patch must stay below 100"
  echo $(( 10#$major * 10000 + 10#$minor * 100 + 10#$patch ))
}

EXPECTED="$(grep -m1 'Certificate SHA-256' "$SIGNING_DOC" | grep -oE '[0-9a-f]{64}')" \
  || fail "no 'Certificate SHA-256' fingerprint recorded in $SIGNING_DOC"
VERSION="$(tr -d '[:space:]' < "$VERSION_FILE")"
BADGING="$("$BUILD_TOOLS/aapt2" dump badging "$IN" | sed -n 1p)"
NAME="$(sed -n "s/.*versionName='\([^']*\)'.*/\1/p" <<<"$BADGING")"
CODE="$(sed -n "s/.*versionCode='\([^']*\)'.*/\1/p" <<<"$BADGING")"
PACKAGE="$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<<"$BADGING")"
[ "$PACKAGE" = "io.github.wetwicky.gifto" ] || fail "package $PACKAGE is not io.github.wetwicky.gifto"
[ "$NAME" = "$VERSION" ] || fail "versionName $NAME does not match version.txt ($VERSION)"
[ "$CODE" = "$(version_code "$NAME")" ] || fail "versionCode $CODE does not match versionName $NAME"
if [ -n "$PREVIOUS_VERSION" ]; then
  PREVIOUS_CODE="$(version_code "$PREVIOUS_VERSION")"
  (( CODE > PREVIOUS_CODE )) || fail "versionCode $CODE ($NAME) is not above $PREVIOUS_CODE ($PREVIOUS_VERSION)"
fi

KEY_DIR="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/sign-apk.XXXXXX")"
trap 'rm -rf "$KEY_DIR"' EXIT
base64 -d > "$KEY_DIR/release.p12" <<<"$KS_BASE64"

APK="$OUT_DIR/gifto-$NAME.apk"
[ ! -e "$APK" ] || fail "$APK already exists"
"$BUILD_TOOLS/zipalign" -P 16 -f 4 "$IN" "$KEY_DIR/aligned.apk"
"$BUILD_TOOLS/apksigner" sign --ks "$KEY_DIR/release.p12" --ks-key-alias "$KEY_ALIAS" \
  --ks-pass env:KS_PASS --key-pass env:KEY_PASS \
  --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled true \
  --out "$KEY_DIR/signed.apk" "$KEY_DIR/aligned.apk"

VERIFY="$("$BUILD_TOOLS/apksigner" verify --print-certs -v --min-sdk-version 26 "$KEY_DIR/signed.apk")"
grep -q "Verified using v1 scheme (JAR signing): false" <<<"$VERIFY" || fail "v1 signing is on"
grep -q "Verified using v2 scheme (APK Signature Scheme v2): true" <<<"$VERIFY" || fail "v2 signing is off"
grep -q "Verified using v3 scheme (APK Signature Scheme v3): true" <<<"$VERIFY" || fail "v3 signing is off"
ACTUAL="$(sed -n 's/^Signer #1 certificate SHA-256 digest: //p' <<<"$VERIFY")"
[ "$ACTUAL" = "$EXPECTED" ] || fail "certificate SHA-256 $ACTUAL is not the recorded $EXPECTED: do not ship"

mkdir -p "$OUT_DIR"
mv "$KEY_DIR/signed.apk" "$APK"
(cd "$OUT_DIR" && sha256sum "gifto-$NAME.apk" > "gifto-$NAME.apk.sha256")
SUMMARY="gifto-$NAME.apk: versionCode $CODE, certificate SHA-256 $ACTUAL, APK SHA-256 $(cut -d' ' -f1 "$APK.sha256")"
echo "$SUMMARY"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then echo "$SUMMARY" >> "$GITHUB_STEP_SUMMARY"; fi
