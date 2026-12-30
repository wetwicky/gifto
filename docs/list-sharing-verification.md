# Local verification for #12

Checkout: `gifto-issue-12`, branch `feat/issue-12-selective-list-sharing`,
based exactly on #64's `4064db1992759850c7a41c4a66efa27b678312c8`.
Live GitHub stack 65 was read and verified as #63 → #64 before branching.
No GitHub writes or changes to other worktrees were performed.

Tools below are the supplied `gifto-dotnet/dotnet.exe`,
`gifto-flutter-sdk/flutter/bin/flutter.bat` and `dart.bat`, and
`gifto-oasdiff/oasdiff.exe`, under the session's `files` directory.
Flutter uses `PUB_CACHE=<files>/gifto-pub-cache`. Commands run from the
repository root except Flutter/Dart commands, which run from `apps/gifto`.
Arguments below are exactly those executed; tool prefixes are shortened only
to avoid repeating the absolute session directory.

| Command | Result |
| --- | --- |
| `dotnet restore services/api/Gifto.slnx --locked-mode` | Passed; missing new-checkout restore assets. NU1900: environment vulnerability feed unreachable. |
| `flutter pub get --offline` | Passed; missing new-checkout package configuration, supplied cache only. |
| `flutter gen-l10n` | Passed. |
| `dotnet build services/api/Gifto.slnx --no-restore` | Passed. |
| `dotnet test services/api/Gifto.slnx --no-restore --filter FullyQualifiedName~SharingEndpointTests --logger 'console;verbosity=minimal'` | Passed, 9 tests. |
| `dotnet test services/api/Gifto.slnx --no-build --no-restore --filter 'FullyQualifiedName!~Cosmos&FullyQualifiedName!~OnboardingEndpointTests' --logger 'console;verbosity=minimal'` | Passed, 341 tests. |
| `dotnet format services/api/Gifto.slnx --verify-no-changes --no-restore` | Passed; workspace reports feed-related load warnings. |
| `flutter test --no-pub test/sharing_test.dart` | Passed, 20 tests. |
| `flutter test --no-pub` | Passed, 324 tests. |
| `flutter analyze --no-pub` | Passed after correcting one flow-control lint. |
| `flutter build web --no-pub` | Passed, including Wasm dry run. |
| `dotnet build services/api/Gifto.Api/Gifto.Api.csproj --configuration Release --no-restore` | Passed; NU1900 warning only. |
| `npx --yes @stoplight/spectral-cli@6.17.1 lint contracts/openapi.yaml --fail-severity warn` | Passed, no warnings or errors. Repository-pinned validation tool, no dependency manifest change. |
| `oasdiff diff contracts/openapi.yaml services/api/Gifto.Api/obj/Gifto.Api.json --fail-on-diff` | Passed, empty diff for Debug and Release documents. |
| `& 'C:\Program Files\Git\bin\bash.exe' tool/generate-client.sh` followed by `git -c core.safecrlf=false --no-pager diff --exit-code -- clients/dart` | Passed against staged generated output; no drift or new untracked client files. Generator and checksum match the existing script. |
| `python -m unittest discover -s tool -p test_check_comment_hygiene.py` | Passed, 6 tests. |
| `git -c core.safecrlf=false --no-pager diff --cached --check` | Reports only pinned-generator whitespace: trailing spaces/blank EOF lines in generated Dart/README output. Kept byte-for-byte reproducible rather than hand-editing generated code. Handwritten changes have no whitespace errors. |

Early focused-test compile/fixture failures were corrected and rerun without
weakening assertions. An initial broad `FullyQualifiedName!~Cosmos` run was
interrupted after confirming that existing onboarding tests also require the
unavailable emulator; it also exposed missing-grant detail lookup unnecessarily
consulting connections, now corrected and covered by passing existing 404 tests.
A subsequent overlapping build encountered the previous testhost's file lock;
after stopping that bounded test run, the complete feasible suite passed.

`Test-NetConnection localhost -Port 8081 -InformationLevel Quiet` returned
`False`. Cosmos store integration tests and the full emulator-backed API suite
are **not-run locally / blocked by missing emulator**, not skipped in test code.
CI's existing Cosmos service runs these, including the new scoped discovery
and cross-instance revocation-fence assertions. No emulator installation,
cloud access, production access, merge or deployment was attempted.

There are no application dependency or lockfile changes. See
[list-sharing.md](list-sharing.md) for authorization, offline, revocation,
future lifecycle/reservation boundaries, and rollback notes.
