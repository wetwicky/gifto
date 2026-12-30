import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/core/l10n/app_localizations.dart';

void main() {
  group('ICU plurals and formatted counters', () {
    test('deleteListConfirmationText formats 0, 1, and many wishes in en', () {
      final en = lookupAppLocalizations(const Locale('en'));

      expect(en.deleteListConfirmationText(0), 'This action is permanent.');
      expect(
        en.deleteListConfirmationText(1),
        'Its wish will also be deleted. This action is permanent.',
      );
      expect(
        en.deleteListConfirmationText(3),
        'Its 3 wishes will also be deleted. This action is permanent.',
      );
    });

    test('deleteListConfirmationText formats 0, 1, and many wishes in fr', () {
      final fr = lookupAppLocalizations(const Locale('fr'));

      expect(fr.deleteListConfirmationText(0), 'Cette action est définitive.');
      expect(
        fr.deleteListConfirmationText(1),
        'Son souhait sera aussi supprimé. Cette action est définitive.',
      );
      expect(
        fr.deleteListConfirmationText(3),
        'Ses 3 souhaits seront aussi supprimés. Cette action est définitive.',
      );
    });

    test('characterCounter uses locale-aware decimal formatting', () {
      final en = lookupAppLocalizations(const Locale('en'));
      final fr = lookupAppLocalizations(const Locale('fr'));

      expect(en.characterCounter(18, 1000), '18/1,000');
      expect(fr.characterCounter(18, 1000), isNot('18/1000'));
      expect(fr.characterCounter(18, 1000), startsWith('18/1'));
      expect(fr.characterCounter(18, 1000), endsWith('000'));
    });
  });
}
