//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EventPollResponse {
  /// Returns a new [EventPollResponse] instance.
  EventPollResponse({
    required this.id,
    required this.organizerId,
    this.participantIds = const [],
    required this.targetTenThousandths,
    required this.currency,
    required this.createdAt,
    this.options = const [],
    this.myVotes = const [],
  });

  String id;

  String organizerId;

  List<String> participantIds;

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int targetTenThousandths;

  String currency;

  DateTime createdAt;

  List<EventPollOption> options;

  List<String> myVotes;

  @override
  bool operator ==(Object other) => identical(this, other) || other is EventPollResponse &&
    other.id == id &&
    other.organizerId == organizerId &&
    _deepEquality.equals(other.participantIds, participantIds) &&
    other.targetTenThousandths == targetTenThousandths &&
    other.currency == currency &&
    other.createdAt == createdAt &&
    _deepEquality.equals(other.options, options) &&
    _deepEquality.equals(other.myVotes, myVotes);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (organizerId.hashCode) +
    (participantIds.hashCode) +
    (targetTenThousandths.hashCode) +
    (currency.hashCode) +
    (createdAt.hashCode) +
    (options.hashCode) +
    (myVotes.hashCode);

  @override
  String toString() => 'EventPollResponse[id=$id, organizerId=$organizerId, participantIds=$participantIds, targetTenThousandths=$targetTenThousandths, currency=$currency, createdAt=$createdAt, options=$options, myVotes=$myVotes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'organizerId'] = this.organizerId;
      json[r'participantIds'] = this.participantIds;
      json[r'targetTenThousandths'] = this.targetTenThousandths;
      json[r'currency'] = this.currency;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'options'] = this.options;
      json[r'myVotes'] = this.myVotes;
    return json;
  }

  /// Returns a new [EventPollResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EventPollResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "EventPollResponse[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "EventPollResponse[id]" has a null value in JSON.');
        assert(json.containsKey(r'organizerId'), 'Required key "EventPollResponse[organizerId]" is missing from JSON.');
        assert(json[r'organizerId'] != null, 'Required key "EventPollResponse[organizerId]" has a null value in JSON.');
        assert(json.containsKey(r'participantIds'), 'Required key "EventPollResponse[participantIds]" is missing from JSON.');
        assert(json[r'participantIds'] != null, 'Required key "EventPollResponse[participantIds]" has a null value in JSON.');
        assert(json.containsKey(r'targetTenThousandths'), 'Required key "EventPollResponse[targetTenThousandths]" is missing from JSON.');
        assert(json[r'targetTenThousandths'] != null, 'Required key "EventPollResponse[targetTenThousandths]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "EventPollResponse[currency]" is missing from JSON.');
        assert(json[r'currency'] != null, 'Required key "EventPollResponse[currency]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "EventPollResponse[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "EventPollResponse[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'options'), 'Required key "EventPollResponse[options]" is missing from JSON.');
        assert(json[r'options'] != null, 'Required key "EventPollResponse[options]" has a null value in JSON.');
        assert(json.containsKey(r'myVotes'), 'Required key "EventPollResponse[myVotes]" is missing from JSON.');
        assert(json[r'myVotes'] != null, 'Required key "EventPollResponse[myVotes]" has a null value in JSON.');
        return true;
      }());

      return EventPollResponse(
        id: mapValueOfType<String>(json, r'id')!,
        organizerId: mapValueOfType<String>(json, r'organizerId')!,
        participantIds: json[r'participantIds'] is Iterable
            ? (json[r'participantIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        targetTenThousandths: mapValueOfType<int>(json, r'targetTenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        options: EventPollOption.listFromJson(json[r'options']),
        myVotes: json[r'myVotes'] is Iterable
            ? (json[r'myVotes'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<EventPollResponse> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <EventPollResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EventPollResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EventPollResponse> mapFromJson(dynamic json) {
    final map = <String, EventPollResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EventPollResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EventPollResponse-objects as value to a dart map
  static Map<String, List<EventPollResponse>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<EventPollResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EventPollResponse.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'organizerId',
    'participantIds',
    'targetTenThousandths',
    'currency',
    'createdAt',
    'options',
    'myVotes',
  };
}

