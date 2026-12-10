//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingRequest {
  /// Returns a new [OnboardingRequest] instance.
  OnboardingRequest({
    required this.ageAttested14Plus,
    required this.termsVersion,
    required this.privacyVersion,
  });

  bool ageAttested14Plus;

  String termsVersion;

  String privacyVersion;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OnboardingRequest &&
    other.ageAttested14Plus == ageAttested14Plus &&
    other.termsVersion == termsVersion &&
    other.privacyVersion == privacyVersion;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (ageAttested14Plus.hashCode) +
    (termsVersion.hashCode) +
    (privacyVersion.hashCode);

  @override
  String toString() => 'OnboardingRequest[ageAttested14Plus=$ageAttested14Plus, termsVersion=$termsVersion, privacyVersion=$privacyVersion]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'ageAttested14Plus'] = this.ageAttested14Plus;
      json[r'termsVersion'] = this.termsVersion;
      json[r'privacyVersion'] = this.privacyVersion;
    return json;
  }

  /// Returns a new [OnboardingRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'ageAttested14Plus'), 'Required key "OnboardingRequest[ageAttested14Plus]" is missing from JSON.');
        assert(json[r'ageAttested14Plus'] != null, 'Required key "OnboardingRequest[ageAttested14Plus]" has a null value in JSON.');
        assert(json.containsKey(r'termsVersion'), 'Required key "OnboardingRequest[termsVersion]" is missing from JSON.');
        assert(json[r'termsVersion'] != null, 'Required key "OnboardingRequest[termsVersion]" has a null value in JSON.');
        assert(json.containsKey(r'privacyVersion'), 'Required key "OnboardingRequest[privacyVersion]" is missing from JSON.');
        assert(json[r'privacyVersion'] != null, 'Required key "OnboardingRequest[privacyVersion]" has a null value in JSON.');
        return true;
      }());

      return OnboardingRequest(
        ageAttested14Plus: mapValueOfType<bool>(json, r'ageAttested14Plus')!,
        termsVersion: mapValueOfType<String>(json, r'termsVersion')!,
        privacyVersion: mapValueOfType<String>(json, r'privacyVersion')!,
      );
    }
    return null;
  }

  static List<OnboardingRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingRequest> mapFromJson(dynamic json) {
    final map = <String, OnboardingRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingRequest-objects as value to a dart map
  static Map<String, List<OnboardingRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OnboardingRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'ageAttested14Plus',
    'termsVersion',
    'privacyVersion',
  };
}

