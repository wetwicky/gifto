//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateEventPollRequest {
  /// Returns a new [CreateEventPollRequest] instance.
  CreateEventPollRequest({
    this.participantIds = const [],
    this.options = const [],
    required this.targetTenThousandths,
    required this.currency,
  });

  List<String>? participantIds;

  List<String>? options;

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int targetTenThousandths;

  String? currency;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CreateEventPollRequest &&
    _deepEquality.equals(other.participantIds, participantIds) &&
    _deepEquality.equals(other.options, options) &&
    other.targetTenThousandths == targetTenThousandths &&
    other.currency == currency;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (participantIds == null ? 0 : participantIds!.hashCode) +
    (options == null ? 0 : options!.hashCode) +
    (targetTenThousandths.hashCode) +
    (currency == null ? 0 : currency!.hashCode);

  @override
  String toString() => 'CreateEventPollRequest[participantIds=$participantIds, options=$options, targetTenThousandths=$targetTenThousandths, currency=$currency]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.participantIds != null) {
      json[r'participantIds'] = this.participantIds;
    } else {
      json[r'participantIds'] = null;
    }
    if (this.options != null) {
      json[r'options'] = this.options;
    } else {
      json[r'options'] = null;
    }
      json[r'targetTenThousandths'] = this.targetTenThousandths;
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
    return json;
  }

  /// Returns a new [CreateEventPollRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateEventPollRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'participantIds'), 'Required key "CreateEventPollRequest[participantIds]" is missing from JSON.');
        assert(json.containsKey(r'options'), 'Required key "CreateEventPollRequest[options]" is missing from JSON.');
        assert(json.containsKey(r'targetTenThousandths'), 'Required key "CreateEventPollRequest[targetTenThousandths]" is missing from JSON.');
        assert(json[r'targetTenThousandths'] != null, 'Required key "CreateEventPollRequest[targetTenThousandths]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "CreateEventPollRequest[currency]" is missing from JSON.');
        return true;
      }());

      return CreateEventPollRequest(
        participantIds: json[r'participantIds'] is Iterable
            ? (json[r'participantIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        options: json[r'options'] is Iterable
            ? (json[r'options'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        targetTenThousandths: mapValueOfType<int>(json, r'targetTenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency'),
      );
    }
    return null;
  }

  static List<CreateEventPollRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateEventPollRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateEventPollRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateEventPollRequest> mapFromJson(dynamic json) {
    final map = <String, CreateEventPollRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateEventPollRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateEventPollRequest-objects as value to a dart map
  static Map<String, List<CreateEventPollRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CreateEventPollRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateEventPollRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'participantIds',
    'options',
    'targetTenThousandths',
    'currency',
  };
}

