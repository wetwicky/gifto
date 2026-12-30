import 'package:flutter/widgets.dart';

/// Default fallback locale when neither an explicit preference nor any
/// platform locale matches a supported language.
const fallbackLocale = Locale('en');

/// Returns a supported language-only [Locale] matching [code], or null if
/// [code] is absent or unsupported.
Locale? parseSupportedLanguageCode(String? code, Iterable<Locale> supported) {
  if (code == null || code.isEmpty) {
    return null;
  }
  final normalized = code.trim().toLowerCase();
  for (final candidate in supported) {
    if (candidate.languageCode.toLowerCase() == normalized) {
      return Locale(candidate.languageCode);
    }
  }
  return null;
}

/// Resolves the active locale from an explicit [preference], then the ordered
/// [platformLocales] (matching by language code so regional tags such as
/// `fr-CA` resolve to `fr`), and finally [fallbackLocale].
Locale resolveGiftoLocale({
  required Locale? preference,
  required List<Locale>? platformLocales,
  required Iterable<Locale> supported,
}) {
  if (preference != null) {
    final matched = parseSupportedLanguageCode(
      preference.languageCode,
      supported,
    );
    if (matched != null) {
      return matched;
    }
  }
  for (final wanted in platformLocales ?? const <Locale>[]) {
    final matched = parseSupportedLanguageCode(wanted.languageCode, supported);
    if (matched != null) {
      return matched;
    }
  }
  return fallbackLocale;
}
