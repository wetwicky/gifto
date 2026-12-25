import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/lists/list_name_rules.dart';

void main() {
  const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}';

  group('US-GFT-14 list name rules', () {
    test('a valid name is trimmed', () {
      expect(checkListName('  No\u00EBl  '), const ListNameValid('No\u00EBl'));
    });

    test('80 characters are accepted, 81 are too long', () {
      expect(checkListName('a' * 80), ListNameValid('a' * 80));
      expect(checkListName('a' * 81), isA<ListNameTooLong>());
      expect(checkListName('a' * 51), ListNameValid('a' * 51));
    });

    test('80 decomposed accents count as 80 characters', () {
      final eighty = 'e\u0301' * 80;
      expect(eighty.length, 160);
      expect(checkListName(eighty), isA<ListNameValid>());
      expect(checkListName('e\u0301' * 81), isA<ListNameTooLong>());
    });

    test('a family emoji counts as one character', () {
      final eighty = '${'a' * 78} $family';
      expect(listNameLength(eighty), 80);
      expect(checkListName(eighty), isA<ListNameValid>());
      expect(checkListName('a$eighty'), isA<ListNameTooLong>());
    });

    test('empty or whitespace-only is required', () {
      expect(checkListName(''), isA<ListNameRequired>());
      expect(checkListName('   '), isA<ListNameRequired>());
    });

    test(
      'line breaks, tabs and bidi overrides are refused, even at the edges',
      () {
        for (final raw in [
          'No\ne\u0308l',
          'No\u00EBl\t',
          '\tNo\u00EBl',
          'No\u00EBl\u202E',
          'No\u00EBl\u2028',
        ]) {
          expect(
            checkListName(raw),
            isA<ListNameInvalidCharacters>(),
            reason: raw.codeUnits.toString(),
          );
        }
      },
    );

    test('letters, punctuation, emoji and joiners are allowed', () {
      for (final raw in [
        'Zo\u00E9 $family',
        'O\u2019Neil-Roy',
        '\u674E\u96F7',
      ]) {
        expect(checkListName(raw), isA<ListNameValid>(), reason: raw);
      }
    });
  });
}
