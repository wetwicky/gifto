import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/profile/display_name_rules.dart';

void main() {
  const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}';

  group('US-GFT-05 display name rules', () {
    test('a valid name is trimmed', () {
      expect(checkDisplayName('  Marie  '), const DisplayNameValid('Marie'));
    });

    test('50 characters are accepted, 51 are too long', () {
      expect(checkDisplayName('a' * 50), DisplayNameValid('a' * 50));
      expect(checkDisplayName('a' * 51), isA<DisplayNameTooLong>());
    });

    test('50 decomposed accents count as 50 characters', () {
      final fifty = 'e\u0301' * 50;
      expect(fifty.length, 100);
      expect(checkDisplayName(fifty), isA<DisplayNameValid>());
      expect(checkDisplayName('e\u0301' * 51), isA<DisplayNameTooLong>());
    });

    test('a family emoji counts as one character', () {
      final fifty = '${'a' * 48} $family';
      expect(displayNameLength(fifty), 50);
      expect(checkDisplayName(fifty), isA<DisplayNameValid>());
      expect(checkDisplayName('a$fifty'), isA<DisplayNameTooLong>());
    });

    test('empty or whitespace-only is required', () {
      expect(checkDisplayName(''), isA<DisplayNameRequired>());
      expect(checkDisplayName('   '), isA<DisplayNameRequired>());
    });

    test(
      'line breaks, tabs and bidi overrides are refused, even at the edges',
      () {
        for (final raw in [
          'Ma\nrie',
          'Marie\t',
          '\tMarie',
          'Marie\u202E',
          'Marie\u2028',
        ]) {
          expect(
            checkDisplayName(raw),
            isA<DisplayNameInvalidCharacters>(),
            reason: raw.codeUnits.toString(),
          );
        }
      },
    );

    test('letters, punctuation, emoji and joiners are allowed', () {
      for (final raw in ['Zoé $family', 'O’Neil-Roy', '李雷', 'Ann\u200CMarie']) {
        expect(checkDisplayName(raw), isA<DisplayNameValid>(), reason: raw);
      }
    });
  });
}
