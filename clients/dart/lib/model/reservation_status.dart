//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReservationStatus {
  /// Returns a new [ReservationStatus] instance.
  ReservationStatus({
    required this.wishId,
    required this.displayName,
    required this.isMine,
    required this.token,
    required this.visibility,
  });

  String wishId;

  String? displayName;

  bool isMine;

  String? token;

  String? visibility;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReservationStatus &&
    other.wishId == wishId &&
    other.displayName == displayName &&
    other.isMine == isMine &&
    other.token == token &&
    other.visibility == visibility;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (wishId.hashCode) +
    (displayName == null ? 0 : displayName!.hashCode) +
    (isMine.hashCode) +
    (token == null ? 0 : token!.hashCode) +
    (visibility == null ? 0 : visibility!.hashCode);

  @override
  String toString() => 'ReservationStatus[wishId=$wishId, displayName=$displayName, isMine=$isMine, token=$token, visibility=$visibility]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'wishId'] = this.wishId;
    if (this.displayName != null) {
      json[r'displayName'] = this.displayName;
    } else {
      json[r'displayName'] = null;
    }
      json[r'isMine'] = this.isMine;
    if (this.token != null) {
      json[r'token'] = this.token;
    } else {
      json[r'token'] = null;
    }
    if (this.visibility != null) {
      json[r'visibility'] = this.visibility;
    } else {
      json[r'visibility'] = null;
    }
    return json;
  }

  /// Returns a new [ReservationStatus] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReservationStatus? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'wishId'), 'Required key "ReservationStatus[wishId]" is missing from JSON.');
        assert(json[r'wishId'] != null, 'Required key "ReservationStatus[wishId]" has a null value in JSON.');
        assert(json.containsKey(r'displayName'), 'Required key "ReservationStatus[displayName]" is missing from JSON.');
        assert(json.containsKey(r'isMine'), 'Required key "ReservationStatus[isMine]" is missing from JSON.');
        assert(json[r'isMine'] != null, 'Required key "ReservationStatus[isMine]" has a null value in JSON.');
        assert(json.containsKey(r'token'), 'Required key "ReservationStatus[token]" is missing from JSON.');
        assert(json.containsKey(r'visibility'), 'Required key "ReservationStatus[visibility]" is missing from JSON.');
        return true;
      }());

      return ReservationStatus(
        wishId: mapValueOfType<String>(json, r'wishId')!,
        displayName: mapValueOfType<String>(json, r'displayName'),
        isMine: mapValueOfType<bool>(json, r'isMine')!,
        token: mapValueOfType<String>(json, r'token'),
        visibility: mapValueOfType<String>(json, r'visibility'),
      );
    }
    return null;
  }

  static List<ReservationStatus> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReservationStatus>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReservationStatus.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReservationStatus> mapFromJson(dynamic json) {
    final map = <String, ReservationStatus>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReservationStatus.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReservationStatus-objects as value to a dart map
  static Map<String, List<ReservationStatus>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReservationStatus>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReservationStatus.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'wishId',
    'displayName',
    'isMine',
    'token',
    'visibility',
  };
}

