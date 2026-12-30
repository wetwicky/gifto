//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReservationStatusCollection {
  /// Returns a new [ReservationStatusCollection] instance.
  ReservationStatusCollection({
    this.items = const [],
  });

  List<ReservationStatus> items;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReservationStatusCollection &&
    _deepEquality.equals(other.items, items);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (items.hashCode);

  @override
  String toString() => 'ReservationStatusCollection[items=$items]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'items'] = this.items;
    return json;
  }

  /// Returns a new [ReservationStatusCollection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReservationStatusCollection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'), 'Required key "ReservationStatusCollection[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "ReservationStatusCollection[items]" has a null value in JSON.');
        return true;
      }());

      return ReservationStatusCollection(
        items: ReservationStatus.listFromJson(json[r'items']),
      );
    }
    return null;
  }

  static List<ReservationStatusCollection> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReservationStatusCollection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReservationStatusCollection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReservationStatusCollection> mapFromJson(dynamic json) {
    final map = <String, ReservationStatusCollection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReservationStatusCollection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReservationStatusCollection-objects as value to a dart map
  static Map<String, List<ReservationStatusCollection>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReservationStatusCollection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReservationStatusCollection.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'items',
  };
}

