//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WishAmountRequest {
  /// Returns a new [WishAmountRequest] instance.
  WishAmountRequest({
    required this.tenThousandths,
    this.currency,
  });

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int tenThousandths;

  String? currency;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WishAmountRequest &&
    other.tenThousandths == tenThousandths &&
    other.currency == currency;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (tenThousandths.hashCode) +
    (currency == null ? 0 : currency!.hashCode);

  @override
  String toString() => 'WishAmountRequest[tenThousandths=$tenThousandths, currency=$currency]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'tenThousandths'] = this.tenThousandths;
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
    return json;
  }

  /// Returns a new [WishAmountRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WishAmountRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenThousandths'), 'Required key "WishAmountRequest[tenThousandths]" is missing from JSON.');
        assert(json[r'tenThousandths'] != null, 'Required key "WishAmountRequest[tenThousandths]" has a null value in JSON.');
        return true;
      }());

      return WishAmountRequest(
        tenThousandths: mapValueOfType<int>(json, r'tenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency'),
      );
    }
    return null;
  }

  static List<WishAmountRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WishAmountRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WishAmountRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WishAmountRequest> mapFromJson(dynamic json) {
    final map = <String, WishAmountRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WishAmountRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WishAmountRequest-objects as value to a dart map
  static Map<String, List<WishAmountRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WishAmountRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WishAmountRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tenThousandths',
  };
}

