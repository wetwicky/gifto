import 'package:characters/characters.dart';
import 'package:gifto/profile/display_name_rules.dart';

/// US-GFT-15: client-side wish name and notes checks; the server stays the
/// source of truth (design §5.3).
sealed class WishNameCheck {
  const WishNameCheck();
}

final class WishNameValid extends WishNameCheck {
  const WishNameValid(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is WishNameValid && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

final class WishNameRequired extends WishNameCheck {
  const WishNameRequired();
}

final class WishNameTooLong extends WishNameCheck {
  const WishNameTooLong();
}

final class WishNameInvalidCharacters extends WishNameCheck {
  const WishNameInvalidCharacters();
}

sealed class WishNotesCheck {
  const WishNotesCheck();
}

final class WishNotesValid extends WishNotesCheck {
  const WishNotesValid(this.value);

  /// The trimmed multi-line notes, or null when empty.
  final String? value;

  @override
  bool operator ==(Object other) =>
      other is WishNotesValid && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

final class WishNotesTooLong extends WishNotesCheck {
  const WishNotesTooLong();
}

final class WishNotesInvalidCharacters extends WishNotesCheck {
  const WishNotesInvalidCharacters();
}

const wishNameMaxCharacters = 120;
const wishNotesMaxCharacters = 1000;

/// Same forbidden set as [forbiddenNameCharacters], except line feed (\n) is allowed.
final forbiddenNotesCharacters = RegExp(
  r'[\u0000-\u0009\u000B-\u001F\u007F-\u009F\u2028\u2029\u061C\u200E\u200F'
  r'\u202A-\u202E\u2066-\u2069]',
);

int wishNameLength(String value) => value.trim().characters.length;

int wishNotesLength(String value) =>
    _normalizeLineEndings(value).trim().characters.length;

WishNameCheck checkWishName(String raw) {
  if (forbiddenNameCharacters.hasMatch(raw)) {
    return const WishNameInvalidCharacters();
  }
  final value = raw.trim();
  if (value.isEmpty) {
    return const WishNameRequired();
  }
  if (value.characters.length > wishNameMaxCharacters) {
    return const WishNameTooLong();
  }
  return WishNameValid(value);
}

WishNotesCheck checkWishNotes(String raw) {
  final normalized = _normalizeLineEndings(raw);
  if (forbiddenNotesCharacters.hasMatch(normalized)) {
    return const WishNotesInvalidCharacters();
  }
  final value = normalized.trim();
  if (value.isEmpty) {
    return const WishNotesValid(null);
  }
  if (value.characters.length > wishNotesMaxCharacters) {
    return const WishNotesTooLong();
  }
  return WishNotesValid(value);
}

String _normalizeLineEndings(String raw) =>
    raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
