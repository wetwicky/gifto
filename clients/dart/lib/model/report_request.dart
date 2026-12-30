//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportRequest {
  /// Returns a new [ReportRequest] instance.
  ReportRequest({
    required this.targetKind,
    required this.targetId,
    required this.reason,
  });

  String? targetKind;

  String? targetId;

  String? reason;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportRequest &&
    other.targetKind == targetKind &&
    other.targetId == targetId &&
    other.reason == reason;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (targetKind == null ? 0 : targetKind!.hashCode) +
    (targetId == null ? 0 : targetId!.hashCode) +
    (reason == null ? 0 : reason!.hashCode);

  @override
  String toString() => 'ReportRequest[targetKind=$targetKind, targetId=$targetId, reason=$reason]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.targetKind != null) {
      json[r'targetKind'] = this.targetKind;
    } else {
      json[r'targetKind'] = null;
    }
    if (this.targetId != null) {
      json[r'targetId'] = this.targetId;
    } else {
      json[r'targetId'] = null;
    }
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    return json;
  }

  /// Returns a new [ReportRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'targetKind'), 'Required key "ReportRequest[targetKind]" is missing from JSON.');
        assert(json.containsKey(r'targetId'), 'Required key "ReportRequest[targetId]" is missing from JSON.');
        assert(json.containsKey(r'reason'), 'Required key "ReportRequest[reason]" is missing from JSON.');
        return true;
      }());

      return ReportRequest(
        targetKind: mapValueOfType<String>(json, r'targetKind'),
        targetId: mapValueOfType<String>(json, r'targetId'),
        reason: mapValueOfType<String>(json, r'reason'),
      );
    }
    return null;
  }

  static List<ReportRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportRequest> mapFromJson(dynamic json) {
    final map = <String, ReportRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportRequest-objects as value to a dart map
  static Map<String, List<ReportRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'targetKind',
    'targetId',
    'reason',
  };
}

