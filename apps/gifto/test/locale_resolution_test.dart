import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/l10n/locale_resolution.dart';

void main() {
  const supported = AppLocalizations.supportedLocales;

  group('resolveGiftoLocale', () {
    test('resolves regional French locales to fr', () {
      expect(
        resolveGiftoLocale(
          preference: null,
          platformLocales: const [Locale('fr', 'CA')],
          supported: supported,
        ),
        const Locale('fr'),
      );
      expect(
        resolveGiftoLocale(
          preference: null,
          platformLocales: const [Locale('fr', 'FR')],
          supported: supported,
        ),
        const Locale('fr'),
      );
    });

    test('resolves regional English locales to en', () {
      expect(
        resolveGiftoLocale(
          preference: null,
          platformLocales: const [Locale('en', 'GB')],
          supported: supported,
        ),
        const Locale('en'),
      );
    });

    test('falls back to en for unsupported or empty platform locales', () {
      expect(
        resolveGiftoLocale(
          preference: null,
          platformLocales: const [Locale('es', 'ES')],
          supported: supported,
        ),
        const Locale('en'),
      );
      expect(
        resolveGiftoLocale(
          preference: null,
          platformLocales: const [],
          supported: supported,
        ),
        const Locale('en'),
      );
      expect(
        resolveGiftoLocale(
          preference: null,
          platformLocales: null,
          supported: supported,
        ),
        const Locale('en'),
      );
    });

    test('picks the first supported locale in platform preference order', () {
      expect(
        resolveGiftoLocale(
          preference: null,
          platformLocales: const [Locale('es'), Locale('fr', 'CA')],
          supported: supported,
        ),
        const Locale('fr'),
      );
    });

    test('explicit preference overrides platform locales', () {
      expect(
        resolveGiftoLocale(
          preference: const Locale('fr'),
          platformLocales: const [Locale('en', 'US')],
          supported: supported,
        ),
        const Locale('fr'),
      );
      expect(
        resolveGiftoLocale(
          preference: const Locale('en'),
          platformLocales: const [Locale('fr', 'CA')],
          supported: supported,
        ),
        const Locale('en'),
      );
    });

    test('ignores an unsupported explicit preference', () {
      expect(
        resolveGiftoLocale(
          preference: const Locale('de'),
          platformLocales: const [Locale('fr', 'CA')],
          supported: supported,
        ),
        const Locale('fr'),
      );
      expect(
        resolveGiftoLocale(
          preference: const Locale('de'),
          platformLocales: const [Locale('es')],
          supported: supported,
        ),
        const Locale('en'),
      );
    });
  });
}
