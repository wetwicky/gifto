//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ListDetail {
  /// Returns a new [ListDetail] instance.
  ListDetail({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.etag,
    this.wishes = const [],
  });

  String id;

  String name;

  DateTime createdAt;

  DateTime updatedAt;

  String etag;

  List<Wish> wishes;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ListDetail &&
    other.id == id &&
    other.name == name &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.etag == etag &&
    _deepEquality.equals(other.wishes, wishes);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (etag.hashCode) +
    (wishes.hashCode);

  @override
  String toString() => 'ListDetail[id=$id, name=$name, createdAt=$createdAt, updatedAt=$updatedAt, etag=$etag, wishes=$wishes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'etag'] = this.etag;
      json[r'wishes'] = this.wishes;
    return json;
  }

  /// Returns a new [ListDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ListDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ListDetail[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ListDetail[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "ListDetail[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "ListDetail[name]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ListDetail[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ListDetail[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "ListDetail[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "ListDetail[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'etag'), 'Required key "ListDetail[etag]" is missing from JSON.');
        assert(json[r'etag'] != null, 'Required key "ListDetail[etag]" has a null value in JSON.');
        assert(json.containsKey(r'wishes'), 'Required key "ListDetail[wishes]" is missing from JSON.');
        assert(json[r'wishes'] != null, 'Required key "ListDetail[wishes]" has a null value in JSON.');
        return true;
      }());

      return ListDetail(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        etag: mapValueOfType<String>(json, r'etag')!,
        wishes: Wish.listFromJson(json[r'wishes']),
      );
    }
    return null;
  }

  static List<ListDetail> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ListDetail> mapFromJson(dynamic json) {
    final map = <String, ListDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ListDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ListDetail-objects as value to a dart map
  static Map<String, List<ListDetail>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ListDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ListDetail.listFromJson(entry.value, growable: growable,);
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
    'wishes',
  };
}

