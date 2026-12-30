//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvitationDecisionRequest {
  /// Returns a new [InvitationDecisionRequest] instance.
  InvitationDecisionRequest({
    required this.fromEmail,
    required this.invitationId,
  });

  String? fromEmail;

  String? invitationId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is InvitationDecisionRequest &&
    other.fromEmail == fromEmail &&
    other.invitationId == invitationId;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (fromEmail == null ? 0 : fromEmail!.hashCode) +
    (invitationId == null ? 0 : invitationId!.hashCode);

  @override
  String toString() => 'InvitationDecisionRequest[fromEmail=$fromEmail, invitationId=$invitationId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.fromEmail != null) {
      json[r'fromEmail'] = this.fromEmail;
    } else {
      json[r'fromEmail'] = null;
    }
    if (this.invitationId != null) {
      json[r'invitationId'] = this.invitationId;
    } else {
      json[r'invitationId'] = null;
    }
    return json;
  }

  /// Returns a new [InvitationDecisionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvitationDecisionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'fromEmail'), 'Required key "InvitationDecisionRequest[fromEmail]" is missing from JSON.');
        assert(json.containsKey(r'invitationId'), 'Required key "InvitationDecisionRequest[invitationId]" is missing from JSON.');
        return true;
      }());

      return InvitationDecisionRequest(
        fromEmail: mapValueOfType<String>(json, r'fromEmail'),
        invitationId: mapValueOfType<String>(json, r'invitationId'),
      );
    }
    return null;
  }

  static List<InvitationDecisionRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <InvitationDecisionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvitationDecisionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvitationDecisionRequest> mapFromJson(dynamic json) {
    final map = <String, InvitationDecisionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvitationDecisionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvitationDecisionRequest-objects as value to a dart map
  static Map<String, List<InvitationDecisionRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<InvitationDecisionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvitationDecisionRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'fromEmail',
    'invitationId',
  };
}

