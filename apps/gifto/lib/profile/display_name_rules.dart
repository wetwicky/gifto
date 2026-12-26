import 'package:characters/characters.dart';

/// Client-side display name checks, for quick feedback only; the
/// server stays the source of truth.
sealed class DisplayNameCheck {
  const DisplayNameCheck();
}

final class DisplayNameValid extends DisplayNameCheck {
  const DisplayNameValid(this.value);

  /// The trimmed name, as sent to the server.
  final String value;

  @override
  bool operator ==(Object other) =>
      other is DisplayNameValid && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

final class DisplayNameRequired extends DisplayNameCheck {
  const DisplayNameRequired();
}

final class DisplayNameTooLong extends DisplayNameCheck {
  const DisplayNameTooLong();
}

final class DisplayNameInvalidCharacters extends DisplayNameCheck {
  const DisplayNameInvalidCharacters();
}

const displayNameMaxCharacters = 50;

/// Control characters, line and paragraph separators, and bidirectional
/// formatting characters. Shared with list names.
final forbiddenNameCharacters = RegExp(
  r'[\u0000-\u001F\u007F-\u009F\u2028\u2029\u061C\u200E\u200F'
  r'\u202A-\u202E\u2066-\u2069]',
);

int displayNameLength(String value) => value.characters.length;

DisplayNameCheck checkDisplayName(String raw) {
  if (forbiddenNameCharacters.hasMatch(raw)) {
    return const DisplayNameInvalidCharacters();
  }
  final value = raw.trim();
  if (value.isEmpty) {
    return const DisplayNameRequired();
  }
  if (displayNameLength(value) > displayNameMaxCharacters) {
    return const DisplayNameTooLong();
  }
  return DisplayNameValid(value);
}
