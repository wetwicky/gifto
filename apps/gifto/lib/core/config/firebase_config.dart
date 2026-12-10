import 'package:firebase_core/firebase_core.dart';

/// Firebase project the app signs in with. Defaults to the local
/// `demo-gifto` project, which only the Auth emulator serves. Real values
/// come with the cloud deploy (`--dart-define=FIREBASE_*`); a release build
/// refuses to start on the demo project (`release_config_guard.dart`).
const _projectId = String.fromEnvironment(
  'FIREBASE_PROJECT_ID',
  defaultValue: 'demo-gifto',
);
const _apiKey = String.fromEnvironment(
  'FIREBASE_API_KEY',
  defaultValue: 'demo-api-key',
);
const _appId = String.fromEnvironment(
  'FIREBASE_APP_ID',
  defaultValue: '1:000000000000:web:0000000000000000',
);
const _messagingSenderId = String.fromEnvironment(
  'FIREBASE_MESSAGING_SENDER_ID',
  defaultValue: '000000000000',
);

const firebaseOptions = FirebaseOptions(
  apiKey: _apiKey,
  appId: _appId,
  messagingSenderId: _messagingSenderId,
  projectId: _projectId,
  authDomain: '$_projectId.firebaseapp.com',
);

/// `host:port` of the Firebase Auth emulator. Empty by default, so the app
/// uses real Firebase; dev runs pass it explicitly:
/// `--dart-define=FIREBASE_AUTH_EMULATOR_HOST=localhost:9099`
/// (`10.0.2.2:9099` from an Android emulator). A release build refuses to
/// start when it is set.
const firebaseAuthEmulatorHost = String.fromEnvironment(
  'FIREBASE_AUTH_EMULATOR_HOST',
);
