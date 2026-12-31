//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportSharedPurchase {
  /// Returns a new [ExportSharedPurchase] instance.
  ExportSharedPurchase({
    required this.id,
    required this.listId,
    required this.wishId,
    required this.reserverId,
    required this.currency,
    required this.settled,
    required this.createdAt,
    this.participants = const [],
  });

  String id;

  String listId;

  String wishId;

  String reserverId;

  String currency;

  bool settled;

  DateTime createdAt;

  List<ExportPurchaseParticipant> participants;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportSharedPurchase &&
    other.id == id &&
    other.listId == listId &&
    other.wishId == wishId &&
    other.reserverId == reserverId &&
    other.currency == currency &&
    other.settled == settled &&
    other.createdAt == createdAt &&
    _deepEquality.equals(other.participants, participants);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (listId.hashCode) +
    (wishId.hashCode) +
    (reserverId.hashCode) +
    (currency.hashCode) +
    (settled.hashCode) +
    (createdAt.hashCode) +
    (participants.hashCode);

  @override
  String toString() => 'ExportSharedPurchase[id=$id, listId=$listId, wishId=$wishId, reserverId=$reserverId, currency=$currency, settled=$settled, createdAt=$createdAt, participants=$participants]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'listId'] = this.listId;
      json[r'wishId'] = this.wishId;
      json[r'reserverId'] = this.reserverId;
      json[r'currency'] = this.currency;
      json[r'settled'] = this.settled;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'participants'] = this.participants;
    return json;
  }

  /// Returns a new [ExportSharedPurchase] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportSharedPurchase? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ExportSharedPurchase[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ExportSharedPurchase[id]" has a null value in JSON.');
        assert(json.containsKey(r'listId'), 'Required key "ExportSharedPurchase[listId]" is missing from JSON.');
        assert(json[r'listId'] != null, 'Required key "ExportSharedPurchase[listId]" has a null value in JSON.');
        assert(json.containsKey(r'wishId'), 'Required key "ExportSharedPurchase[wishId]" is missing from JSON.');
        assert(json[r'wishId'] != null, 'Required key "ExportSharedPurchase[wishId]" has a null value in JSON.');
        assert(json.containsKey(r'reserverId'), 'Required key "ExportSharedPurchase[reserverId]" is missing from JSON.');
        assert(json[r'reserverId'] != null, 'Required key "ExportSharedPurchase[reserverId]" has a null value in JSON.');
        assert(json.containsKey(r'currency'), 'Required key "ExportSharedPurchase[currency]" is missing from JSON.');
        assert(json[r'currency'] != null, 'Required key "ExportSharedPurchase[currency]" has a null value in JSON.');
        assert(json.containsKey(r'settled'), 'Required key "ExportSharedPurchase[settled]" is missing from JSON.');
        assert(json[r'settled'] != null, 'Required key "ExportSharedPurchase[settled]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportSharedPurchase[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportSharedPurchase[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'participants'), 'Required key "ExportSharedPurchase[participants]" is missing from JSON.');
        assert(json[r'participants'] != null, 'Required key "ExportSharedPurchase[participants]" has a null value in JSON.');
        return true;
      }());

      return ExportSharedPurchase(
        id: mapValueOfType<String>(json, r'id')!,
        listId: mapValueOfType<String>(json, r'listId')!,
        wishId: mapValueOfType<String>(json, r'wishId')!,
        reserverId: mapValueOfType<String>(json, r'reserverId')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        settled: mapValueOfType<bool>(json, r'settled')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        participants: ExportPurchaseParticipant.listFromJson(json[r'participants']),
      );
    }
    return null;
  }

  static List<ExportSharedPurchase> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportSharedPurchase>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportSharedPurchase.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportSharedPurchase> mapFromJson(dynamic json) {
    final map = <String, ExportSharedPurchase>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportSharedPurchase.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportSharedPurchase-objects as value to a dart map
  static Map<String, List<ExportSharedPurchase>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportSharedPurchase>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportSharedPurchase.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'listId',
    'wishId',
    'reserverId',
    'currency',
    'settled',
    'createdAt',
    'participants',
  };
}

