//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Wish {
  /// Returns a new [Wish] instance.
  Wish({
    required this.id,
    required this.name,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.etag,
    this.links = const [],
    this.amount,
  });

  String id;

  String name;

  String? notes;

  DateTime createdAt;

  DateTime updatedAt;

  String etag;

  List<String> links;

  WishAmount? amount;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Wish &&
    other.id == id &&
    other.name == name &&
    other.notes == notes &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.etag == etag &&
    _deepEquality.equals(other.links, links) &&
    other.amount == amount;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (notes == null ? 0 : notes!.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (etag.hashCode) +
    (links.hashCode) +
    (amount == null ? 0 : amount!.hashCode);

  @override
  String toString() => 'Wish[id=$id, name=$name, notes=$notes, createdAt=$createdAt, updatedAt=$updatedAt, etag=$etag, links=$links, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'etag'] = this.etag;
      json[r'links'] = this.links;
    if (this.amount != null) {
      json[r'amount'] = this.amount;
    } else {
      json[r'amount'] = null;
    }
    return json;
  }

  /// Returns a new [Wish] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Wish? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Wish[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Wish[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "Wish[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "Wish[name]" has a null value in JSON.');
        assert(json.containsKey(r'notes'), 'Required key "Wish[notes]" is missing from JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "Wish[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "Wish[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "Wish[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "Wish[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'etag'), 'Required key "Wish[etag]" is missing from JSON.');
        assert(json[r'etag'] != null, 'Required key "Wish[etag]" has a null value in JSON.');
        assert(json.containsKey(r'links'), 'Required key "Wish[links]" is missing from JSON.');
        assert(json[r'links'] != null, 'Required key "Wish[links]" has a null value in JSON.');
        return true;
      }());

      return Wish(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        notes: mapValueOfType<String>(json, r'notes'),
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        etag: mapValueOfType<String>(json, r'etag')!,
        links: json[r'links'] is Iterable
            ? (json[r'links'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        amount: WishAmount.fromJson(json[r'amount']),
      );
    }
    return null;
  }

  static List<Wish> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Wish>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Wish.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Wish> mapFromJson(dynamic json) {
    final map = <String, Wish>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Wish.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Wish-objects as value to a dart map
  static Map<String, List<Wish>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Wish>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Wish.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'notes',
    'createdAt',
    'updatedAt',
    'etag',
    'links',
  };
}

