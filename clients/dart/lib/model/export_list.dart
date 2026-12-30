//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportList {
  /// Returns a new [ExportList] instance.
  ExportList({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.sharedWith = const [],
    this.wishes = const [],
  });

  String id;

  String name;

  DateTime createdAt;

  DateTime updatedAt;

  List<String> sharedWith;

  List<ExportWish> wishes;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportList &&
    other.id == id &&
    other.name == name &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    _deepEquality.equals(other.sharedWith, sharedWith) &&
    _deepEquality.equals(other.wishes, wishes);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (sharedWith.hashCode) +
    (wishes.hashCode);

  @override
  String toString() => 'ExportList[id=$id, name=$name, createdAt=$createdAt, updatedAt=$updatedAt, sharedWith=$sharedWith, wishes=$wishes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'sharedWith'] = this.sharedWith;
      json[r'wishes'] = this.wishes;
    return json;
  }

  /// Returns a new [ExportList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ExportList[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ExportList[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "ExportList[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "ExportList[name]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportList[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportList[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "ExportList[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "ExportList[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'sharedWith'), 'Required key "ExportList[sharedWith]" is missing from JSON.');
        assert(json[r'sharedWith'] != null, 'Required key "ExportList[sharedWith]" has a null value in JSON.');
        assert(json.containsKey(r'wishes'), 'Required key "ExportList[wishes]" is missing from JSON.');
        assert(json[r'wishes'] != null, 'Required key "ExportList[wishes]" has a null value in JSON.');
        return true;
      }());

      return ExportList(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        sharedWith: json[r'sharedWith'] is Iterable
            ? (json[r'sharedWith'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        wishes: ExportWish.listFromJson(json[r'wishes']),
      );
    }
    return null;
  }

  static List<ExportList> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportList> mapFromJson(dynamic json) {
    final map = <String, ExportList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportList-objects as value to a dart map
  static Map<String, List<ExportList>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportList.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'createdAt',
    'updatedAt',
    'sharedWith',
    'wishes',
  };
}

