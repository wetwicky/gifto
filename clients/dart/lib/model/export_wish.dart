//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportWish {
  /// Returns a new [ExportWish] instance.
  ExportWish({
    required this.id,
    required this.name,
    required this.notes,
    this.links = const [],
    required this.amount,
    required this.createdAt,
    required this.updatedAt,
  });

  String id;

  String name;

  String? notes;

  List<String>? links;

  WishAmount? amount;

  DateTime createdAt;

  DateTime updatedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportWish &&
    other.id == id &&
    other.name == name &&
    other.notes == notes &&
    _deepEquality.equals(other.links, links) &&
    other.amount == amount &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (notes == null ? 0 : notes!.hashCode) +
    (links == null ? 0 : links!.hashCode) +
    (amount == null ? 0 : amount!.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode);

  @override
  String toString() => 'ExportWish[id=$id, name=$name, notes=$notes, links=$links, amount=$amount, createdAt=$createdAt, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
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
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [ExportWish] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportWish? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ExportWish[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ExportWish[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "ExportWish[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "ExportWish[name]" has a null value in JSON.');
        assert(json.containsKey(r'notes'), 'Required key "ExportWish[notes]" is missing from JSON.');
        assert(json.containsKey(r'links'), 'Required key "ExportWish[links]" is missing from JSON.');
        assert(json.containsKey(r'amount'), 'Required key "ExportWish[amount]" is missing from JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ExportWish[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ExportWish[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "ExportWish[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "ExportWish[updatedAt]" has a null value in JSON.');
        return true;
      }());

      return ExportWish(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        notes: mapValueOfType<String>(json, r'notes'),
        links: json[r'links'] is Iterable
            ? (json[r'links'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        amount: WishAmount.fromJson(json[r'amount']),
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
      );
    }
    return null;
  }

  static List<ExportWish> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportWish>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportWish.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportWish> mapFromJson(dynamic json) {
    final map = <String, ExportWish>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportWish.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportWish-objects as value to a dart map
  static Map<String, List<ExportWish>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportWish>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportWish.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'notes',
    'links',
    'amount',
    'createdAt',
    'updatedAt',
  };
}

