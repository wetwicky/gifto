//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OwnReservation {
  /// Returns a new [OwnReservation] instance.
  OwnReservation({
    required this.listId,
    required this.wishId,
    required this.createdAt,
    required this.token,
    required this.visibility,
  });

  String listId;

  String wishId;

  DateTime createdAt;

  String token;

  String visibility;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OwnReservation &&
    other.listId == listId &&
    other.wishId == wishId &&
    other.createdAt == createdAt &&
    other.token == token &&
    other.visibility == visibility;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (listId.hashCode) +
    (wishId.hashCode) +
    (createdAt.hashCode) +
    (token.hashCode) +
    (visibility.hashCode);

  @override
  String toString() => 'OwnReservation[listId=$listId, wishId=$wishId, createdAt=$createdAt, token=$token, visibility=$visibility]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'listId'] = this.listId;
      json[r'wishId'] = this.wishId;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'token'] = this.token;
      json[r'visibility'] = this.visibility;
    return json;
  }

  /// Returns a new [OwnReservation] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OwnReservation? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'listId'), 'Required key "OwnReservation[listId]" is missing from JSON.');
        assert(json[r'listId'] != null, 'Required key "OwnReservation[listId]" has a null value in JSON.');
        assert(json.containsKey(r'wishId'), 'Required key "OwnReservation[wishId]" is missing from JSON.');
        assert(json[r'wishId'] != null, 'Required key "OwnReservation[wishId]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "OwnReservation[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "OwnReservation[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'token'), 'Required key "OwnReservation[token]" is missing from JSON.');
        assert(json[r'token'] != null, 'Required key "OwnReservation[token]" has a null value in JSON.');
        assert(json.containsKey(r'visibility'), 'Required key "OwnReservation[visibility]" is missing from JSON.');
        assert(json[r'visibility'] != null, 'Required key "OwnReservation[visibility]" has a null value in JSON.');
        return true;
      }());

      return OwnReservation(
        listId: mapValueOfType<String>(json, r'listId')!,
        wishId: mapValueOfType<String>(json, r'wishId')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        token: mapValueOfType<String>(json, r'token')!,
        visibility: mapValueOfType<String>(json, r'visibility')!,
      );
    }
    return null;
  }

  static List<OwnReservation> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OwnReservation>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OwnReservation.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OwnReservation> mapFromJson(dynamic json) {
    final map = <String, OwnReservation>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OwnReservation.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OwnReservation-objects as value to a dart map
  static Map<String, List<OwnReservation>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OwnReservation>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OwnReservation.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'listId',
    'wishId',
    'createdAt',
    'token',
    'visibility',
  };
}

