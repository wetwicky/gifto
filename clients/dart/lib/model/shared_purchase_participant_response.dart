//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SharedPurchaseParticipantResponse {
  /// Returns a new [SharedPurchaseParticipantResponse] instance.
  SharedPurchaseParticipantResponse({
    required this.userId,
    required this.amountTenThousandths,
  });

  String userId;

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int amountTenThousandths;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SharedPurchaseParticipantResponse &&
    other.userId == userId &&
    other.amountTenThousandths == amountTenThousandths;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (userId.hashCode) +
    (amountTenThousandths.hashCode);

  @override
  String toString() => 'SharedPurchaseParticipantResponse[userId=$userId, amountTenThousandths=$amountTenThousandths]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'userId'] = this.userId;
      json[r'amountTenThousandths'] = this.amountTenThousandths;
    return json;
  }

  /// Returns a new [SharedPurchaseParticipantResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SharedPurchaseParticipantResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'userId'), 'Required key "SharedPurchaseParticipantResponse[userId]" is missing from JSON.');
        assert(json[r'userId'] != null, 'Required key "SharedPurchaseParticipantResponse[userId]" has a null value in JSON.');
        assert(json.containsKey(r'amountTenThousandths'), 'Required key "SharedPurchaseParticipantResponse[amountTenThousandths]" is missing from JSON.');
        assert(json[r'amountTenThousandths'] != null, 'Required key "SharedPurchaseParticipantResponse[amountTenThousandths]" has a null value in JSON.');
        return true;
      }());

      return SharedPurchaseParticipantResponse(
        userId: mapValueOfType<String>(json, r'userId')!,
        amountTenThousandths: mapValueOfType<int>(json, r'amountTenThousandths')!,
      );
    }
    return null;
  }

  static List<SharedPurchaseParticipantResponse> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SharedPurchaseParticipantResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SharedPurchaseParticipantResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SharedPurchaseParticipantResponse> mapFromJson(dynamic json) {
    final map = <String, SharedPurchaseParticipantResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SharedPurchaseParticipantResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SharedPurchaseParticipantResponse-objects as value to a dart map
  static Map<String, List<SharedPurchaseParticipantResponse>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SharedPurchaseParticipantResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SharedPurchaseParticipantResponse.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'userId',
    'amountTenThousandths',
  };
}

