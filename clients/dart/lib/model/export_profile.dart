//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportProfile {
  /// Returns a new [ExportProfile] instance.
  ExportProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.defaultCurrency,
    required this.ageAttestedAt,
    required this.termsVersion,
    required this.privacyVersion,
    required this.createdAt,
  });

  String id;

  String? email;

  String? displayName;

  String? defaultCurrency;

  DateTime ageAttestedAt;

  String termsVersion;

  String privacyVersion;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportProfile &&
    other.id == id &&
    other.email == email &&
    other.displayName == displayName &&
    other.defaultCurrency == defaultCurrency &&
    other.ageAttestedAt == ageAttestedAt &&
    other.termsVersion == termsVersion &&
    other.privacyVersion == privacyVersion &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (email == null ? 0 : email!.hashCode) +
    (displayName == null ? 0 : displayName!.hashCode) +
    (defaultCurrency == null ? 0 : defaultCurrency!.hashCode) +
    (ageAttestedAt.hashCode) +
    (termsVersion.hashCode) +
    (privacyVersion.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'ExportProfile[id=$id, email=$email, displayName=$displayName, defaultCurrency=$defaultCurrency, ageAttestedAt=$ageAttestedAt, termsVersion=$termsVersion, privacyVersion=$privacyVersion, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
    if (this.displayName != null) {
      json[r'displayName'] = this.displayName;
    } else {
      json[r'displayName'] = null;
    }
    if (this.defaultCurrency != null) {
      json[r'defaultCurrency'] = this.defaultCurrency;
    } else {
      json[r'defaultCurrency'] = null;
    }
      json[r'ageAttestedAt'] = this.ageAttestedAt.toUtc().toIso8601String();
      json[r'termsVersion'] = this.termsVersion;
      json[r'privacyVersion'] = this.privacyVersion;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [ExportProfile] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportProfile? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ExportProfile[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ExportProfile[id]" has a null value in JSON.');
        assert(json.containsKey(r'email'), 'Required key "ExportProfile[email]" is missing from JSON.');
        assert(json.containsKey(r'displayName'), 'Required key "ExportProfile[displayName]" is missing from JSON.');
        assert(json.containsKey(r'defaultCurrency'), 'Required key "ExportProfile[defaultCurrency]" is missing from JSON.');
        assert(json.containsKey(r'ageAttestedAt'), 'Required key "ExportProfile[ageAttestedAt]" is missing from JSON.');
        assert(json[r'ageAttestedAt'] != null, 'Required key "ExportProfile[ageAttestedAt]" has a null value in JSON.');
        assert(json.containsKey(r'termsVersion'), 'Required key "ExportProfile[termsVersion]" is missing from JSON.');
        assert(json[r'termsVersion'] != null, 'Required key "ExportProfile[termsVersion]" has a null value in JSON.');
        assert(json.containsKey(r'privacyVersion'), 'Required key "ExportProfile[privacyVersion]" is missing from JSON.');
        assert(json[r'privacyVersion'] != null, 'Required key "ExportProfile[privacyVersion]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportProfile[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportProfile[createdAt]" has a null value in JSON.');
        return true;
      }());

      return ExportProfile(
        id: mapValueOfType<String>(json, r'id')!,
        email: mapValueOfType<String>(json, r'email'),
        displayName: mapValueOfType<String>(json, r'displayName'),
        defaultCurrency: mapValueOfType<String>(json, r'defaultCurrency'),
        ageAttestedAt: mapDateTime(json, r'ageAttestedAt', r'')!,
        termsVersion: mapValueOfType<String>(json, r'termsVersion')!,
        privacyVersion: mapValueOfType<String>(json, r'privacyVersion')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<ExportProfile> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportProfile>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportProfile.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportProfile> mapFromJson(dynamic json) {
    final map = <String, ExportProfile>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportProfile.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportProfile-objects as value to a dart map
  static Map<String, List<ExportProfile>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportProfile>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportProfile.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'email',
    'displayName',
    'defaultCurrency',
    'ageAttestedAt',
    'termsVersion',
    'privacyVersion',
    'createdAt',
  };
}

