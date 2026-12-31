#!/usr/bin/env bash
# Checks tools/release/check-release-config.sh before and after the release build.
# Usage: check-release-config-test.sh [release-apk-built-with-defaults]   (needs BUILD_TOOLS for the real APK)
set -uo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/../.." && pwd)"
CHECK="$DIR/check-release-config.sh"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
failures=0

ok() { echo "ok   $*"; }
ko() { echo "FAIL $*"; failures=$((failures + 1)); }

KEY="AIza$(printf 'a%.0s' $(seq 35))"

gradle() { # gradle <applicationId>
  printf 'android {\n    defaultConfig {\n        applicationId = "%s"\n    }\n}\n' "$1" > "$WORK/build.gradle.kts"
}

# check <pass|fail> <case name> <text the output must contain, or -> [VAR=value ...] [-- <script args>]
# Prefix the case name with "bare:" to start without any configuration.
check() {
  local want="$1" name="$2" needle="$3"; shift 3
  local vars=(FIREBASE_PROJECT_ID=gifto-prod "FIREBASE_API_KEY=$KEY" FIREBASE_APP_ID=1:2:android:abc3 FIREBASE_MESSAGING_SENDER_ID=2
              API_BASE_URL=https://api.example.test SITE_BASE_URL=https://site.example.test)
  if [[ "$name" == bare:* ]]; then vars=(); fi
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do vars+=("$1"); shift; done
  [ "$#" -gt 0 ] && shift
  local got=fail
  if env -u FIREBASE_PROJECT_ID -u FIREBASE_API_KEY -u FIREBASE_APP_ID -u FIREBASE_MESSAGING_SENDER_ID \
      -u API_BASE_URL -u SITE_BASE_URL -u FIREBASE_AUTH_EMULATOR_HOST \
      GRADLE_FILE="$WORK/build.gradle.kts" BUILD_TOOLS="$WORK/bt" "${vars[@]}" \
      bash "$CHECK" "$@" > "$WORK/out" 2>&1; then got=pass; fi
  if [ "$got" = "$want" ] && { [ "$needle" = - ] || grep -qF -- "$needle" "$WORK/out"; }; then
    ok "$want  $name"
  else
    ko "want $want, got $got  $name (expected output containing '$needle')"; sed 's/^/     /' "$WORK/out"
  fi
}

gradle io.github.wetwicky.gifto
check pass "all prerequisites present" -
check fail "bare: no client configuration" "FIREBASE_PROJECT_ID is not set"
for n in FIREBASE_API_KEY FIREBASE_APP_ID FIREBASE_MESSAGING_SENDER_ID API_BASE_URL SITE_BASE_URL; do
  if grep -qF "$n is not set" "$WORK/out"; then ok "bare output reports $n"; else ko "bare output does not report $n"; fi
done

check fail "demo project" "demo-" FIREBASE_PROJECT_ID=demo-gifto
check fail "demo project in upper case" "demo-" FIREBASE_PROJECT_ID=DEMO-gifto
check fail "malformed project id" "FIREBASE_PROJECT_ID" FIREBASE_PROJECT_ID=Gifto_Prod
check pass "fallback project id" - FIREBASE_PROJECT_ID=gifto-prod-wetwicky
check fail "demo API key" "FIREBASE_API_KEY" FIREBASE_API_KEY=demo-api-key
check fail "malformed API key" "FIREBASE_API_KEY" FIREBASE_API_KEY=key
check fail "web app id" "FIREBASE_APP_ID" FIREBASE_APP_ID=1:2:web:abc3
check fail "missing Firebase app id" "FIREBASE_APP_ID is not set" FIREBASE_APP_ID=
check fail "demo sender id" "FIREBASE_MESSAGING_SENDER_ID" FIREBASE_MESSAGING_SENDER_ID=000000000000
check fail "non-numeric sender id" "FIREBASE_MESSAGING_SENDER_ID" FIREBASE_MESSAGING_SENDER_ID=12a
check fail "Auth emulator host set" "FIREBASE_AUTH_EMULATOR_HOST" FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2:9099

check fail "API URL is not https" "API_BASE_URL" API_BASE_URL=http://api.example.test
check fail "API URL with trailing slash" "API_BASE_URL" API_BASE_URL=https://api.example.test/
check fail "API URL with path" "API_BASE_URL" API_BASE_URL=https://api.example.test/v1
for host in localhost 127.0.0.1 10.0.2.2 '[::1]' printer.local LOCALHOST localhost:8443; do
  check fail "site URL on local host $host" "SITE_BASE_URL" SITE_BASE_URL="https://$host"
done
check fail "URL with user information" "SITE_BASE_URL" SITE_BASE_URL=https://user@site.example.test

gradle org.example.placeholder
check fail "wrong application id" "org.example.placeholder"
gradle io.github.wetwicky.gifto
check fail "missing Gradle file" "does not exist" GRADLE_FILE="$WORK/missing.gradle.kts"
check fail "unknown argument" "usage" -- --unknown

mkdir -p "$WORK/bt"
cat > "$WORK/bt/aapt2" <<'EOF'
#!/usr/bin/env bash
unzip -p "$3" badging.txt
EOF
chmod +x "$WORK/bt/aapt2"

# apk <name> <package> <internet yes|no> [library content ...]
apk() {
  local name="$1" pkg="$2" internet="$3"; shift 3
  python3 - "$WORK/$name.apk" "$pkg" "$internet" "$@" <<'PY'
import sys, zipfile
path, pkg, internet, *contents = sys.argv[1:]
with zipfile.ZipFile(path, "w") as z:
    lines = [f"package: name='{pkg}' versionCode='10100' versionName='1.1.0'"]
    if internet == "yes":
        lines.append("uses-permission: name='android.permission.INTERNET'")
    z.writestr("badging.txt", "\n".join(lines) + "\n")
    for i, c in enumerate(contents):
        z.writestr(f"lib/abi{i}/libapp.so", b"\0" + c.encode() + b"\0")
PY
}

GOOD="gifto-prod https://api.example.test https://site.example.test"
apk good io.github.wetwicky.gifto yes "$GOOD"
check pass "APK with production configuration" "ok" -- --apk "$WORK/good.apk"
apk wrongpkg org.example.placeholder yes "$GOOD"
check fail "APK with wrong package" "org.example.placeholder" -- --apk "$WORK/wrongpkg.apk"
apk nointernet io.github.wetwicky.gifto no "$GOOD"
check fail "APK without INTERNET" "android.permission.INTERNET" -- --apk "$WORK/nointernet.apk"
for bad in demo-gifto demo-api-key http://localhost http://127.0.0.1 10.0.2.2; do
  apk forbidden io.github.wetwicky.gifto yes "$GOOD" "$GOOD $bad"
  check fail "APK containing $bad" "$bad" -- --apk "$WORK/forbidden.apk"
done
apk missing io.github.wetwicky.gifto yes "gifto-prod https://api.example.test"
check fail "APK missing the site host" "site.example.test" -- --apk "$WORK/missing.apk"
apk nolib io.github.wetwicky.gifto yes
check fail "APK without Dart code" "libapp.so" -- --apk "$WORK/nolib.apk"
check fail "missing APK file" "does not exist" -- --apk "$WORK/absent.apk"

if grep -q 'applicationId = "io.github.wetwicky.gifto"' "$ROOT/apps/gifto/android/app/build.gradle.kts"; then
  ok "the repository application id is io.github.wetwicky.gifto"
else
  ko "the repository application id is not io.github.wetwicky.gifto"
fi

if [ "$#" -gt 0 ]; then
  DEFAULT_APK="$1"
  : "${BUILD_TOOLS:?BUILD_TOOLS is needed to check a real release APK}"
  if env FIREBASE_PROJECT_ID=gifto-prod API_BASE_URL=https://api.example.test SITE_BASE_URL=https://site.example.test \
      BUILD_TOOLS="$BUILD_TOOLS" bash "$CHECK" --apk "$DEFAULT_APK" > "$WORK/out" 2>&1; then
    ko "a release APK built with defaults was accepted"
  elif grep -qF "demo-gifto" "$WORK/out"; then
    ok "fail  a release APK built with defaults"
  else
    ko "a release APK built with defaults failed for another reason"; sed 's/^/     /' "$WORK/out"
  fi
fi

if [ "$failures" -ne 0 ]; then echo "$failures case(s) failed"; exit 1; fi
echo "all cases passed"
