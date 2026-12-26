import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/l10n/locale_resolution.dart';

/// Device-local explicit language preference, stored separately from browser,
/// OS, or URL hints.
abstract interface class LanguagePreferenceStore {
  Future<Locale?> read();
  Future<void> write(Locale locale);
  Future<void> clear();
}

/// Backed by secure storage on mobile and `localStorage` on the web.
class SecureLanguagePreferenceStore implements LanguagePreferenceStore {
  SecureLanguagePreferenceStore(this._storage);

  static const _key = 'languagePreference';

  final FlutterSecureStorage _storage;

  @override
  Future<Locale?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      return parseSupportedLanguageCode(raw, AppLocalizations.supportedLocales);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(Locale locale) {
    return _storage.write(key: _key, value: locale.languageCode);
  }

  @override
  Future<void> clear() {
    return _storage.delete(key: _key);
  }
}

/// Reads the initial explicit locale preference before the first frame.
/// Any read error or unsupported value resolves to null (follow platform).
Future<Locale?> readInitialLocalePreference(
  LanguagePreferenceStore store,
) async {
  try {
    final stored = await store.read();
    if (stored == null) {
      return null;
    }
    return parseSupportedLanguageCode(
      stored.languageCode,
      AppLocalizations.supportedLocales,
    );
  } catch (_) {
    return null;
  }
}

/// Holds the active explicit locale preference above [SessionScope] so signing
/// out never resets it and updating it rebuilds the app without a restart.
class LanguagePreferenceController extends ValueNotifier<Locale?> {
  LanguagePreferenceController({
    required this.store,
    required Locale? initialLocale,
  }) : super(
         initialLocale == null
             ? null
             : parseSupportedLanguageCode(
                 initialLocale.languageCode,
                 AppLocalizations.supportedLocales,
               ),
       );

  final LanguagePreferenceStore store;

  Future<void> setLocale(Locale locale) async {
    final supported = parseSupportedLanguageCode(
      locale.languageCode,
      AppLocalizations.supportedLocales,
    );
    if (supported == null) {
      return;
    }
    await store.write(supported);
    value = supported;
  }

  Future<void> clear() async {
    await store.clear();
    value = null;
  }
}

/// Exposes [LanguagePreferenceController] to descendants without living inside
/// [SessionScope].
class LanguagePreferenceScope
    extends InheritedNotifier<LanguagePreferenceController> {
  const LanguagePreferenceScope({
    required LanguagePreferenceController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static LanguagePreferenceController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LanguagePreferenceScope>()
        ?.notifier;
  }
}
