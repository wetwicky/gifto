//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportInvitation {
  /// Returns a new [ExportInvitation] instance.
  ExportInvitation({
    required this.direction,
    required this.fromEmail,
    required this.toEmail,
    required this.createdAt,
  });

  String direction;

  String fromEmail;

  String toEmail;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportInvitation &&
    other.direction == direction &&
    other.fromEmail == fromEmail &&
    other.toEmail == toEmail &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (direction.hashCode) +
    (fromEmail.hashCode) +
    (toEmail.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'ExportInvitation[direction=$direction, fromEmail=$fromEmail, toEmail=$toEmail, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'direction'] = this.direction;
      json[r'fromEmail'] = this.fromEmail;
      json[r'toEmail'] = this.toEmail;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [ExportInvitation] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportInvitation? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'direction'), 'Required key "ExportInvitation[direction]" is missing from JSON.');
        assert(json[r'direction'] != null, 'Required key "ExportInvitation[direction]" has a null value in JSON.');
        assert(json.containsKey(r'fromEmail'), 'Required key "ExportInvitation[fromEmail]" is missing from JSON.');
        assert(json[r'fromEmail'] != null, 'Required key "ExportInvitation[fromEmail]" has a null value in JSON.');
        assert(json.containsKey(r'toEmail'), 'Required key "ExportInvitation[toEmail]" is missing from JSON.');
        assert(json[r'toEmail'] != null, 'Required key "ExportInvitation[toEmail]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportInvitation[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportInvitation[createdAt]" has a null value in JSON.');
        return true;
      }());

      return ExportInvitation(
        direction: mapValueOfType<String>(json, r'direction')!,
        fromEmail: mapValueOfType<String>(json, r'fromEmail')!,
        toEmail: mapValueOfType<String>(json, r'toEmail')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<ExportInvitation> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportInvitation>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportInvitation.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportInvitation> mapFromJson(dynamic json) {
    final map = <String, ExportInvitation>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportInvitation.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportInvitation-objects as value to a dart map
  static Map<String, List<ExportInvitation>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportInvitation>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportInvitation.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'direction',
    'fromEmail',
    'toEmail',
    'createdAt',
  };
}

