import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/invitations/connections_client.dart';
import 'package:gifto/invitations/connections_screen.dart';
import 'package:gifto/invitations/invitations_client.dart';
import 'package:gifto/invitations/invitations_screen.dart';
import 'package:gifto/sharing/purchase_invitations_client.dart';
import 'package:gifto/sharing/purchase_invitations_view.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('purchase inbox uses the authenticated endpoint and rejects failures', () async {
    var status = 200;
    var body =
        '{"items":[{"id":"p1","inviterDisplayName":"Marie","amountTenThousandths":200001,"currency":"CAD","createdAt":"2026-01-02T00:00:00Z"}]}';
    final client = ApiPurchaseInvitationsClient(
      'https://api.example.test/',
      MockClient((request) async {
        expect(request.url.path, '/v1/me/shared-purchase-invitations');
        expect(request.headers['authorization'], 'Bearer fresh');
        return http.Response(body, status);
      }),
    );
    final reply = await client.get('fresh');
    expect(reply.result, PurchaseInvitationsResult.loaded);
    expect(reply.items.single.amount, 200001);
    for (final entry in {
      401: PurchaseInvitationsResult.unauthorized,
      500: PurchaseInvitationsResult.failed,
      200: PurchaseInvitationsResult.failed,
    }.entries) {
      status = entry.key;
      body = '{}';
      expect((await client.get('fresh')).result, entry.value);
    }
  });

  testWidgets('purchase inbox opens on demand and displays exact amount', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com')..verified = true;
    final purchases = _Purchases();
    await _pump(tester, auth, _Invitations(auth), purchases: purchases);
    expect(purchases.tokens, isEmpty);
    await tester.tap(find.byKey(const Key('purchaseInvitationsButton')));
    await tester.pumpAndSettle();
    expect(purchases.tokens, hasLength(1));
    expect(find.text('Marie'), findsOneWidget);
    expect(find.textContaining('20.0001 CAD'), findsOneWidget);
  });

  testWidgets(
    'purchase inbox clears stale account responses and offline data',
    (tester) async {
      final auth = _Auth(email: 'alex@example.com');
      final status = _MutableStatus();
      final purchases = _Purchases()
        ..firstGet = Completer<PurchaseInvitationsReply>();
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authGatewayProvider.overrideWithValue(auth),
            purchaseInvitationsClientProvider.overrideWithValue(purchases),
            offlineStatusProvider.overrideWith(() => status),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: PurchaseInvitationsView()),
          ),
        ),
      );
      await tester.pump();
      auth.switchUser('other@example.com');
      await tester.pumpAndSettle();
      expect(find.text('Marie'), findsOneWidget);
      purchases.firstGet!.complete(
        PurchaseInvitationsReply(PurchaseInvitationsResult.loaded, [
          PurchaseInvitation(
            id: 'old',
            inviter: 'Old account',
            amount: 1,
            currency: 'CAD',
            createdAt: _date,
          ),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Old account'), findsNothing);
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      expect(find.text('Marie'), findsNothing);
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const Key('refreshPurchaseInvitations')),
            )
            .onPressed,
        isNull,
      );
      status.set(OfflineStatus.online);
      await tester.pumpAndSettle();
      expect(find.text('Marie'), findsOneWidget);
    },
  );

  testWidgets('French purchase inbox fits a narrow screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = _Auth(email: 'alex@example.com');
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authGatewayProvider.overrideWithValue(auth),
          purchaseInvitationsClientProvider.overrideWithValue(_Purchases()),
          offlineStatusProvider.overrideWith(_Online.new),
        ],
        child: const MaterialApp(
          locale: Locale('fr'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: PurchaseInvitationsView()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Marie'), findsOneWidget);
    expect(find.textContaining('20,0001 CAD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'connection client sends the version and handles stale removal',
    () async {
      final requests = <http.Request>[];
      final client = ApiConnectionsClient(
        'https://api.example.test',
        MockClient((request) async {
          requests.add(request);
          return request.method == 'GET'
              ? http.Response(
                  '{"items":[{"id":"marie","displayName":"Marie","version":"v1"}]}',
                  200,
                )
              : http.Response('', 404);
        }),
      );
      final item = (await client.get('token-a')).items.single;
      expect(item.version, 'v1');
      expect(
        (await client.remove('token-b', item)).result,
        ConnectionsResult.unavailable,
      );
      expect(requests.last.url.path, '/v1/connections/marie');
      expect(requests.last.url.queryParameters['version'], 'v1');
      expect(requests.last.headers['authorization'], 'Bearer token-b');
    },
  );

  testWidgets('connection removal confirms and reloads with fresh tokens', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com');
    final connections = _Connections();
    await _pumpConnections(tester, auth, connections);
    await tester.tap(find.byKey(const Key('removeConnection-marie')));
    await tester.pumpAndSettle();
    expect(connections.removed, isEmpty);
    expect(find.textContaining('Reservations will remain'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmRemoveConnection')));
    await tester.pumpAndSettle();
    expect(connections.removed.single.version, 'v1');
    expect(connections.tokens, ['token-1', 'token-2', 'token-3']);
    expect(find.text('Connection removed.'), findsOneWidget);
    expect(find.text('You have no connections.'), findsOneWidget);
  });

  testWidgets('offline connection removal is disabled', (tester) async {
    final auth = _Auth(email: 'alex@example.com');
    await _pumpConnections(tester, auth, _Connections(), offline: true);
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('removeConnection-marie')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('a late response from the previous account is ignored', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com');
    final connections = _Connections()
      ..firstGet = Completer<ConnectionsReply>();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authGatewayProvider.overrideWithValue(auth),
          connectionsClientProvider.overrideWithValue(connections),
          offlineStatusProvider.overrideWith(_Online.new),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConnectionsScreen(),
        ),
      ),
    );
    await tester.pump();
    auth.switchUser('other@example.com');
    await tester.pump();
    await tester.pump();
    connections.firstGet!.complete(
      const ConnectionsReply(ConnectionsResult.loaded, [
        ConnectionItem('old', 'Old account', 'v1'),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Old account'), findsNothing);
    expect(find.text('Marie'), findsOneWidget);
  });

  test('decision client sends invitation identity and treats stale responses as unavailable', () async {
    final requests = <http.Request>[];
    final client = ApiInvitationsClient(
      'https://api.example.test',
      MockClient((request) async {
        requests.add(request);
        return http.Response('', requests.length == 1 ? 204 : 404);
      }),
    );
    const invitation = IncomingInvitation(
      'marie@example.com',
      'Marie',
      'invitation-1',
    );
    expect(
      (await client.decide('token-a', invitation, accept: true)).result,
      InvitationResult.accepted,
    );
    expect(
      (await client.decide('token-b', invitation, accept: false)).result,
      InvitationResult.unavailable,
    );
    expect(requests.map((r) => r.url.path), [
      '/v1/invitations/accept',
      '/v1/invitations/decline',
    ]);
    expect(requests.map((r) => r.headers['authorization']), [
      'Bearer token-a',
      'Bearer token-b',
    ]);
    expect(jsonDecode(requests.first.body), {
      'fromEmail': 'marie@example.com',
      'invitationId': 'invitation-1',
    });
  });

  for (final accept in [true, false]) {
    testWidgets(
      'recipient can ${accept ? "accept" : "decline"} and refresh inbox',
      (tester) async {
        final auth = _Auth(email: 'alex@example.com')..verified = true;
        final client = _Invitations(auth);
        await _pump(tester, auth, client);
        final key = Key(
          '${accept ? "accept" : "decline"}Invitation-id-marie@example.com',
        );
        await tester.ensureVisible(find.byKey(key));
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
        expect(client.decisions.single.$1.fromEmail, 'marie@example.com');
        expect(client.decisions.single.$2, accept);
        expect(client.tokens, ['token-1', 'token-2', 'token-3']);
        expect(find.text('marie@example.com'), findsNothing);
        expect(
          find.text(accept ? 'Invitation accepted.' : 'Invitation declined.'),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('offline invitations remain visible but decisions are disabled', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com')..verified = true;
    final client = _Invitations(auth);
    await _pump(tester, auth, client, offline: true);
    expect(find.text('marie@example.com'), findsOneWidget);
    final accept = tester.widget<FilledButton>(
      find.byKey(const Key('acceptInvitation-id-marie@example.com')),
    );
    final decline = tester.widget<OutlinedButton>(
      find.byKey(const Key('declineInvitation-id-marie@example.com')),
    );
    expect(accept.onPressed, isNull);
    expect(decline.onPressed, isNull);
    expect(client.decisions, isEmpty);
  });

  testWidgets(
    'invitation send aborts if connectivity drops during token refresh',
    (tester) async {
      final auth = _Auth(email: 'alex@example.com')..verified = true;
      final client = _Invitations(auth);
      final status = _MutableStatus();
      await _pump(tester, auth, client, status: status);
      await tester.enterText(
        find.byKey(const Key('inviteEmail')),
        'other@example.com',
      );
      auth.tokenGate = Completer<String>();
      await tester.tap(find.byKey(const Key('sendInvitation')));
      await tester.pump();
      status.set(OfflineStatus.offline);
      auth.tokenGate!.complete('token');
      await tester.pumpAndSettle();
      expect(client.sentTo, isNull);
      status.set(OfflineStatus.online);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('sendInvitation')))
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'invitation send aborts if the account changes during token refresh',
    (tester) async {
      final auth = _Auth(email: 'alex@example.com')..verified = true;
      final client = _Invitations(auth);
      await _pump(tester, auth, client);
      await tester.enterText(
        find.byKey(const Key('inviteEmail')),
        'other@example.com',
      );
      final gate = Completer<String>();
      auth.tokenGate = gate;
      await tester.tap(find.byKey(const Key('sendInvitation')));
      await tester.pump();
      auth.tokenGate = null;
      auth.switchUser('new@example.com');
      await tester.pump();
      gate.complete('old-token');
      await tester.pumpAndSettle();
      expect(client.sentTo, isNull);
    },
  );

  testWidgets('stale decision reloads inbox without claiming success', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com')..verified = true;
    final client = _Invitations(auth)
      ..decisionResult = InvitationResult.unavailable;
    await _pump(tester, auth, client);
    final button = find.byKey(
      const Key('acceptInvitation-id-marie@example.com'),
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.text('This invitation is no longer available.'),
      findsOneWidget,
    );
    expect(find.text('Invitation accepted.'), findsNothing);
  });

  test('API client sends the current bearer token and interprets privacy-safe refusals', () async {
    final requests = <http.Request>[];
    final client = ApiInvitationsClient(
      'https://api.example.test',
      MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            '{"items":[{"fromEmail":"marie@example.com","createdAt":"2026-01-01T00:00:00Z"}]}',
            200,
          );
        }
        return http.Response('{"code":"already_connected"}', 409);
      }),
    );
    final loaded = await client.get('current-token');
    final sent = await client.send('current-token', 'alex@example.com');
    expect(loaded.senders, ['marie@example.com']);
    expect(sent.result, InvitationResult.connected);
    expect(
      requests.map((request) => request.headers['authorization']),
      everyElement('Bearer current-token'),
    );
    expect(jsonDecode(requests.last.body), {'email': 'alex@example.com'});
  });

  test('inbox uses current names and falls back for absent names', () async {
    var name = 'Marie';
    final client = ApiInvitationsClient(
      'https://api.example.test',
      MockClient(
        (request) async => http.Response(
          jsonEncode({
            'items': [
              {'fromEmail': 'marie@example.com', 'fromDisplayName': name},
              {'fromEmail': 'unnamed@example.com', 'fromDisplayName': null},
              {'fromEmail': 'legacy@example.com'},
              {'fromEmail': 'blank@example.com', 'fromDisplayName': ' '},
            ],
          }),
          200,
        ),
      ),
    );
    expect((await client.get('token')).senders, [
      'Marie',
      'unnamed@example.com',
      'legacy@example.com',
      'blank@example.com',
    ]);
    name = 'Marie Nouvelle';
    expect((await client.get('token')).senders.first, 'Marie Nouvelle');
  });

  testWidgets('refresh removes senders omitted by the inbox response', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com')..verified = true;
    var beforeRemoval = true;
    final client = ApiInvitationsClient(
      'https://api.example.test',
      MockClient(
        (request) async => http.Response(
          jsonEncode({
            'items': [
              {'fromEmail': 'unnamed@example.com', 'fromDisplayName': null},
              {
                'fromEmail': 'named@example.com',
                'fromDisplayName': 'Named sender',
              },
              if (beforeRemoval) ...[
                {
                  'fromEmail': 'missing@example.com',
                  'fromDisplayName': 'Missing sender',
                },
                {
                  'fromEmail': 'inactive@example.com',
                  'fromDisplayName': 'Inactive sender',
                },
                {
                  'fromEmail': 'deleting@example.com',
                  'fromDisplayName': 'Deleting sender',
                },
              ],
            ],
          }),
          200,
        ),
      ),
    );
    await _pump(tester, auth, client);
    expect(find.text('Missing sender'), findsOneWidget);
    expect(find.text('Inactive sender'), findsOneWidget);
    expect(find.text('Deleting sender'), findsOneWidget);
    beforeRemoval = false;
    await tester.tap(find.byKey(const Key('refreshInvitations')));
    await tester.pumpAndSettle();
    expect(find.text('Missing sender'), findsNothing);
    expect(find.text('Inactive sender'), findsNothing);
    expect(find.text('Deleting sender'), findsNothing);
    expect(find.text('missing@example.com'), findsNothing);
    expect(find.text('inactive@example.com'), findsNothing);
    expect(find.text('deleting@example.com'), findsNothing);
    expect(find.text('unnamed@example.com'), findsOneWidget);
    expect(find.text('Named sender'), findsOneWidget);
  });

  testWidgets('inbox displays names and refreshes changed names', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com')..verified = true;
    final client = _Invitations(auth)
      ..senders = ['Marie', 'unnamed@example.com'];
    await _pump(tester, auth, client);
    expect(find.text('Marie'), findsOneWidget);
    expect(find.text('unnamed@example.com'), findsOneWidget);
    expect(find.text('marie@example.com'), findsNothing);
    client.senders = ['Marie Nouvelle', 'unnamed@example.com'];
    await tester.tap(find.byKey(const Key('refreshInvitations')));
    await tester.pumpAndSettle();
    expect(find.text('Marie'), findsNothing);
    expect(find.text('Marie Nouvelle'), findsOneWidget);
  });

  testWidgets('existing unverified account can verify then see invitations', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com');
    final client = _Invitations(auth);
    await _pump(tester, auth, client);

    expect(
      find.text('Verify your email to send or see invitations.'),
      findsOneWidget,
    );
    expect(find.text('marie@example.com'), findsNothing);
    await tester.tap(find.byKey(const Key('resendInviteVerification')));
    await tester.pump();
    expect(auth.sent, 1);
    expect(find.textContaining('Verification email sent.'), findsOneWidget);
    auth.verified = true;
    await tester.tap(find.byKey(const Key('checkInviteVerification')));
    await tester.pumpAndSettle();
    expect(auth.reloads, 1);
    expect(client.tokens, ['token-1', 'token-2']);
    expect(find.text('marie@example.com'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'an account without an email cannot request a verification email',
    (tester) async {
      final auth = _Auth(email: null);
      await _pump(tester, auth, _Invitations(auth));
      expect(
        find.textContaining('Your account has no email address.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('resendInviteVerification')), findsNothing);
      expect(auth.sent, 0);
    },
  );

  testWidgets(
    'a verified account sends an invitation and sees connected refusal',
    (tester) async {
      final auth = _Auth(email: 'alex@example.com')..verified = true;
      final client = _Invitations(auth)
        ..sendResult = InvitationResult.connected;
      await _pump(tester, auth, client);
      await tester.enterText(
        find.byKey(const Key('inviteEmail')),
        'marie@example.com',
      );
      await tester.tap(find.byKey(const Key('sendInvitation')));
      await tester.pumpAndSettle();
      expect(client.sentTo, 'marie@example.com');
      expect(find.text('You are already connected.'), findsOneWidget);
    },
  );

  testWidgets('failed reload clears previously displayed invitations', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com')..verified = true;
    final client = _Invitations(auth);
    await _pump(tester, auth, client);
    expect(find.text('marie@example.com'), findsOneWidget);
    client.fail = true;
    await tester.tap(find.byKey(const Key('refreshInvitations')));
    await tester.pumpAndSettle();
    expect(find.text('marie@example.com'), findsNothing);
    expect(
      find.text('Could not complete the request. Try again.'),
      findsOneWidget,
    );
  });

  testWidgets('account changes clear invitations and discard old responses', (
    tester,
  ) async {
    final auth = _Auth(email: 'alex@example.com')..verified = true;
    final client = _Invitations(auth);
    await _pump(tester, auth, client);
    expect(find.text('marie@example.com'), findsOneWidget);

    final oldRequest = Completer<InvitationReply>();
    client.delayedNext = oldRequest;
    await tester.tap(find.byKey(const Key('refreshInvitations')));
    await tester.pump();
    client.senders = ['new-sender@example.com'];
    auth.switchUser('other@example.com');
    await tester.pumpAndSettle();
    expect(find.text('marie@example.com'), findsNothing);
    expect(find.text('new-sender@example.com'), findsOneWidget);

    oldRequest.complete(
      const InvitationReply(InvitationResult.loaded, [
        IncomingInvitation('marie@example.com', 'marie@example.com', 'old'),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('marie@example.com'), findsNothing);
    expect(find.text('new-sender@example.com'), findsOneWidget);
  });
}

Future<void> _pumpConnections(
  WidgetTester tester,
  _Auth auth,
  ConnectionsClient client, {
  bool offline = false,
}) async {
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authGatewayProvider.overrideWithValue(auth),
        connectionsClientProvider.overrideWithValue(client),
        offlineStatusProvider.overrideWith(
          offline ? _Offline.new : _Online.new,
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ConnectionsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Connections implements ConnectionsClient {
  final tokens = <String>[];
  final removed = <ConnectionItem>[];
  Completer<ConnectionsReply>? firstGet;
  bool _requested = false;

  @override
  Future<ConnectionsReply> get(String token) {
    tokens.add(token);
    if (!_requested && firstGet != null) {
      _requested = true;
      return firstGet!.future;
    }
    return Future.value(
      ConnectionsReply(
        ConnectionsResult.loaded,
        removed.isEmpty ? [const ConnectionItem('marie', 'Marie', 'v1')] : [],
      ),
    );
  }

  @override
  Future<ConnectionsReply> remove(
    String token,
    ConnectionItem connection,
  ) async {
    tokens.add(token);
    removed.add(connection);
    return const ConnectionsReply(ConnectionsResult.removed);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Auth auth,
  InvitationsClient invitations, {
  bool offline = false,
  _MutableStatus? status,
  PurchaseInvitationsClient? purchases,
}) async {
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authGatewayProvider.overrideWithValue(auth),
        invitationsClientProvider.overrideWithValue(invitations),
        purchaseInvitationsClientProvider.overrideWithValue(
          purchases ?? _Purchases(),
        ),
        offlineStatusProvider.overrideWith(
          status == null
              ? (offline ? _Offline.new : _Online.new)
              : () => status,
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InvitationsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _date = DateTime.utc(2026, 1, 2);

class _Purchases implements PurchaseInvitationsClient {
  final tokens = <String>[];
  Completer<PurchaseInvitationsReply>? firstGet;

  @override
  Future<PurchaseInvitationsReply> get(String token) {
    tokens.add(token);
    if (tokens.length == 1 && firstGet != null) return firstGet!.future;
    return Future.value(
      PurchaseInvitationsReply(PurchaseInvitationsResult.loaded, [
        PurchaseInvitation(
          id: 'p1',
          inviter: 'Marie',
          amount: 200001,
          currency: 'CAD',
          createdAt: _date,
        ),
      ]),
    );
  }
}

class _Online extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.online;
}

class _MutableStatus extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.online;

  void set(OfflineStatus value) => state = value;
}

class _Offline extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.offline;
}

class _Auth implements AuthGateway {
  _Auth({required this.email});
  String? email;
  final _changes = StreamController<SignedInUser?>.broadcast();
  bool verified = false;
  int sent = 0;
  int reloads = 0;
  int issued = 0;
  Completer<String>? tokenGate;

  @override
  Stream<SignedInUser?> signedInUser() async* {
    yield SignedInUser(email: email);
    yield* _changes.stream;
  }

  void switchUser(String? newEmail) {
    email = newEmail;
    _changes.add(SignedInUser(email: newEmail));
  }

  Future<void> dispose() => _changes.close();

  @override
  Future<String> freshIdToken() async =>
      tokenGate?.future ?? 'token-${++issued}';

  @override
  Future<bool> reloadEmailVerified() async {
    reloads++;
    return verified;
  }

  @override
  Future<void> resendVerificationEmail() async => sent++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Invitations implements InvitationsClient {
  _Invitations(this.auth);
  final _Auth auth;
  final tokens = <String>[];
  bool fail = false;
  List<String> senders = ['marie@example.com'];
  Completer<InvitationReply>? delayedNext;
  InvitationResult sendResult = InvitationResult.created;
  String? sentTo;

  @override
  Future<InvitationReply> get(String token) async {
    tokens.add(token);
    if (fail) return const InvitationReply(InvitationResult.failed);
    final delayed = delayedNext;
    if (delayed != null) {
      delayedNext = null;
      return delayed.future;
    }
    return auth.verified
        ? InvitationReply(
            InvitationResult.loaded,
            senders.map((s) => IncomingInvitation(s, s, 'id-$s')).toList(),
          )
        : const InvitationReply(InvitationResult.verifyEmail);
  }

  @override
  Future<InvitationReply> send(String token, String email) async {
    sentTo = email;
    return InvitationReply(sendResult);
  }

  @override
  Future<InvitationReply> decide(
    String token,
    IncomingInvitation invitation, {
    required bool accept,
  }) async {
    tokens.add(token);
    decisions.add((invitation, accept));
    if (decisionResult == null ||
        decisionResult == InvitationResult.accepted ||
        decisionResult == InvitationResult.declined) {
      senders.remove(invitation.displayName);
    }
    return InvitationReply(
      decisionResult ??
          (accept ? InvitationResult.accepted : InvitationResult.declined),
    );
  }

  final decisions = <(IncomingInvitation, bool)>[];
  InvitationResult? decisionResult;
}
