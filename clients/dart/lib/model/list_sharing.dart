//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ListSharing {
  /// Returns a new [ListSharing] instance.
  ListSharing({
    required this.etag,
    this.items = const [],
  });

  String etag;

  List<SharingConnection> items;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ListSharing &&
    other.etag == etag &&
    _deepEquality.equals(other.items, items);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (etag.hashCode) +
    (items.hashCode);

  @override
  String toString() => 'ListSharing[etag=$etag, items=$items]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'etag'] = this.etag;
      json[r'items'] = this.items;
    return json;
  }

  /// Returns a new [ListSharing] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ListSharing? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'etag'), 'Required key "ListSharing[etag]" is missing from JSON.');
        assert(json[r'etag'] != null, 'Required key "ListSharing[etag]" has a null value in JSON.');
        assert(json.containsKey(r'items'), 'Required key "ListSharing[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "ListSharing[items]" has a null value in JSON.');
        return true;
      }());

      return ListSharing(
        etag: mapValueOfType<String>(json, r'etag')!,
        items: SharingConnection.listFromJson(json[r'items']),
      );
    }
    return null;
  }

  static List<ListSharing> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListSharing>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListSharing.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ListSharing> mapFromJson(dynamic json) {
    final map = <String, ListSharing>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ListSharing.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ListSharing-objects as value to a dart map
  static Map<String, List<ListSharing>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ListSharing>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ListSharing.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'etag',
    'items',
  };
}

