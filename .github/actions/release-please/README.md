# Vendored release-please-action

Fallback for the release workflow when the upstream action fails.

- Upstream: https://github.com/googleapis/release-please-action
- Commit: `27f1e904f8f8f51ba798e71484ab92895a74d0dc`
- Tag: `v5.0.4`
- Licence: Apache-2.0 (see `LICENSE`)

Copied unchanged: `action.yml`, `LICENSE` and all of `dist/` (the runtime is `dist/index.js`,
which reads the `*.hbs` templates next to it). Nothing else from upstream is needed at runtime.

Local change: `dist/index.js` has the optional `user { login }` lookup removed from the commit
author block of the merge-commit GraphQL query, by `tools/ci/patch-release-please.sh`.
GitHub answers `NOT_FOUND` for that field when a commit author's account is unavailable, and
release-please treats it as fatal. The field is only used by `include-commit-authors`, which
this repository does not enable.

## Re-vendor (for example to upgrade)

```sh
git clone https://github.com/googleapis/release-please-action /tmp/rpa
git -C /tmp/rpa checkout <new SHA>
DEST=.github/actions/release-please
rm -rf "$DEST/dist" && cp -a /tmp/rpa/action.yml /tmp/rpa/LICENSE /tmp/rpa/dist "$DEST/"
# update the commit and tag above, commit the pristine copy, then:
tools/ci/patch-release-please.sh   # fails unless the lookup appears exactly once: review on failure
```
