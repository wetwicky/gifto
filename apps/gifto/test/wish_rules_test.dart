import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/wishes/wish_rules.dart';

void main() {
  group('checkWishName', () {
    test('trims valid name and counts grapheme clusters up to 120', () {
      expect(
        checkWishName('  Livre de cuisine  '),
        const WishNameValid('Livre de cuisine'),
      );
      expect(checkWishName('a' * 120), WishNameValid('a' * 120));
      expect(checkWishName('a' * 121), const WishNameTooLong());
    });

    test('refuses empty, whitespace and forbidden characters', () {
      expect(checkWishName(''), const WishNameRequired());
      expect(checkWishName('   '), const WishNameRequired());
      expect(checkWishName('a\nb'), const WishNameInvalidCharacters());
      expect(checkWishName('a\tb'), const WishNameInvalidCharacters());
      expect(checkWishName('a\u202Eb'), const WishNameInvalidCharacters());
    });
  });

  group('checkWishNotes', () {
    test('empty or whitespace becomes null', () {
      expect(checkWishNotes(''), const WishNotesValid(null));
      expect(checkWishNotes('  \n\r\n  '), const WishNotesValid(null));
    });

    test(
      'normalizes line endings, keeps multi-line text, enforces 1000 max',
      () {
        expect(
          checkWishNotes('  édition 2026\r\nRelié\rMerci  '),
          const WishNotesValid('édition 2026\nRelié\nMerci'),
        );
        expect(checkWishNotes('n' * 1000), WishNotesValid('n' * 1000));
        expect(checkWishNotes('n' * 1001), const WishNotesTooLong());
      },
    );

    test(
      'refuses tabs, other control chars, line/paragraph separators and bidi',
      () {
        expect(checkWishNotes('a\tb'), const WishNotesInvalidCharacters());
        expect(checkWishNotes('a\u0000b'), const WishNotesInvalidCharacters());
        expect(checkWishNotes('a\u2028b'), const WishNotesInvalidCharacters());
        expect(checkWishNotes('a\u2066b'), const WishNotesInvalidCharacters());
      },
    );
  });
}
