//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ListSummary {
  /// Returns a new [ListSummary] instance.
  ListSummary({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.etag,
  });

  String id;

  String name;

  DateTime createdAt;

  DateTime updatedAt;

  String etag;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ListSummary &&
    other.id == id &&
    other.name == name &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.etag == etag;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (etag.hashCode);

  @override
  String toString() => 'ListSummary[id=$id, name=$name, createdAt=$createdAt, updatedAt=$updatedAt, etag=$etag]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'etag'] = this.etag;
    return json;
  }

  /// Returns a new [ListSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ListSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ListSummary[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ListSummary[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "ListSummary[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "ListSummary[name]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ListSummary[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ListSummary[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "ListSummary[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "ListSummary[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'etag'), 'Required key "ListSummary[etag]" is missing from JSON.');
        assert(json[r'etag'] != null, 'Required key "ListSummary[etag]" has a null value in JSON.');
        return true;
      }());

      return ListSummary(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        etag: mapValueOfType<String>(json, r'etag')!,
      );
    }
    return null;
  }

  static List<ListSummary> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ListSummary> mapFromJson(dynamic json) {
    final map = <String, ListSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ListSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ListSummary-objects as value to a dart map
  static Map<String, List<ListSummary>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ListSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ListSummary.listFromJson(entry.value, growable: growable,);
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
    'etag',
  };
}

