//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportReservation {
  /// Returns a new [ExportReservation] instance.
  ExportReservation({
    required this.listId,
    required this.wishId,
    required this.visibility,
    required this.createdAt,
  });

  String listId;

  String wishId;

  String visibility;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportReservation &&
    other.listId == listId &&
    other.wishId == wishId &&
    other.visibility == visibility &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (listId.hashCode) +
    (wishId.hashCode) +
    (visibility.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'ExportReservation[listId=$listId, wishId=$wishId, visibility=$visibility, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'listId'] = this.listId;
      json[r'wishId'] = this.wishId;
      json[r'visibility'] = this.visibility;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [ExportReservation] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportReservation? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'listId'), 'Required key "ExportReservation[listId]" is missing from JSON.');
        assert(json[r'listId'] != null, 'Required key "ExportReservation[listId]" has a null value in JSON.');
        assert(json.containsKey(r'wishId'), 'Required key "ExportReservation[wishId]" is missing from JSON.');
        assert(json[r'wishId'] != null, 'Required key "ExportReservation[wishId]" has a null value in JSON.');
        assert(json.containsKey(r'visibility'), 'Required key "ExportReservation[visibility]" is missing from JSON.');
        assert(json[r'visibility'] != null, 'Required key "ExportReservation[visibility]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportReservation[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportReservation[createdAt]" has a null value in JSON.');
        return true;
      }());

      return ExportReservation(
        listId: mapValueOfType<String>(json, r'listId')!,
        wishId: mapValueOfType<String>(json, r'wishId')!,
        visibility: mapValueOfType<String>(json, r'visibility')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<ExportReservation> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportReservation>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportReservation.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportReservation> mapFromJson(dynamic json) {
    final map = <String, ExportReservation>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportReservation.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportReservation-objects as value to a dart map
  static Map<String, List<ExportReservation>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportReservation>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportReservation.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'listId',
    'wishId',
    'visibility',
    'createdAt',
  };
}

