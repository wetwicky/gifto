import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/events/event_client.dart';
import 'package:gifto/events/event_poll_client.dart';
import 'package:gifto/events/events_screen.dart';
import 'package:gifto/invitations/connections_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('creates an exchange with a proposed date', (tester) async {
    final auth = _Auth();
    final polls = _Polls();
    addTearDown(auth.dispose);
    await _pump(tester, auth, _Events(), polls: polls);
    await tester.tap(find.byKey(const Key('createEvent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gift exchange').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('eventParticipant-marie')));
    await tester.ensureVisible(find.byKey(const Key('pollMode')));
    await tester.tap(find.byKey(const Key('pollMode')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('addPollDate')));
    await tester.tap(find.byKey(const Key('addPollDate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('eventAmount')), '30');
    await tester.ensureVisible(find.byKey(const Key('saveEvent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveEvent')));
    await tester.pumpAndSettle();
    expect(polls.participants, ['marie']);
    expect(polls.proposed, hasLength(1));
    expect(polls.target, 300000);
  });

  testWidgets(
    'shows poll totals and lets the organizer vote and choose a date',
    (tester) async {
      final auth = _Auth();
      final polls = _Polls()
        ..items = [
          generated.EventPollResponse(
            id: 'poll',
            organizerId: 'owner',
            targetTenThousandths: 300000,
            currency: 'CAD',
            createdAt: DateTime.utc(2027),
            options: [
              generated.EventPollOption(date: DateTime(2027, 12, 6), count: 1),
              generated.EventPollOption(date: DateTime(2027, 12, 7), count: 2),
            ],
          ),
        ];
      addTearDown(auth.dispose);
      await _pump(tester, auth, _Events(), polls: polls);
      expect(find.text('2 votes · Most available'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pollVote-poll-2027-12-07')));
      await tester.tap(find.byKey(const Key('savePollVotes-poll')));
      await tester.pumpAndSettle();
      expect(polls.votes?.single, DateTime(2027, 12, 7));
      await tester.tap(find.text('Choose this date').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose this date').last);
      await tester.pumpAndSettle();
      expect(polls.chosen, DateTime(2027, 12, 7));
    },
  );

  testWidgets('creates a birthday with participants and selected currency', (
    tester,
  ) async {
    final events = _Events();
    final auth = _Auth();
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    await tester.tap(find.byKey(const Key('createEvent')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('eventCurrency')))
          .controller!
          .text,
      'CAD',
    );
    await tester.tap(find.byKey(const Key('eventParticipant-marie')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marie').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('eventDate')));
    await tester.tap(find.byKey(const Key('eventDate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('eventYearly')));
    await tester.tap(find.byKey(const Key('eventYearly')));
    await tester.enterText(find.byKey(const Key('eventAmount')), '30');
    await tester.enterText(find.byKey(const Key('eventCurrency')), 'EUR');
    await tester.ensureVisible(find.byKey(const Key('saveEvent')));
    await tester.tap(find.byKey(const Key('saveEvent')));
    await tester.pumpAndSettle();
    expect(events.request?.kind, 'birthday');
    expect(events.request?.beneficiaryId, 'marie');
    expect(events.request?.participantIds, ['marie']);
    expect(events.request?.targetTenThousandths, 300000);
    expect(events.request?.currency, 'EUR');
    expect(events.request?.yearly, isTrue);
    expect(find.text('Event created.'), findsOneWidget);
  });

  testWidgets('clears event data on sign out and ignores a late response', (
    tester,
  ) async {
    final auth = _Auth();
    final events = _Events()..pending = Completer<EventReply>();
    addTearDown(auth.dispose);
    await _pump(tester, auth, events, settle: false);
    await tester.pump();
    auth.signOutUser();
    await tester.pump();
    events.pending!.complete(
      EventReply(EventResult.loaded, events: [_event()]),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('CAD'), findsNothing);
    expect(find.byKey(const Key('createEvent')), findsNothing);
  });

  testWidgets('offline does not load or allow creation', (tester) async {
    final auth = _Auth();
    final events = _Events();
    addTearDown(auth.dispose);
    await _pump(tester, auth, events, offline: true);
    expect(find.text('Connect to view or create events.'), findsOneWidget);
    expect(events.listCalls, 0);
    expect(find.byKey(const Key('createEvent')), findsNothing);
  });

  testWidgets('shows participant birthday and exact amount in French', (
    tester,
  ) async {
    final auth = _Auth();
    final events = _Events()..items = [_event()];
    addTearDown(auth.dispose);
    await _pump(tester, auth, events, locale: 'fr');
    expect(find.text('Anniversaire — Marie'), findsOneWidget);
    expect(find.textContaining('30 CAD'), findsOneWidget);
  });

  testWidgets('shows the next yearly occurrence and its recurrence label', (
    tester,
  ) async {
    final auth = _Auth();
    final events = _Events()
      ..items = [_event(yearly: true, nextOccurrence: DateTime(2028, 3, 15))];
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    expect(find.textContaining('Mar 15, 2028'), findsOneWidget);
    expect(find.textContaining('Repeats yearly'), findsOneWidget);
    events.items = [
      _event(yearly: true, nextOccurrence: DateTime(2029, 3, 15)),
    ];
    await tester.pump(const Duration(days: 1));
    await tester.pumpAndSettle();
    expect(events.listCalls, 2);
    expect(find.textContaining('Mar 15, 2029'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('shows an unconnected beneficiary and handles missing names', (
    tester,
  ) async {
    final auth = _Auth();
    final events = _Events()
      ..items = [
        _event(beneficiaryId: 'other', beneficiaryName: 'Alex'),
        _event(beneficiaryId: 'missing', beneficiaryName: ' '),
      ];
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    expect(find.text('Birthday — Alex'), findsOneWidget);
    expect(find.text('Birthday — Unnamed person'), findsOneWidget);
  });

  testWidgets('ignores a creation response after sign out', (tester) async {
    final auth = _Auth();
    final events = _Events()..pendingCreate = Completer<EventReply>();
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    await tester.tap(find.byKey(const Key('createEvent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('You').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('eventDate')));
    await tester.tap(find.byKey(const Key('eventDate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('eventAmount')), '10');
    await tester.ensureVisible(find.byKey(const Key('saveEvent')));
    await tester.tap(find.byKey(const Key('saveEvent')));
    await tester.pump();
    expect(events.request, isNotNull);
    auth.signOutUser();
    await tester.pump();
    events.pendingCreate!.complete(
      EventReply(EventResult.created, events: [_event()]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Event created.'), findsNothing);
    expect(find.byKey(const Key('saveEvent')), findsNothing);
  });

  testWidgets('exchange uses default currency without a beneficiary', (
    tester,
  ) async {
    final auth = _Auth();
    final events = _Events();
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    await tester.tap(find.byKey(const Key('createEvent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gift exchange').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('eventDate')));
    await tester.tap(find.byKey(const Key('eventDate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('eventAmount')), '0.1234');
    await tester.ensureVisible(find.byKey(const Key('saveEvent')));
    await tester.tap(find.byKey(const Key('saveEvent')));
    await tester.pumpAndSettle();
    expect(events.request?.kind, 'exchange');
    expect(events.request?.beneficiaryId, isNull);
    expect(events.request?.currency, 'CAD');
    expect(events.request?.targetTenThousandths, 1234);
  });

  testWidgets('organizer confirms a draw and sees only their own recipient', (
    tester,
  ) async {
    final auth = _Auth();
    final events = _Events()..items = [_event(kind: 'exchange')];
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    await tester.tap(find.byKey(const Key('runDraw-event')));
    await tester.pumpAndSettle();
    expect(find.textContaining('cannot be drawn again'), findsOneWidget);
    expect(events.runDrawCalls, 0);
    await tester.tap(find.text('Run draw').last);
    await tester.pumpAndSettle();
    expect(events.runDrawCalls, 1);
    await tester.tap(find.byKey(const Key('viewDraw-event')));
    await tester.pumpAndSettle();
    expect(events.getDrawCalls, 1);
    expect(find.text('Marie'), findsOneWidget);
  });

  testWidgets(
    'submits mutual exclusions and retains them after an impossible draw',
    (tester) async {
      final auth = _Auth();
      final events = _Events()
        ..items = [_event(kind: 'exchange')]
        ..constrainedResult = EventResult.impossible;
      addTearDown(auth.dispose);
      await _pump(tester, auth, events);
      await tester.tap(find.byKey(const Key('runDraw-event')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('You').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marie').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('exclusionMutual')));
      await tester.tap(find.byKey(const Key('exclusionMutual')));
      await tester.ensureVisible(find.byKey(const Key('addExclusion')));
      await tester.tap(find.byKey(const Key('addExclusion')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmDraw')));
      await tester.pumpAndSettle();
      expect(events.runDrawCalls, 0);
      expect(events.exclusions, [
        generated.DrawExclusion(giverId: 'owner', recipientId: 'marie'),
        generated.DrawExclusion(giverId: 'marie', recipientId: 'owner'),
      ]);
      expect(find.textContaining('No complete draw'), findsOneWidget);
      await tester.tap(find.byKey(const Key('runDraw-event')));
      await tester.pumpAndSettle();
      expect(find.text('You → Marie'), findsOneWidget);
      expect(find.text('Marie → You'), findsOneWidget);
    },
  );

  testWidgets('hides exclusion editor on sign out', (tester) async {
    final auth = _Auth();
    final events = _Events()..items = [_event(kind: 'exchange')];
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    await tester.tap(find.byKey(const Key('runDraw-event')));
    await tester.pumpAndSettle();
    auth.signOutUser();
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.byKey(const Key('confirmDraw')), findsNothing);
  });

  testWidgets('exclusion editor fits a narrow screen in French', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = _Auth();
    addTearDown(auth.dispose);
    await _pump(
      tester,
      auth,
      _Events()..items = [_event(kind: 'exchange')],
      locale: 'fr',
      textScale: 1.5,
    );
    await tester.tap(find.byKey(const Key('runDraw-event')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('confirmDraw')), findsOneWidget);
  });

  testWidgets('a late recipient response is ignored after sign out', (
    tester,
  ) async {
    final auth = _Auth();
    final events = _Events()
      ..items = [_event(kind: 'exchange')]
      ..pendingDraw = Completer<EventReply>();
    addTearDown(auth.dispose);
    await _pump(tester, auth, events);
    await tester.tap(find.byKey(const Key('viewDraw-event')));
    await tester.pump();
    auth.signOutUser();
    await tester.pump();
    events.pendingDraw!.complete(
      EventReply(
        EventResult.loaded,
        recipient: generated.EventDrawResponse(
          recipientId: 'marie',
          recipientDisplayName: 'Marie',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Marie'), findsNothing);
  });

  testWidgets('French event form remains usable on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = _Auth();
    addTearDown(auth.dispose);
    await _pump(tester, auth, _Events(), locale: 'fr', textScale: 1.5);
    await tester.tap(find.byKey(const Key('createEvent')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveEvent')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('saveEvent')), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Auth auth,
  _Events events, {
  bool offline = false,
  bool settle = true,
  String locale = 'en',
  double textScale = 1,
  _Polls? polls,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authGatewayProvider.overrideWithValue(auth),
        eventClientProvider.overrideWithValue(events),
        eventPollClientProvider.overrideWithValue(polls ?? _Polls()),
        connectionsClientProvider.overrideWithValue(_Connections()),
        meClientProvider.overrideWithValue(_Me()),
        offlineStatusProvider.overrideWith(
          offline ? _Offline.new : _Online.new,
        ),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const EventsScreen(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

class _Polls implements EventPollClient {
  List<generated.EventPollResponse> items = [];
  List<DateTime>? votes;
  DateTime? chosen;
  List<String>? participants;
  List<DateTime>? proposed;
  int? target;
  @override
  Future<EventPollReply> list(String token) async =>
      EventPollReply(EventResult.loaded, polls: items);
  @override
  Future<EventPollReply> create(
    String token,
    List<String> participants,
    List<DateTime> options,
    int target,
    String currency,
  ) async {
    this.participants = participants;
    proposed = options;
    this.target = target;
    return const EventPollReply(EventResult.created);
  }

  @override
  Future<EventPollReply> vote(
    String token,
    String id,
    List<DateTime> dates,
  ) async {
    votes = dates;
    return const EventPollReply(EventResult.created);
  }

  @override
  Future<EventPollReply> finalize(
    String token,
    String id,
    DateTime date,
  ) async {
    chosen = date;
    return const EventPollReply(EventResult.created);
  }
}

class _Online extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.online;
}

class _Offline extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.offline;
}

class _Auth implements AuthGateway {
  final _changes = StreamController<SignedInUser?>.broadcast();
  @override
  Stream<SignedInUser?> signedInUser() async* {
    yield const SignedInUser(email: 'owner@example.test');
    yield* _changes.stream;
  }

  void signOutUser() => _changes.add(null);
  Future<void> dispose() => _changes.close();
  @override
  Future<String> freshIdToken() async => 'token';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Me implements MeClient {
  @override
  Future<MeLoadOutcome> get(String idToken) async => const MeLoaded(
    MeProfile(
      id: 'owner',
      email: 'owner@example.test',
      displayName: 'Owner',
      etag: 'etag',
      defaultCurrency: 'CAD',
    ),
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Connections implements ConnectionsClient {
  @override
  Future<ConnectionsReply> get(String token) async => const ConnectionsReply(
    ConnectionsResult.loaded,
    [ConnectionItem('marie', 'Marie', 'version')],
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Events implements EventClient {
  generated.CreateEventRequest? request;
  Completer<EventReply>? pending;
  Completer<EventReply>? pendingCreate;
  List<generated.EventResponse> items = [];
  int listCalls = 0;
  int runDrawCalls = 0;
  int getDrawCalls = 0;
  List<generated.DrawExclusion>? exclusions;
  EventResult constrainedResult = EventResult.drawn;
  Completer<EventReply>? pendingDraw;
  @override
  Future<EventReply> list(String token) async {
    listCalls++;
    return pending == null
        ? EventReply(EventResult.loaded, events: items)
        : pending!.future;
  }

  @override
  Future<EventReply> create(
    String token,
    generated.CreateEventRequest request,
  ) async {
    this.request = request;
    return pendingCreate == null
        ? EventReply(EventResult.created, events: [_event()])
        : pendingCreate!.future;
  }

  @override
  Future<EventReply> runDraw(String token, String eventId) async {
    runDrawCalls++;
    return const EventReply(EventResult.drawn);
  }

  @override
  Future<EventReply> runDrawWithExclusions(
    String token,
    String eventId,
    List<generated.DrawExclusion> exclusions,
  ) async {
    this.exclusions = exclusions;
    return EventReply(constrainedResult);
  }

  @override
  Future<EventReply> getMyDraw(String token, String eventId) async {
    getDrawCalls++;
    return pendingDraw?.future ??
        EventReply(
          EventResult.loaded,
          recipient: generated.EventDrawResponse(
            recipientId: 'marie',
            recipientDisplayName: 'Marie',
          ),
        );
  }
}

generated.EventResponse _event({
  String kind = 'birthday',
  String beneficiaryId = 'marie',
  String? beneficiaryName = 'Marie',
  bool yearly = false,
  DateTime? nextOccurrence,
}) => generated.EventResponse(
  id: 'event',
  organizerId: 'owner',
  kind: kind,
  beneficiaryId: beneficiaryId,
  beneficiaryDisplayName: beneficiaryName,
  participantIds: ['owner', 'marie'],
  date: DateTime(2027, 3, 15),
  targetTenThousandths: 300000,
  currency: 'CAD',
  createdAt: DateTime.utc(2026),
  yearly: yearly,
  nextOccurrence: nextOccurrence ?? DateTime(2027, 3, 15),
);
