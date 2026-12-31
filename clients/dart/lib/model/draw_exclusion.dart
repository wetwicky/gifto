//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DrawExclusion {
  /// Returns a new [DrawExclusion] instance.
  DrawExclusion({
    required this.giverId,
    required this.recipientId,
  });

  String giverId;

  String recipientId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is DrawExclusion &&
    other.giverId == giverId &&
    other.recipientId == recipientId;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (giverId.hashCode) +
    (recipientId.hashCode);

  @override
  String toString() => 'DrawExclusion[giverId=$giverId, recipientId=$recipientId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'giverId'] = this.giverId;
      json[r'recipientId'] = this.recipientId;
    return json;
  }

  /// Returns a new [DrawExclusion] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DrawExclusion? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'giverId'), 'Required key "DrawExclusion[giverId]" is missing from JSON.');
        assert(json[r'giverId'] != null, 'Required key "DrawExclusion[giverId]" has a null value in JSON.');
        assert(json.containsKey(r'recipientId'), 'Required key "DrawExclusion[recipientId]" is missing from JSON.');
        assert(json[r'recipientId'] != null, 'Required key "DrawExclusion[recipientId]" has a null value in JSON.');
        return true;
      }());

      return DrawExclusion(
        giverId: mapValueOfType<String>(json, r'giverId')!,
        recipientId: mapValueOfType<String>(json, r'recipientId')!,
      );
    }
    return null;
  }

  static List<DrawExclusion> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <DrawExclusion>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DrawExclusion.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DrawExclusion> mapFromJson(dynamic json) {
    final map = <String, DrawExclusion>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DrawExclusion.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DrawExclusion-objects as value to a dart map
  static Map<String, List<DrawExclusion>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<DrawExclusion>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DrawExclusion.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'giverId',
    'recipientId',
  };
}

