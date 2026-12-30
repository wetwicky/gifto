//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WishRequest {
  /// Returns a new [WishRequest] instance.
  WishRequest({
    required this.name,
    this.notes,
    this.links = const [],
    this.amount,
  });

  String name;

  String? notes;

  List<String>? links;

  WishAmountRequest? amount;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WishRequest &&
    other.name == name &&
    other.notes == notes &&
    _deepEquality.equals(other.links, links) &&
    other.amount == amount;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (notes == null ? 0 : notes!.hashCode) +
    (links == null ? 0 : links!.hashCode) +
    (amount == null ? 0 : amount!.hashCode);

  @override
  String toString() => 'WishRequest[name=$name, notes=$notes, links=$links, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'name'] = this.name;
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
    if (this.links != null) {
      json[r'links'] = this.links;
    } else {
      json[r'links'] = null;
    }
    if (this.amount != null) {
      json[r'amount'] = this.amount;
    } else {
      json[r'amount'] = null;
    }
    return json;
  }

  /// Returns a new [WishRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WishRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "WishRequest[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "WishRequest[name]" has a null value in JSON.');
        return true;
      }());

      return WishRequest(
        name: mapValueOfType<String>(json, r'name')!,
        notes: mapValueOfType<String>(json, r'notes'),
        links: json[r'links'] is Iterable
            ? (json[r'links'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        amount: WishAmountRequest.fromJson(json[r'amount']),
      );
    }
    return null;
  }

  static List<WishRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WishRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WishRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WishRequest> mapFromJson(dynamic json) {
    final map = <String, WishRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WishRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WishRequest-objects as value to a dart map
  static Map<String, List<WishRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WishRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WishRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
  };
}

