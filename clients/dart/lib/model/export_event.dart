//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportEvent {
  /// Returns a new [ExportEvent] instance.
  ExportEvent({
    required this.id,
    required this.organizerId,
    required this.kind,
    required this.beneficiaryId,
    this.participantIds = const [],
    required this.date,
    required this.targetTenThousandths,
    required this.currency,
    required this.createdAt,
    required this.yearly,
    this.drawAssignments = const [],
    this.pollOptions = const [],
    this.myPollVotes = const [],
  });

  String id;

  String organizerId;

  String kind;

  String? beneficiaryId;

  List<String> participantIds;

  DateTime date;

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int targetTenThousandths;

  String currency;

  DateTime createdAt;

  bool yearly;

  List<ExportDrawAssignment> drawAssignments;

  List<String> pollOptions;

  List<String> myPollVotes;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportEvent &&
    other.id == id &&
    other.organizerId == organizerId &&
    other.kind == kind &&
    other.beneficiaryId == beneficiaryId &&
    _deepEquality.equals(other.participantIds, participantIds) &&
    other.date == date &&
    other.targetTenThousandths == targetTenThousandths &&
    other.currency == currency &&
    other.createdAt == createdAt &&
    other.yearly == yearly &&
    _deepEquality.equals(other.drawAssignments, drawAssignments) &&
    _deepEquality.equals(other.pollOptions, pollOptions) &&
    _deepEquality.equals(other.myPollVotes, myPollVotes);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (organizerId.hashCode) +
    (kind.hashCode) +
    (beneficiaryId == null ? 0 : beneficiaryId!.hashCode) +
    (participantIds.hashCode) +
    (date.hashCode) +
    (targetTenThousandths.hashCode) +
    (currency.hashCode) +
    (createdAt.hashCode) +
    (yearly.hashCode) +
    (drawAssignments.hashCode) +
    (pollOptions.hashCode) +
    (myPollVotes.hashCode);

  @override
  String toString() => 'ExportEvent[id=$id, organizerId=$organizerId, kind=$kind, beneficiaryId=$beneficiaryId, participantIds=$participantIds, date=$date, targetTenThousandths=$targetTenThousandths, currency=$currency, createdAt=$createdAt, yearly=$yearly, drawAssignments=$drawAssignments, pollOptions=$pollOptions, myPollVotes=$myPollVotes]';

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
      json[r'participantIds'] = this.participantIds;
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'targetTenThousandths'] = this.targetTenThousandths;
      json[r'currency'] = this.currency;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'yearly'] = this.yearly;
      json[r'drawAssignments'] = this.drawAssignments;
      json[r'pollOptions'] = this.pollOptions;
      json[r'myPollVotes'] = this.myPollVotes;
    return json;
  }

  /// Returns a new [ExportEvent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportEvent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ExportEvent[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ExportEvent[id]" has a null value in JSON.');
        assert(json.containsKey(r'organizerId'), 'Required key "ExportEvent[organizerId]" is missing from JSON.');
        assert(json[r'organizerId'] != null, 'Required key "ExportEvent[organizerId]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "ExportEvent[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "ExportEvent[kind]" has a null value in JSON.');
        assert(json.containsKey(r'beneficiaryId'), 'Required key "ExportEvent[beneficiaryId]" is missing from JSON.');
        assert(json.containsKey(r'participantIds'), 'Required key "ExportEvent[participantIds]" is missing from JSON.');
        assert(json[r'participantIds'] != null, 'Required key "ExportEvent[participantIds]" has a null value in JSON.');
        assert(json.containsKey(r'date'), 'Required key "ExportEvent[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "ExportEvent[date]" has a null value in JSON.');
        assert(json.containsKey(r'targetTenThousandths'), 'Required key "ExportEvent[targetTenThousandths]" is missing from JSON.');
        assert(json[r'targetTenThousandths'] != null, 'Required key "ExportEvent[targetTenThousandths]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "ExportEvent[currency]" is missing from JSON.');
        assert(json[r'currency'] != null, 'Required key "ExportEvent[currency]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportEvent[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportEvent[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'yearly'), 'Required key "ExportEvent[yearly]" is missing from JSON.');
        assert(json[r'yearly'] != null, 'Required key "ExportEvent[yearly]" has a null value in JSON.');
        assert(json.containsKey(r'drawAssignments'), 'Required key "ExportEvent[drawAssignments]" is missing from JSON.');
        assert(json[r'drawAssignments'] != null, 'Required key "ExportEvent[drawAssignments]" has a null value in JSON.');
        assert(json.containsKey(r'pollOptions'), 'Required key "ExportEvent[pollOptions]" is missing from JSON.');
        assert(json[r'pollOptions'] != null, 'Required key "ExportEvent[pollOptions]" has a null value in JSON.');
        assert(json.containsKey(r'myPollVotes'), 'Required key "ExportEvent[myPollVotes]" is missing from JSON.');
        assert(json[r'myPollVotes'] != null, 'Required key "ExportEvent[myPollVotes]" has a null value in JSON.');
        return true;
      }());

      return ExportEvent(
        id: mapValueOfType<String>(json, r'id')!,
        organizerId: mapValueOfType<String>(json, r'organizerId')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        beneficiaryId: mapValueOfType<String>(json, r'beneficiaryId'),
        participantIds: json[r'participantIds'] is Iterable
            ? (json[r'participantIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        date: mapDateTime(json, r'date', r'')!,
        targetTenThousandths: mapValueOfType<int>(json, r'targetTenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        yearly: mapValueOfType<bool>(json, r'yearly')!,
        drawAssignments: ExportDrawAssignment.listFromJson(json[r'drawAssignments']),
        pollOptions: json[r'pollOptions'] is Iterable
            ? (json[r'pollOptions'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        myPollVotes: json[r'myPollVotes'] is Iterable
            ? (json[r'myPollVotes'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<ExportEvent> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportEvent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportEvent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportEvent> mapFromJson(dynamic json) {
    final map = <String, ExportEvent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportEvent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportEvent-objects as value to a dart map
  static Map<String, List<ExportEvent>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportEvent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportEvent.listFromJson(entry.value, growable: growable,);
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
    'participantIds',
    'date',
    'targetTenThousandths',
    'currency',
    'createdAt',
    'yearly',
    'drawAssignments',
    'pollOptions',
    'myPollVotes',
  };
}

