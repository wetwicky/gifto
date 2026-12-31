//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EventDrawResponse {
  /// Returns a new [EventDrawResponse] instance.
  EventDrawResponse({
    required this.recipientId,
    required this.recipientDisplayName,
  });

  String recipientId;

  String? recipientDisplayName;

  @override
  bool operator ==(Object other) => identical(this, other) || other is EventDrawResponse &&
    other.recipientId == recipientId &&
    other.recipientDisplayName == recipientDisplayName;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (recipientId.hashCode) +
    (recipientDisplayName == null ? 0 : recipientDisplayName!.hashCode);

  @override
  String toString() => 'EventDrawResponse[recipientId=$recipientId, recipientDisplayName=$recipientDisplayName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'recipientId'] = this.recipientId;
    if (this.recipientDisplayName != null) {
      json[r'recipientDisplayName'] = this.recipientDisplayName;
    } else {
      json[r'recipientDisplayName'] = null;
    }
    return json;
  }

  /// Returns a new [EventDrawResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EventDrawResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'recipientId'), 'Required key "EventDrawResponse[recipientId]" is missing from JSON.');
        assert(json[r'recipientId'] != null, 'Required key "EventDrawResponse[recipientId]" has a null value in JSON.');
        assert(json.containsKey(r'recipientDisplayName'), 'Required key "EventDrawResponse[recipientDisplayName]" is missing from JSON.');
        return true;
      }());

      return EventDrawResponse(
        recipientId: mapValueOfType<String>(json, r'recipientId')!,
        recipientDisplayName: mapValueOfType<String>(json, r'recipientDisplayName'),
      );
    }
    return null;
  }

  static List<EventDrawResponse> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <EventDrawResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EventDrawResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EventDrawResponse> mapFromJson(dynamic json) {
    final map = <String, EventDrawResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EventDrawResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EventDrawResponse-objects as value to a dart map
  static Map<String, List<EventDrawResponse>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<EventDrawResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EventDrawResponse.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'recipientId',
    'recipientDisplayName',
  };
}

