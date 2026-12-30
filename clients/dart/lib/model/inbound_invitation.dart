//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InboundInvitation {
  /// Returns a new [InboundInvitation] instance.
  InboundInvitation({
    required this.fromEmail,
    required this.createdAt,
    required this.fromDisplayName,
    required this.invitationId,
  });

  String fromEmail;

  DateTime createdAt;

  String? fromDisplayName;

  String invitationId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is InboundInvitation &&
    other.fromEmail == fromEmail &&
    other.createdAt == createdAt &&
    other.fromDisplayName == fromDisplayName &&
    other.invitationId == invitationId;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (fromEmail.hashCode) +
    (createdAt.hashCode) +
    (fromDisplayName == null ? 0 : fromDisplayName!.hashCode) +
    (invitationId.hashCode);

  @override
  String toString() => 'InboundInvitation[fromEmail=$fromEmail, createdAt=$createdAt, fromDisplayName=$fromDisplayName, invitationId=$invitationId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'fromEmail'] = this.fromEmail;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.fromDisplayName != null) {
      json[r'fromDisplayName'] = this.fromDisplayName;
    } else {
      json[r'fromDisplayName'] = null;
    }
      json[r'invitationId'] = this.invitationId;
    return json;
  }

  /// Returns a new [InboundInvitation] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InboundInvitation? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'fromEmail'), 'Required key "InboundInvitation[fromEmail]" is missing from JSON.');
        assert(json[r'fromEmail'] != null, 'Required key "InboundInvitation[fromEmail]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "InboundInvitation[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "InboundInvitation[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'fromDisplayName'), 'Required key "InboundInvitation[fromDisplayName]" is missing from JSON.');
        assert(json.containsKey(r'invitationId'), 'Required key "InboundInvitation[invitationId]" is missing from JSON.');
        assert(json[r'invitationId'] != null, 'Required key "InboundInvitation[invitationId]" has a null value in JSON.');
        return true;
      }());

      return InboundInvitation(
        fromEmail: mapValueOfType<String>(json, r'fromEmail')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        fromDisplayName: mapValueOfType<String>(json, r'fromDisplayName'),
        invitationId: mapValueOfType<String>(json, r'invitationId')!,
      );
    }
    return null;
  }

  static List<InboundInvitation> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <InboundInvitation>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InboundInvitation.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InboundInvitation> mapFromJson(dynamic json) {
    final map = <String, InboundInvitation>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InboundInvitation.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InboundInvitation-objects as value to a dart map
  static Map<String, List<InboundInvitation>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<InboundInvitation>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InboundInvitation.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'fromEmail',
    'createdAt',
    'fromDisplayName',
    'invitationId',
  };
}

