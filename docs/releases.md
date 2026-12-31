# Releases

Run the release workflow manually on `main`. Like Gardeno, release-please
prepares a release PR and, after that PR is merged and the workflow is run
again, creates a tag and a draft GitHub release. Review its changelog before
publication; merge-commit titles can appear alongside their underlying commits.
The repository must permit GitHub Actions to create pull requests. That setting
is currently disabled, so an administrator must enable it before the workflow
can create the release PR.

The initial repository version is 1.0.0, matching the Flutter version at
adoption. `version.txt` and the manifest track repository releases; the
workflow does not update the Flutter version or create, sign, attach, publish,
or deploy app artifacts. Before adding artifact release, establish a real
Android application ID, release signing identity and Firebase configuration,
and define how the Flutter version and build number advance. The existing
Android release configuration uses a debug signing key and must not be shipped.
