import 'package:characters/characters.dart';
import 'package:gifto/profile/display_name_rules.dart';

/// Client-side list name checks, sharing the display name rules with an 80-
/// character limit; the server stays the source of truth.
sealed class ListNameCheck {
  const ListNameCheck();
}

final class ListNameValid extends ListNameCheck {
  const ListNameValid(this.value);

  /// The trimmed name, as sent to the server.
  final String value;

  @override
  bool operator ==(Object other) =>
      other is ListNameValid && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

final class ListNameRequired extends ListNameCheck {
  const ListNameRequired();
}

final class ListNameTooLong extends ListNameCheck {
  const ListNameTooLong();
}

final class ListNameInvalidCharacters extends ListNameCheck {
  const ListNameInvalidCharacters();
}

const listNameMaxCharacters = 80;

int listNameLength(String value) => value.characters.length;

ListNameCheck checkListName(String raw) {
  if (forbiddenNameCharacters.hasMatch(raw)) {
    return const ListNameInvalidCharacters();
  }
  final value = raw.trim();
  if (value.isEmpty) {
    return const ListNameRequired();
  }
  if (listNameLength(value) > listNameMaxCharacters) {
    return const ListNameTooLong();
  }
  return ListNameValid(value);
}
