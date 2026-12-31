import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto/core/config/config_error_app.dart';
import 'package:gifto/core/config/firebase_config.dart';
import 'package:gifto/core/config/release_config_guard.dart';
import 'package:gifto/core/config/site_config.dart';
import 'package:gifto/core/l10n/language_preference_store.dart';
import 'package:material_ui/material_ui.dart';

/// What the app starts as: the configuration error for a misconfigured
/// release build, before Firebase and before the app; otherwise the app, once
/// Firebase is started and the device language preference is loaded.
Future<Widget> bootstrapApp({
  required bool isRelease,
  required String projectId,
  required String authEmulatorHost,
  required Future<void> Function() startFirebase,
  LanguagePreferenceStore? languagePreferenceStore,
}) async {
  final refusal = startupRefusal(
    isRelease: isRelease,
    projectId: projectId,
    authEmulatorHost: authEmulatorHost,
    apiKey: firebaseOptions.apiKey,
    appId: firebaseOptions.appId,
    messagingSenderId: firebaseOptions.messagingSenderId,
    apiUrl: apiBaseUrl,
    siteUrl: siteBaseUrl,
  );
  if (refusal != null) {
    return ConfigErrorApp(message: refusal);
  }
  await startFirebase();
  final store =
      languagePreferenceStore ??
      SecureLanguagePreferenceStore(const FlutterSecureStorage());
  final initialLocale = await readInitialLocalePreference(store);
  return LanguagePreferenceScope(
    controller: LanguagePreferenceController(
      store: store,
      initialLocale: initialLocale,
    ),
    child: const SessionScope(child: GiftoApp()),
  );
}
