//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MeResponse {
  /// Returns a new [MeResponse] instance.
  MeResponse({
    required this.id,
    required this.email,
    required this.displayName,
    required this.defaultCurrency,
  });

  String id;

  String? email;

  String? displayName;

  String? defaultCurrency;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MeResponse &&
    other.id == id &&
    other.email == email &&
    other.displayName == displayName &&
    other.defaultCurrency == defaultCurrency;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (email == null ? 0 : email!.hashCode) +
    (displayName == null ? 0 : displayName!.hashCode) +
    (defaultCurrency == null ? 0 : defaultCurrency!.hashCode);

  @override
  String toString() => 'MeResponse[id=$id, email=$email, displayName=$displayName, defaultCurrency=$defaultCurrency]';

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
    return json;
  }

  /// Returns a new [MeResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MeResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MeResponse[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MeResponse[id]" has a null value in JSON.');
        assert(json.containsKey(r'email'), 'Required key "MeResponse[email]" is missing from JSON.');
        assert(json.containsKey(r'displayName'), 'Required key "MeResponse[displayName]" is missing from JSON.');
        assert(json.containsKey(r'defaultCurrency'), 'Required key "MeResponse[defaultCurrency]" is missing from JSON.');
        return true;
      }());

      return MeResponse(
        id: mapValueOfType<String>(json, r'id')!,
        email: mapValueOfType<String>(json, r'email'),
        displayName: mapValueOfType<String>(json, r'displayName'),
        defaultCurrency: mapValueOfType<String>(json, r'defaultCurrency'),
      );
    }
    return null;
  }

  static List<MeResponse> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MeResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MeResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MeResponse> mapFromJson(dynamic json) {
    final map = <String, MeResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MeResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MeResponse-objects as value to a dart map
  static Map<String, List<MeResponse>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MeResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MeResponse.listFromJson(entry.value, growable: growable,);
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
  };
}

