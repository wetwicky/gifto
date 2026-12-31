# Release signing

Every gifto APK that leaves a machine is signed with one dedicated key. A different application id or
certificate forces users to uninstall the installed app, so `tools/release/sign-apk.sh` refuses to sign
when the certificate is not the one recorded here, and refuses an APK whose package is not
`io.github.wetwicky.gifto`.

- Certificate SHA-256: `not recorded yet` (placeholder: replace it with the 64 lowercase hex digits of the
  release certificate once the key exists; until then, signing fails with "no 'Certificate SHA-256'
  fingerprint recorded")
- Certificate DN: `CN=gifto, O=wetwicky, C=CA`
- Key alias: `gifto-release` (PKCS12, RSA 4096). The keystore and its password are kept outside this
  repository and in the `release` environment secrets (`KS_BASE64`, `KS_PASS`, `KEY_PASS`), never in git.
- Schemes: v2 and v3 on, v1 off; `zipalign -P 16` before signing.

The release build produced by Gradle is unsigned (`signingConfig = null`); only the sign job holds the key.

Check a downloaded APK:

```sh
sha256sum -c gifto-X.Y.Z.apk.sha256
apksigner verify --print-certs -v gifto-X.Y.Z.apk   # "Signer #1 certificate SHA-256 digest" must be the value above
gh attestation verify gifto-X.Y.Z.apk -R wetwicky/gifto
```
