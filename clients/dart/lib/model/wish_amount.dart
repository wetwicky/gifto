//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WishAmount {
  /// Returns a new [WishAmount] instance.
  WishAmount({
    required this.tenThousandths,
    required this.currency,
  });

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int tenThousandths;

  String currency;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WishAmount &&
    other.tenThousandths == tenThousandths &&
    other.currency == currency;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (tenThousandths.hashCode) +
    (currency.hashCode);

  @override
  String toString() => 'WishAmount[tenThousandths=$tenThousandths, currency=$currency]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'tenThousandths'] = this.tenThousandths;
      json[r'currency'] = this.currency;
    return json;
  }

  /// Returns a new [WishAmount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WishAmount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenThousandths'), 'Required key "WishAmount[tenThousandths]" is missing from JSON.');
        assert(json[r'tenThousandths'] != null, 'Required key "WishAmount[tenThousandths]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "WishAmount[currency]" is missing from JSON.');
        assert(json[r'currency'] != null, 'Required key "WishAmount[currency]" has a null value in JSON.');
        return true;
      }());

      return WishAmount(
        tenThousandths: mapValueOfType<int>(json, r'tenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency')!,
      );
    }
    return null;
  }

  static List<WishAmount> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WishAmount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WishAmount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WishAmount> mapFromJson(dynamic json) {
    final map = <String, WishAmount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WishAmount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WishAmount-objects as value to a dart map
  static Map<String, List<WishAmount>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WishAmount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WishAmount.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tenThousandths',
    'currency',
  };
}

