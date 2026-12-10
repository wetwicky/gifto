# gifto

Flutter client for gifto. See the repository [README](../../README.md).

## Run against the local emulators

The app uses real Firebase unless it is told otherwise. To sign in against
the Firebase Auth emulator (`docker compose up`, port 9099), pass the host
explicitly:

```sh
# web or desktop
flutter run -d chrome --dart-define=FIREBASE_AUTH_EMULATOR_HOST=localhost:9099
# Android emulator (the host machine is 10.0.2.2)
flutter run --dart-define=FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2:9099
```

`FIREBASE_PROJECT_ID` defaults to `demo-gifto`, the project the emulator
serves. Other defines: `API_BASE_URL`, `SITE_BASE_URL`.

If your local Cosmos emulator has a `gifto` database from before `e0ff957`,
delete its `users` container once: profile ids are now derived from the
Firebase uid (ADR 0009), and an old profile would sit beside a new one. The
API recreates the container on first use; nothing needs migrating.

A **release** build refuses to start, and shows an error instead of the app,
when `FIREBASE_AUTH_EMULATOR_HOST` is set or when `FIREBASE_PROJECT_ID` is
empty or starts with `demo-`. Release builds therefore need
`--dart-define=FIREBASE_PROJECT_ID=<real project>` (and the other
`FIREBASE_*` values). The unit and widget tests use fakes and need no
emulator; `flutter build web` and `flutter build apk --debug` in CI need no
define either.
