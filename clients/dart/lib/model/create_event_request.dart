//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateEventRequest {
  /// Returns a new [CreateEventRequest] instance.
  CreateEventRequest({
    required this.kind,
    required this.beneficiaryId,
    this.participantIds = const [],
    required this.date,
    required this.targetTenThousandths,
    required this.currency,
    this.yearly = false,
  });

  String? kind;

  String? beneficiaryId;

  List<String>? participantIds;

  DateTime date;

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int targetTenThousandths;

  String? currency;

  bool yearly;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CreateEventRequest &&
    other.kind == kind &&
    other.beneficiaryId == beneficiaryId &&
    _deepEquality.equals(other.participantIds, participantIds) &&
    other.date == date &&
    other.targetTenThousandths == targetTenThousandths &&
    other.currency == currency &&
    other.yearly == yearly;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (kind == null ? 0 : kind!.hashCode) +
    (beneficiaryId == null ? 0 : beneficiaryId!.hashCode) +
    (participantIds == null ? 0 : participantIds!.hashCode) +
    (date.hashCode) +
    (targetTenThousandths.hashCode) +
    (currency == null ? 0 : currency!.hashCode) +
    (yearly.hashCode);

  @override
  String toString() => 'CreateEventRequest[kind=$kind, beneficiaryId=$beneficiaryId, participantIds=$participantIds, date=$date, targetTenThousandths=$targetTenThousandths, currency=$currency, yearly=$yearly]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.beneficiaryId != null) {
      json[r'beneficiaryId'] = this.beneficiaryId;
    } else {
      json[r'beneficiaryId'] = null;
    }
    if (this.participantIds != null) {
      json[r'participantIds'] = this.participantIds;
    } else {
      json[r'participantIds'] = null;
    }
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'targetTenThousandths'] = this.targetTenThousandths;
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
      json[r'yearly'] = this.yearly;
    return json;
  }

  /// Returns a new [CreateEventRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateEventRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'), 'Required key "CreateEventRequest[kind]" is missing from JSON.');
        assert(json.containsKey(r'beneficiaryId'), 'Required key "CreateEventRequest[beneficiaryId]" is missing from JSON.');
        assert(json.containsKey(r'participantIds'), 'Required key "CreateEventRequest[participantIds]" is missing from JSON.');
        assert(json.containsKey(r'date'), 'Required key "CreateEventRequest[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "CreateEventRequest[date]" has a null value in JSON.');
        assert(json.containsKey(r'targetTenThousandths'), 'Required key "CreateEventRequest[targetTenThousandths]" is missing from JSON.');
        assert(json[r'targetTenThousandths'] != null, 'Required key "CreateEventRequest[targetTenThousandths]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "CreateEventRequest[currency]" is missing from JSON.');
        return true;
      }());

      return CreateEventRequest(
        kind: mapValueOfType<String>(json, r'kind'),
        beneficiaryId: mapValueOfType<String>(json, r'beneficiaryId'),
        participantIds: json[r'participantIds'] is Iterable
            ? (json[r'participantIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        date: mapDateTime(json, r'date', r'')!,
        targetTenThousandths: mapValueOfType<int>(json, r'targetTenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency'),
        yearly: mapValueOfType<bool>(json, r'yearly') ?? false,
      );
    }
    return null;
  }

  static List<CreateEventRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateEventRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateEventRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateEventRequest> mapFromJson(dynamic json) {
    final map = <String, CreateEventRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateEventRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateEventRequest-objects as value to a dart map
  static Map<String, List<CreateEventRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CreateEventRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateEventRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'beneficiaryId',
    'participantIds',
    'date',
    'targetTenThousandths',
    'currency',
  };
}

