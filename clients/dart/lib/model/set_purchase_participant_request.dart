//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SetPurchaseParticipantRequest {
  /// Returns a new [SetPurchaseParticipantRequest] instance.
  SetPurchaseParticipantRequest({
    required this.amountTenThousandths,
  });

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int amountTenThousandths;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SetPurchaseParticipantRequest &&
    other.amountTenThousandths == amountTenThousandths;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (amountTenThousandths.hashCode);

  @override
  String toString() => 'SetPurchaseParticipantRequest[amountTenThousandths=$amountTenThousandths]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'amountTenThousandths'] = this.amountTenThousandths;
    return json;
  }

  /// Returns a new [SetPurchaseParticipantRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SetPurchaseParticipantRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'amountTenThousandths'), 'Required key "SetPurchaseParticipantRequest[amountTenThousandths]" is missing from JSON.');
        assert(json[r'amountTenThousandths'] != null, 'Required key "SetPurchaseParticipantRequest[amountTenThousandths]" has a null value in JSON.');
        return true;
      }());

      return SetPurchaseParticipantRequest(
        amountTenThousandths: mapValueOfType<int>(json, r'amountTenThousandths')!,
      );
    }
    return null;
  }

  static List<SetPurchaseParticipantRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SetPurchaseParticipantRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SetPurchaseParticipantRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SetPurchaseParticipantRequest> mapFromJson(dynamic json) {
    final map = <String, SetPurchaseParticipantRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SetPurchaseParticipantRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SetPurchaseParticipantRequest-objects as value to a dart map
  static Map<String, List<SetPurchaseParticipantRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SetPurchaseParticipantRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SetPurchaseParticipantRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'amountTenThousandths',
  };
}

