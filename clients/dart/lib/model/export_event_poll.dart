//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportEventPoll {
  /// Returns a new [ExportEventPoll] instance.
  ExportEventPoll({
    required this.id,
    this.myVotes = const [],
  });

  String id;

  List<String> myVotes;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ExportEventPoll &&
    other.id == id &&
    _deepEquality.equals(other.myVotes, myVotes);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (myVotes.hashCode);

  @override
  String toString() => 'ExportEventPoll[id=$id, myVotes=$myVotes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'myVotes'] = this.myVotes;
    return json;
  }

  /// Returns a new [ExportEventPoll] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportEventPoll? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ExportEventPoll[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ExportEventPoll[id]" has a null value in JSON.');
        assert(json.containsKey(r'myVotes'), 'Required key "ExportEventPoll[myVotes]" is missing from JSON.');
        assert(json[r'myVotes'] != null, 'Required key "ExportEventPoll[myVotes]" has a null value in JSON.');
        return true;
      }());

      return ExportEventPoll(
        id: mapValueOfType<String>(json, r'id')!,
        myVotes: json[r'myVotes'] is Iterable
            ? (json[r'myVotes'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<ExportEventPoll> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ExportEventPoll>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportEventPoll.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportEventPoll> mapFromJson(dynamic json) {
    final map = <String, ExportEventPoll>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportEventPoll.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportEventPoll-objects as value to a dart map
  static Map<String, List<ExportEventPoll>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ExportEventPoll>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportEventPoll.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'myVotes',
  };
}

