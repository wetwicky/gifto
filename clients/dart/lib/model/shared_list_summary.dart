//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SharedListSummary {
  /// Returns a new [SharedListSummary] instance.
  SharedListSummary({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.etag,
    required this.ownerDisplayName,
  });

  String id;

  String name;

  DateTime createdAt;

  DateTime updatedAt;

  String etag;

  String? ownerDisplayName;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SharedListSummary &&
    other.id == id &&
    other.name == name &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.etag == etag &&
    other.ownerDisplayName == ownerDisplayName;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (etag.hashCode) +
    (ownerDisplayName == null ? 0 : ownerDisplayName!.hashCode);

  @override
  String toString() => 'SharedListSummary[id=$id, name=$name, createdAt=$createdAt, updatedAt=$updatedAt, etag=$etag, ownerDisplayName=$ownerDisplayName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'etag'] = this.etag;
    if (this.ownerDisplayName != null) {
      json[r'ownerDisplayName'] = this.ownerDisplayName;
    } else {
      json[r'ownerDisplayName'] = null;
    }
    return json;
  }

  /// Returns a new [SharedListSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SharedListSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "SharedListSummary[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "SharedListSummary[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "SharedListSummary[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "SharedListSummary[name]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "SharedListSummary[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "SharedListSummary[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "SharedListSummary[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "SharedListSummary[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'etag'), 'Required key "SharedListSummary[etag]" is missing from JSON.');
        assert(json[r'etag'] != null, 'Required key "SharedListSummary[etag]" has a null value in JSON.');
        assert(json.containsKey(r'ownerDisplayName'), 'Required key "SharedListSummary[ownerDisplayName]" is missing from JSON.');
        return true;
      }());

      return SharedListSummary(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        etag: mapValueOfType<String>(json, r'etag')!,
        ownerDisplayName: mapValueOfType<String>(json, r'ownerDisplayName'),
      );
    }
    return null;
  }

  static List<SharedListSummary> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SharedListSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SharedListSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SharedListSummary> mapFromJson(dynamic json) {
    final map = <String, SharedListSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SharedListSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SharedListSummary-objects as value to a dart map
  static Map<String, List<SharedListSummary>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SharedListSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SharedListSummary.listFromJson(entry.value, growable: growable,);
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
    'ownerDisplayName',
  };
}

