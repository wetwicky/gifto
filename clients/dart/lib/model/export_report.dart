//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportReport {
  /// Returns a new [ExportReport] instance.
  ExportReport({
    required this.id,
    required this.subjectType,
    required this.subjectId,
    required this.reason,
    required this.createdAt,
  });

  String id;

  String subjectType;

  String subjectId;

  String reason;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportReport &&
    other.id == id &&
    other.subjectType == subjectType &&
    other.subjectId == subjectId &&
    other.reason == reason &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (subjectType.hashCode) +
    (subjectId.hashCode) +
    (reason.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'ExportReport[id=$id, subjectType=$subjectType, subjectId=$subjectId, reason=$reason, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'subjectType'] = this.subjectType;
      json[r'subjectId'] = this.subjectId;
      json[r'reason'] = this.reason;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [ExportReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ExportReport[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ExportReport[id]" has a null value in JSON.');
        assert(json.containsKey(r'subjectType'), 'Required key "ExportReport[subjectType]" is missing from JSON.');
        assert(json[r'subjectType'] != null, 'Required key "ExportReport[subjectType]" has a null value in JSON.');
        assert(json.containsKey(r'subjectId'), 'Required key "ExportReport[subjectId]" is missing from JSON.');
        assert(json[r'subjectId'] != null, 'Required key "ExportReport[subjectId]" has a null value in JSON.');
        assert(json.containsKey(r'reason'), 'Required key "ExportReport[reason]" is missing from JSON.');
        assert(json[r'reason'] != null, 'Required key "ExportReport[reason]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportReport[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportReport[createdAt]" has a null value in JSON.');
        return true;
      }());

      return ExportReport(
        id: mapValueOfType<String>(json, r'id')!,
        subjectType: mapValueOfType<String>(json, r'subjectType')!,
        subjectId: mapValueOfType<String>(json, r'subjectId')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<ExportReport> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportReport> mapFromJson(dynamic json) {
    final map = <String, ExportReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportReport-objects as value to a dart map
  static Map<String, List<ExportReport>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportReport.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'subjectType',
    'subjectId',
    'reason',
    'createdAt',
  };
}

