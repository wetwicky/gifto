//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PurchaseInvitation {
  /// Returns a new [PurchaseInvitation] instance.
  PurchaseInvitation({
    required this.id,
    required this.inviterDisplayName,
    required this.amountTenThousandths,
    required this.currency,
    required this.createdAt,
  });

  String id;

  String? inviterDisplayName;

  /// Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.
  int amountTenThousandths;

  String currency;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PurchaseInvitation &&
    other.id == id &&
    other.inviterDisplayName == inviterDisplayName &&
    other.amountTenThousandths == amountTenThousandths &&
    other.currency == currency &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (inviterDisplayName == null ? 0 : inviterDisplayName!.hashCode) +
    (amountTenThousandths.hashCode) +
    (currency.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'PurchaseInvitation[id=$id, inviterDisplayName=$inviterDisplayName, amountTenThousandths=$amountTenThousandths, currency=$currency, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
    if (this.inviterDisplayName != null) {
      json[r'inviterDisplayName'] = this.inviterDisplayName;
    } else {
      json[r'inviterDisplayName'] = null;
    }
      json[r'amountTenThousandths'] = this.amountTenThousandths;
      json[r'currency'] = this.currency;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [PurchaseInvitation] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PurchaseInvitation? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "PurchaseInvitation[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "PurchaseInvitation[id]" has a null value in JSON.');
        assert(json.containsKey(r'inviterDisplayName'), 'Required key "PurchaseInvitation[inviterDisplayName]" is missing from JSON.');
        assert(json.containsKey(r'amountTenThousandths'), 'Required key "PurchaseInvitation[amountTenThousandths]" is missing from JSON.');
        assert(json[r'amountTenThousandths'] != null, 'Required key "PurchaseInvitation[amountTenThousandths]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "PurchaseInvitation[currency]" is missing from JSON.');
        assert(json[r'currency'] != null, 'Required key "PurchaseInvitation[currency]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "PurchaseInvitation[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "PurchaseInvitation[createdAt]" has a null value in JSON.');
        return true;
      }());

      return PurchaseInvitation(
        id: mapValueOfType<String>(json, r'id')!,
        inviterDisplayName: mapValueOfType<String>(json, r'inviterDisplayName'),
        amountTenThousandths: mapValueOfType<int>(json, r'amountTenThousandths')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<PurchaseInvitation> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PurchaseInvitation>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PurchaseInvitation.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PurchaseInvitation> mapFromJson(dynamic json) {
    final map = <String, PurchaseInvitation>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PurchaseInvitation.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PurchaseInvitation-objects as value to a dart map
  static Map<String, List<PurchaseInvitation>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PurchaseInvitation>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PurchaseInvitation.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'inviterDisplayName',
    'amountTenThousandths',
    'currency',
    'createdAt',
  };
}

