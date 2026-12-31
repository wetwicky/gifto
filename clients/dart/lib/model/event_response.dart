//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EventResponse {
  /// Returns a new [EventResponse] instance.
  EventResponse({
    required this.id,
    required this.organizerId,
    required this.kind,
    required this.beneficiaryId,
    required this.beneficiaryDisplayName,
    this.participantIds = const [],
    required this.date,
    required this.targetTenThousandths,
    required this.currency,
    required this.createdAt,
    required this.yearly,
    required this.nextOccurrence,
  });

  String id;

  String organizerId;

  String kind;

  String? beneficiaryId;

  String? beneficiaryDisplayName;

  List<String> participantIds;

  DateTime date;

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int targetTenThousandths;

  String currency;

  DateTime createdAt;

  bool yearly;

  DateTime? nextOccurrence;

  @override
  bool operator ==(Object other) => identical(this, other) || other is EventResponse &&
    other.id == id &&
    other.organizerId == organizerId &&
    other.kind == kind &&
    other.beneficiaryId == beneficiaryId &&
    other.beneficiaryDisplayName == beneficiaryDisplayName &&
    _deepEquality.equals(other.participantIds, participantIds) &&
    other.date == date &&
    other.targetTenThousandths == targetTenThousandths &&
    other.currency == currency &&
    other.createdAt == createdAt &&
    other.yearly == yearly &&
    other.nextOccurrence == nextOccurrence;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (organizerId.hashCode) +
    (kind.hashCode) +
    (beneficiaryId == null ? 0 : beneficiaryId!.hashCode) +
    (beneficiaryDisplayName == null ? 0 : beneficiaryDisplayName!.hashCode) +
    (participantIds.hashCode) +
    (date.hashCode) +
    (targetTenThousandths.hashCode) +
    (currency.hashCode) +
    (createdAt.hashCode) +
    (yearly.hashCode) +
    (nextOccurrence == null ? 0 : nextOccurrence!.hashCode);

  @override
  String toString() => 'EventResponse[id=$id, organizerId=$organizerId, kind=$kind, beneficiaryId=$beneficiaryId, beneficiaryDisplayName=$beneficiaryDisplayName, participantIds=$participantIds, date=$date, targetTenThousandths=$targetTenThousandths, currency=$currency, createdAt=$createdAt, yearly=$yearly, nextOccurrence=$nextOccurrence]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'organizerId'] = this.organizerId;
      json[r'kind'] = this.kind;
    if (this.beneficiaryId != null) {
      json[r'beneficiaryId'] = this.beneficiaryId;
    } else {
      json[r'beneficiaryId'] = null;
    }
    if (this.beneficiaryDisplayName != null) {
      json[r'beneficiaryDisplayName'] = this.beneficiaryDisplayName;
    } else {
      json[r'beneficiaryDisplayName'] = null;
    }
      json[r'participantIds'] = this.participantIds;
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'targetTenThousandths'] = this.targetTenThousandths;
      json[r'currency'] = this.currency;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'yearly'] = this.yearly;
    if (this.nextOccurrence != null) {
      json[r'nextOccurrence'] = _dateFormatter.format(this.nextOccurrence!);
    } else {
      json[r'nextOccurrence'] = null;
    }
    return json;
  }

  /// Returns a new [EventResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EventResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "EventResponse[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "EventResponse[id]" has a null value in JSON.');
        assert(json.containsKey(r'organizerId'), 'Required key "EventResponse[organizerId]" is missing from JSON.');
        assert(json[r'organizerId'] != null, 'Required key "EventResponse[organizerId]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "EventResponse[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "EventResponse[kind]" has a null value in JSON.');
        assert(json.containsKey(r'beneficiaryId'), 'Required key "EventResponse[beneficiaryId]" is missing from JSON.');
        assert(json.containsKey(r'beneficiaryDisplayName'), 'Required key "EventResponse[beneficiaryDisplayName]" is missing from JSON.');
        assert(json.containsKey(r'participantIds'), 'Required key "EventResponse[participantIds]" is missing from JSON.');
        assert(json[r'participantIds'] != null, 'Required key "EventResponse[participantIds]" has a null value in JSON.');
        assert(json.containsKey(r'date'), 'Required key "EventResponse[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "EventResponse[date]" has a null value in JSON.');
        assert(json.containsKey(r'targetTenThousandths'), 'Required key "EventResponse[targetTenThousandths]" is missing from JSON.');
        assert(json[r'targetTenThousandths'] != null, 'Required key "EventResponse[targetTenThousandths]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "EventResponse[currency]" is missing from JSON.');
        assert(json[r'currency'] != null, 'Required key "EventResponse[currency]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "EventResponse[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "EventResponse[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'yearly'), 'Required key "EventResponse[yearly]" is missing from JSON.');
        assert(json[r'yearly'] != null, 'Required key "EventResponse[yearly]" has a null value in JSON.');
        assert(json.containsKey(r'nextOccurrence'), 'Required key "EventResponse[nextOccurrence]" is missing from JSON.');
        return true;
      }());

      return EventResponse(
        id: mapValueOfType<String>(json, r'id')!,
        organizerId: mapValueOfType<String>(json, r'organizerId')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        beneficiaryId: mapValueOfType<String>(json, r'beneficiaryId'),
        beneficiaryDisplayName: mapValueOfType<String>(json, r'beneficiaryDisplayName'),
        participantIds: json[r'participantIds'] is Iterable
            ? (json[r'participantIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        date: mapDateTime(json, r'date', r'')!,
        targetTenThousandths: mapValueOfType<int>(json, r'targetTenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        yearly: mapValueOfType<bool>(json, r'yearly')!,
        nextOccurrence: mapDateTime(json, r'nextOccurrence', r''),
      );
    }
    return null;
  }

  static List<EventResponse> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <EventResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EventResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EventResponse> mapFromJson(dynamic json) {
    final map = <String, EventResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EventResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EventResponse-objects as value to a dart map
  static Map<String, List<EventResponse>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<EventResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EventResponse.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'organizerId',
    'kind',
    'beneficiaryId',
    'beneficiaryDisplayName',
    'participantIds',
    'date',
    'targetTenThousandths',
    'currency',
    'createdAt',
    'yearly',
    'nextOccurrence',
  };
}

