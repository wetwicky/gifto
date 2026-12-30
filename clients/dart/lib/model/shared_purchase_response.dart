//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SharedPurchaseResponse {
  /// Returns a new [SharedPurchaseResponse] instance.
  SharedPurchaseResponse({
    required this.currency,
    this.participants = const [],
    required this.settled,
  });

  String currency;

  List<SharedPurchaseParticipantResponse> participants;

  bool settled;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SharedPurchaseResponse &&
    other.currency == currency &&
    _deepEquality.equals(other.participants, participants) &&
    other.settled == settled;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (currency.hashCode) +
    (participants.hashCode) +
    (settled.hashCode);

  @override
  String toString() => 'SharedPurchaseResponse[currency=$currency, participants=$participants, settled=$settled]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'currency'] = this.currency;
      json[r'participants'] = this.participants;
      json[r'settled'] = this.settled;
    return json;
  }

  /// Returns a new [SharedPurchaseResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SharedPurchaseResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'currency'), 'Required key "SharedPurchaseResponse[currency]" is missing from JSON.');
        assert(json[r'currency'] != null, 'Required key "SharedPurchaseResponse[currency]" has a null value in JSON.');
        assert(json.containsKey(r'participants'), 'Required key "SharedPurchaseResponse[participants]" is missing from JSON.');
        assert(json[r'participants'] != null, 'Required key "SharedPurchaseResponse[participants]" has a null value in JSON.');
        assert(json.containsKey(r'settled'), 'Required key "SharedPurchaseResponse[settled]" is missing from JSON.');
        assert(json[r'settled'] != null, 'Required key "SharedPurchaseResponse[settled]" has a null value in JSON.');
        return true;
      }());

      return SharedPurchaseResponse(
        currency: mapValueOfType<String>(json, r'currency')!,
        participants: SharedPurchaseParticipantResponse.listFromJson(json[r'participants']),
        settled: mapValueOfType<bool>(json, r'settled')!,
      );
    }
    return null;
  }

  static List<SharedPurchaseResponse> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SharedPurchaseResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SharedPurchaseResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SharedPurchaseResponse> mapFromJson(dynamic json) {
    final map = <String, SharedPurchaseResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SharedPurchaseResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SharedPurchaseResponse-objects as value to a dart map
  static Map<String, List<SharedPurchaseResponse>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SharedPurchaseResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SharedPurchaseResponse.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'currency',
    'participants',
    'settled',
  };
}

