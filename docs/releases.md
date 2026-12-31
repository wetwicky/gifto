# Releases

Releases are prepared by the release workflow, started by hand on `main` only. Like Gardeno, release-please
prepares a release PR and, after that PR is merged and the workflow is run again, creates a tag `vX.Y.Z`
and a **draft** GitHub release. Nothing is published automatically: the draft is reviewed, its notes are
written, and it is published by hand. Nothing is uploaded anywhere else.

## The two runs

1. **Run 1** opens or updates the release PR (`chore(main): release X.Y.Z`) with the computed version and
   changelog. Its checks wait for approval. Merge it with a merge commit.
2. **Run 2** tags `vX.Y.Z`, creates the draft release, then builds, signs and attaches the artifacts.
3. A run with nothing to release since the last one creates nothing and writes
   "No release created and no release pull request opened" in the job summary.

If the upstream release-please action fails, the workflow retries with the vendored copy in
`.github/actions/release-please/` (see its README). If that fails too, the run fails.

## Version

One product version for the whole repository. `version.txt` is the single source of truth; release-please
updates it and `CHANGELOG.md` in the release PR. After the 1.0.0 baseline, the first release commit is 1.1.0. `apps/gifto/pubspec.yaml` is not rewritten: the release build passes
`--build-name` and `--build-number`.

The Android build number (versionCode) is `major * 10000 + minor * 100 + patch`, computed by
`tools/release/version.sh`: 1.1.0 gives 10100. Minor and patch must stay at or below 99.
The OpenAPI `info.version` is the contract version and is independent of the product version.

## Artifacts

The draft release gets the signed Android APK `gifto-X.Y.Z.apk` and its checksum `gifto-X.Y.Z.apk.sha256`,
plus a build provenance attestation (`gh attestation verify gifto-X.Y.Z.apk -R wetwicky/gifto`).
No web archive, Android App Bundle, container image or iOS build is attached. The API is built and tested
during the release run but not published.

| Job | Does |
|---|---|
| `release-please` | Upstream action, then vendored fallback on failure. |
| `build` | Checks the tag, that its commit is on `main`, and `version.txt`; checks the prerequisites; builds the unsigned release APK; builds and tests the API; uploads the unsigned APK for 1 day. No secret. |
| `sign` | Uses the `release` environment. Signs with `tools/release/sign-apk.sh`, verifies, writes the checksum, deletes the key. |
| `publish` | Refuses a release that is not a draft, attaches the APK and checksum, creates the attestation. Never publishes. |

## Prerequisites for the signed APK

The Android `applicationId` and the iOS bundle identifier are `io.github.wetwicky.gifto`
(iOS tests: `io.github.wetwicky.gifto.RunnerTests`). The main Android manifest requests
`android.permission.INTERNET`.

The `build` job runs `tools/release/check-release-config.sh` and fails, naming each invalid item.
It requires the Android `applicationId` above and these repository variables, passed to the build as
`--dart-define`:

| Repository variable | Required value |
|---|---|
| `FIREBASE_PROJECT_ID` | A valid Firebase project id that does not start with `demo-`. |
| `FIREBASE_API_KEY` | The project's Firebase API key (`AIza` followed by 35 characters). |
| `FIREBASE_APP_ID` | The Android app id, `1:<number>:android:<hex>`. |
| `FIREBASE_MESSAGING_SENDER_ID` | The project number, digits other than `000000000000`. |
| `API_BASE_URL`, `SITE_BASE_URL` | An `https://` origin without a path or a trailing slash, not on a local host. |

These are public client identifiers, stored as GitHub **variables**. `FIREBASE_AUTH_EMULATOR_HOST` must
not be set. After the build, `tools/release/check-release-config.sh --apk <apk>` checks the package and
the `INTERNET` permission, and that the compiled app contains the production project and hosts and no
development values. At startup, a release build also refuses to run with missing or development values.
Debug and profile builds keep the local defaults.

The `sign` job needs the `release` environment secrets `KS_BASE64`, `KS_PASS` and `KEY_PASS`, and the
certificate fingerprint recorded in [release-signing.md](release-signing.md).

Because the tag and the draft exist before `build` runs, a missing prerequisite leaves a draft without an
APK. Once the prerequisite exists, rerun the workflow with `rebuild_tag` set to `vX.Y.Z`: release-please is
skipped, and the APK is rebuilt, signed and attached to that draft. Recovery refuses a draft that already
has an APK, a release that is not a draft, and a tag whose commit is not on `main`.
Recovery builds the tagged commit, so it only works for a tag that contains these release scripts. The 1.1.0
commit predates them: leave the 1.1.0 draft unpublished and ship the first signed APK with the next release.
The workflow checks the tagged source before starting artifact jobs. An automatically created
legacy release gets an explicit notice and no APK; an explicit recovery request for such a tag fails
with the same explanation. Neither path rewrites the tag or builds newer code under an older version.

## Pull request titles and commits

Commits follow Conventional Commits and are checked by `commitlint`. Pull requests are merged with merge
commits, and GitHub copies the PR title into the merge commit body, so a conventional PR title would be
counted twice by release-please. `pr-title-guard` therefore fails when the PR title is a Conventional
Commit header; start titles with the story id, for example `US-GFT-47: configure releases`. The release PR
branch (`release-please--*`) and `dependabot/*` branches are skipped.

## Workflow file

The proposed release workflow is kept in [`tools/ci/workflows/release.yml`](../tools/ci/workflows/release.yml)
and must be copied to `.github/workflows/release.yml` by a maintainer, because the automation token cannot
push workflow files.

## Repository settings

- Allow merge commits with the default merge message; disable squash and rebase merging.
- Allow GitHub Actions to create and approve pull requests.
- Environment `release`: required reviewer, deployment branches limited to `main`.
- Tag ruleset on `v*`: restrict updates and deletions.
