//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SharingConnection {
  /// Returns a new [SharingConnection] instance.
  SharingConnection({
    required this.id,
    required this.displayName,
    required this.shared,
  });

  String id;

  String? displayName;

  bool shared;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SharingConnection &&
    other.id == id &&
    other.displayName == displayName &&
    other.shared == shared;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (displayName == null ? 0 : displayName!.hashCode) +
    (shared.hashCode);

  @override
  String toString() => 'SharingConnection[id=$id, displayName=$displayName, shared=$shared]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
    if (this.displayName != null) {
      json[r'displayName'] = this.displayName;
    } else {
      json[r'displayName'] = null;
    }
      json[r'shared'] = this.shared;
    return json;
  }

  /// Returns a new [SharingConnection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SharingConnection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "SharingConnection[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "SharingConnection[id]" has a null value in JSON.');
        assert(json.containsKey(r'displayName'), 'Required key "SharingConnection[displayName]" is missing from JSON.');
        assert(json.containsKey(r'shared'), 'Required key "SharingConnection[shared]" is missing from JSON.');
        assert(json[r'shared'] != null, 'Required key "SharingConnection[shared]" has a null value in JSON.');
        return true;
      }());

      return SharingConnection(
        id: mapValueOfType<String>(json, r'id')!,
        displayName: mapValueOfType<String>(json, r'displayName'),
        shared: mapValueOfType<bool>(json, r'shared')!,
      );
    }
    return null;
  }

  static List<SharingConnection> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SharingConnection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SharingConnection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SharingConnection> mapFromJson(dynamic json) {
    final map = <String, SharingConnection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SharingConnection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SharingConnection-objects as value to a dart map
  static Map<String, List<SharingConnection>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SharingConnection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SharingConnection.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'displayName',
    'shared',
  };
}

