//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PersonalDataExport {
  /// Returns a new [PersonalDataExport] instance.
  PersonalDataExport({
    required this.formatVersion,
    required this.exportedAt,
    required this.profile,
    this.lists = const [],
    this.connections = const [],
    this.invitations = const [],
    this.reservations = const [],
    this.reports = const [],
    this.sharedPurchases = const [],
    this.events = const [],
    this.eventPolls = const [],
  });

  int formatVersion;

  DateTime exportedAt;

  ExportProfile profile;

  List<ExportList> lists;

  List<ExportConnection> connections;

  List<ExportInvitation> invitations;

  List<ExportReservation> reservations;

  List<ExportReport> reports;

  List<ExportSharedPurchase> sharedPurchases;

  List<ExportEvent> events;

  List<ExportEventPoll> eventPolls;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PersonalDataExport &&
    other.formatVersion == formatVersion &&
    other.exportedAt == exportedAt &&
    other.profile == profile &&
    _deepEquality.equals(other.lists, lists) &&
    _deepEquality.equals(other.connections, connections) &&
    _deepEquality.equals(other.invitations, invitations) &&
    _deepEquality.equals(other.reservations, reservations) &&
    _deepEquality.equals(other.reports, reports) &&
    _deepEquality.equals(other.sharedPurchases, sharedPurchases) &&
    _deepEquality.equals(other.events, events) &&
    _deepEquality.equals(other.eventPolls, eventPolls);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (formatVersion.hashCode) +
    (exportedAt.hashCode) +
    (profile.hashCode) +
    (lists.hashCode) +
    (connections.hashCode) +
    (invitations.hashCode) +
    (reservations.hashCode) +
    (reports.hashCode) +
    (sharedPurchases.hashCode) +
    (events.hashCode) +
    (eventPolls.hashCode);

  @override
  String toString() => 'PersonalDataExport[formatVersion=$formatVersion, exportedAt=$exportedAt, profile=$profile, lists=$lists, connections=$connections, invitations=$invitations, reservations=$reservations, reports=$reports, sharedPurchases=$sharedPurchases, events=$events, eventPolls=$eventPolls]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'formatVersion'] = this.formatVersion;
      json[r'exportedAt'] = this.exportedAt.toUtc().toIso8601String();
      json[r'profile'] = this.profile;
      json[r'lists'] = this.lists;
      json[r'connections'] = this.connections;
      json[r'invitations'] = this.invitations;
      json[r'reservations'] = this.reservations;
      json[r'reports'] = this.reports;
      json[r'sharedPurchases'] = this.sharedPurchases;
      json[r'events'] = this.events;
      json[r'eventPolls'] = this.eventPolls;
    return json;
  }

  /// Returns a new [PersonalDataExport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PersonalDataExport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'formatVersion'), 'Required key "PersonalDataExport[formatVersion]" is missing from JSON.');
        assert(json[r'formatVersion'] != null, 'Required key "PersonalDataExport[formatVersion]" has a null value in JSON.');
        assert(json.containsKey(r'exportedAt'), 'Required key "PersonalDataExport[exportedAt]" is missing from JSON.');
        assert(json[r'exportedAt'] != null, 'Required key "PersonalDataExport[exportedAt]" has a null value in JSON.');
        assert(json.containsKey(r'profile'), 'Required key "PersonalDataExport[profile]" is missing from JSON.');
        assert(json[r'profile'] != null, 'Required key "PersonalDataExport[profile]" has a null value in JSON.');
        assert(json.containsKey(r'lists'), 'Required key "PersonalDataExport[lists]" is missing from JSON.');
        assert(json[r'lists'] != null, 'Required key "PersonalDataExport[lists]" has a null value in JSON.');
        assert(json.containsKey(r'connections'), 'Required key "PersonalDataExport[connections]" is missing from JSON.');
        assert(json[r'connections'] != null, 'Required key "PersonalDataExport[connections]" has a null value in JSON.');
        assert(json.containsKey(r'invitations'), 'Required key "PersonalDataExport[invitations]" is missing from JSON.');
        assert(json[r'invitations'] != null, 'Required key "PersonalDataExport[invitations]" has a null value in JSON.');
        assert(json.containsKey(r'reservations'), 'Required key "PersonalDataExport[reservations]" is missing from JSON.');
        assert(json[r'reservations'] != null, 'Required key "PersonalDataExport[reservations]" has a null value in JSON.');
        assert(json.containsKey(r'reports'), 'Required key "PersonalDataExport[reports]" is missing from JSON.');
        assert(json[r'reports'] != null, 'Required key "PersonalDataExport[reports]" has a null value in JSON.');
        assert(json.containsKey(r'sharedPurchases'), 'Required key "PersonalDataExport[sharedPurchases]" is missing from JSON.');
        assert(json[r'sharedPurchases'] != null, 'Required key "PersonalDataExport[sharedPurchases]" has a null value in JSON.');
        assert(json.containsKey(r'events'), 'Required key "PersonalDataExport[events]" is missing from JSON.');
        assert(json[r'events'] != null, 'Required key "PersonalDataExport[events]" has a null value in JSON.');
        assert(json.containsKey(r'eventPolls'), 'Required key "PersonalDataExport[eventPolls]" is missing from JSON.');
        assert(json[r'eventPolls'] != null, 'Required key "PersonalDataExport[eventPolls]" has a null value in JSON.');
        return true;
      }());

      return PersonalDataExport(
        formatVersion: mapValueOfType<int>(json, r'formatVersion')!,
        exportedAt: mapDateTime(json, r'exportedAt', r'')!,
        profile: ExportProfile.fromJson(json[r'profile'])!,
        lists: ExportList.listFromJson(json[r'lists']),
        connections: ExportConnection.listFromJson(json[r'connections']),
        invitations: ExportInvitation.listFromJson(json[r'invitations']),
        reservations: ExportReservation.listFromJson(json[r'reservations']),
        reports: ExportReport.listFromJson(json[r'reports']),
        sharedPurchases: ExportSharedPurchase.listFromJson(json[r'sharedPurchases']),
        events: ExportEvent.listFromJson(json[r'events']),
        eventPolls: ExportEventPoll.listFromJson(json[r'eventPolls']),
      );
    }
    return null;
  }

  static List<PersonalDataExport> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PersonalDataExport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PersonalDataExport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PersonalDataExport> mapFromJson(dynamic json) {
    final map = <String, PersonalDataExport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PersonalDataExport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PersonalDataExport-objects as value to a dart map
  static Map<String, List<PersonalDataExport>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PersonalDataExport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PersonalDataExport.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'formatVersion',
    'exportedAt',
    'profile',
    'lists',
    'connections',
    'invitations',
    'reservations',
    'reports',
    'sharedPurchases',
    'events',
    'eventPolls',
  };
}

