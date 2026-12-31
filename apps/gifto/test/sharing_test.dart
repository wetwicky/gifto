import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/reports/report_button.dart';
import 'package:gifto/reports/report_client.dart';
import 'package:gifto/sharing/reservation_client.dart';
import 'package:gifto/sharing/shared_lists_screen.dart';
import 'package:gifto/sharing/sharing_client.dart';
import 'package:gifto/sharing/sharing_screen.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('report client sends authenticated request and requires 201', () async {
    var status = 201;
    final client = ApiReportClient(
      'https://api.example.test',
      MockClient((request) async {
        expect(request.url.path, '/v1/reports');
        expect(request.headers['authorization'], 'Bearer token');
        expect(jsonDecode(request.body), {
          'targetKind': 'list',
          'targetId': 'list',
          'reason': 'Concern',
        });
        return http.Response('', status);
      }),
    );
    expect(
      await client.submit('token', 'list', 'list', 'Concern'),
      ReportResult.created,
    );
    status = 500;
    expect(
      await client.submit('token', 'list', 'list', 'Concern'),
      ReportResult.failed,
    );
    status = 401;
    expect(
      await client.submit('token', 'list', 'list', 'Concern'),
      ReportResult.unauthorized,
    );
  });

  testWidgets('report validates reason and acknowledges only stored reports', (
    tester,
  ) async {
    final reports = _Reports()..result = ReportResult.failed;
    await _pump(
      tester,
      const Scaffold(
        body: ReportButton(
          targetKind: 'list',
          targetId: 'list',
          label: 'Report list',
        ),
      ),
      _Sharing(),
      _Auth(),
      reports: reports,
    );
    await tester.tap(find.text('Report list'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submitReport')))
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('reportReason')), '   ');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submitReport')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const Key('reportReason')),
      '  Concern  ',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('submitReport')));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not send this report. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Report received for review. Thank you.'), findsNothing);
    expect(reports.reason, 'Concern');
    reports.result = ReportResult.created;
    await tester.tap(find.byKey(const Key('submitReport')));
    await tester.pumpAndSettle();
    expect(find.text('Report received for review. Thank you.'), findsOneWidget);
    expect(reports.calls, 2);
  });

  testWidgets(
    'offline disables reporting and a changed session ignores late success',
    (tester) async {
      final reports = _Reports()..pending = Completer<ReportResult>();
      final auth = _Auth();
      await _pump(
        tester,
        const Scaffold(
          body: ReportButton(
            targetKind: 'list',
            targetId: 'list',
            label: 'Report list',
          ),
        ),
        _Sharing(),
        auth,
        reports: reports,
      );
      await tester.tap(find.text('Report list'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reportReason')), 'Concern');
      await tester.pump();
      await tester.tap(find.byKey(const Key('submitReport')));
      await tester.pump();
      expect(reports.calls, 1);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('submitReport')))
            .onPressed,
        isNull,
      );
      auth.switchUser();
      await tester.pumpAndSettle();
      reports.pending!.complete(ReportResult.created);
      await tester.pumpAndSettle();
      expect(
        find.text('Your session changed. Close this dialog and try again.'),
        findsOneWidget,
      );
      expect(find.text('Report received for review. Thank you.'), findsNothing);
    },
  );

  testWidgets('French report action is disabled offline on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(
      tester,
      const Scaffold(
        body: ReportButton(
          targetKind: 'list',
          targetId: 'list',
          label: 'Signaler la liste',
        ),
      ),
      _Sharing(),
      _Auth(),
      locale: 'fr',
      offline: true,
    );
    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNull,
    );
  });

  testWidgets(
    'French report dialog remains usable offline on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pump(
        tester,
        const Scaffold(
          body: ReportButton(
            targetKind: 'list',
            targetId: 'list',
            label: 'Signaler la liste',
          ),
        ),
        _Sharing(),
        _Auth(),
        locale: 'fr',
        textScale: 1.3,
        reports: _Reports(),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ReportButton)),
      );
      await tester.tap(find.text('Signaler la liste'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('reportReason')),
        'Contenu abusif',
      );
      await tester.pump();
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        false,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Connecte-toi à Internet pour envoyer un signalement.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('submitReport')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'reservation status client decodes the authenticated recipient view',
    () async {
      final client = ApiReservationClient(
        'https://api.example.test',
        MockClient((request) async {
          expect(request.url.path, '/v1/lists/list/reservations');
          expect(request.headers['authorization'], 'Bearer token');
          return http.Response(
            jsonEncode({
              'items': [
                {'wishId': 'wish', 'displayName': 'Alex', 'isMine': false},
              ],
            }),
            200,
          );
        }),
      );
      final reply = await client.list('token', 'list');
      expect(reply.result, ReservationResult.loaded);
      expect(reply.items.single.wishId, 'wish');
      expect(reply.items.single.displayName, 'Alex');
      expect(reply.items.single.isMine, isFalse);
    },
  );

  test('reservation client sends authenticated generated request', () async {
    final requests = <http.Request>[];
    var status = 201;
    final client = ApiReservationClient(
      'https://api.example.test',
      MockClient((request) async {
        requests.add(request);
        return http.Response('', status);
      }),
    );
    expect(
      await client.reserve('token', 'list', 'wish'),
      ReservationResult.created,
    );
    expect(requests.single.url.path, '/v1/lists/list/wishes/wish/reservation');
    expect(requests.single.headers['authorization'], 'Bearer token');
    status = 409;
    expect(
      await client.reserve('token', 'list', 'wish'),
      ReservationResult.conflict,
    );
    status = 500;
    expect(
      await client.reserve('token', 'list', 'wish'),
      ReservationResult.failed,
    );
  });

  testWidgets('reservation is online only and reports confirmed success', (
    tester,
  ) async {
    final reservations = _Reservations();
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: _Wishes(),
      reservations: reservations,
    );
    final button = find.byKey(const Key('reserve:wish'));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.text('Choose what the list owner can see about your reservation.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('confirmReservation')));
    await tester.pumpAndSettle();
    expect(reservations.calls, 1);
    expect(find.text('Reserved by you'), findsOneWidget);
    expect(find.text('Refresh to manage this reservation.'), findsOneWidget);
    expect(find.byKey(const Key('cancel:wish')), findsNothing);
    expect(find.text('Wish reserved.'), findsOneWidget);
    expect(button, findsNothing);
  });

  testWidgets(
    'reserver chooses visibility when creating and changing a reservation',
    (tester) async {
      final reservations = _Reservations();
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        _Auth(),
        wishes: _Wishes(),
        reservations: reservations,
      );
      await tester.tap(find.byKey(const Key('reserve:wish')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reserved, with my name'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('confirmReservation')));
      await tester.pumpAndSettle();
      expect(reservations.createdVisibility, 'full');
      reservations.items = [
        const SharedReservation('wish', null, true, 'version', 'full'),
      ];
      await tester.tap(find.byTooltip('Try again'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('visibility:wish')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reserved, without my name'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('confirmVisibility')));
      await tester.pumpAndSettle();
      expect(reservations.changedVisibility, 'anonymous');
    },
  );

  testWidgets('reserver can change visibility after access is revoked', (
    tester,
  ) async {
    final reservations = _Reservations()
      ..own = [
        OwnReservation(
          'revoked',
          'wish',
          DateTime.utc(2026),
          'version',
          'full',
        ),
      ];
    final sharing = _Sharing()..lists = [];
    await _pump(
      tester,
      const SharedListsScreen(),
      sharing,
      _Auth(),
      reservations: reservations,
    );
    await tester.ensureVisible(find.byKey(const Key('visibility:wish')));
    await tester.tap(find.byKey(const Key('visibility:wish')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nothing'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirmVisibility')));
    await tester.pumpAndSettle();
    expect(reservations.changedVisibility, 'nothing');
    expect(find.text('List no longer available'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('purchase:wish')))
          .onPressed,
      isNotNull,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SharedListsScreen)),
    );
    (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
      false,
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('purchase:wish')))
          .onPressed,
      isNull,
    );
    (container.read(offlineStatusProvider.notifier) as _Online).setOnline(true);
    await tester.pumpAndSettle();
  });

  testWidgets('visibility choices fit a narrow French screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: _Wishes(),
      locale: 'fr',
      textScale: 1.3,
    );
    await tester.tap(find.byKey(const Key('reserve:wish')));
    await tester.pumpAndSettle();
    expect(find.text('Réservé, sans mon nom'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reserver can cancel while viewing a shared wish', (
    tester,
  ) async {
    final reservations = _Reservations()
      ..items = [const SharedReservation('wish', null, true, 'version')];
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: _Wishes(),
      reservations: reservations,
    );
    await tester.tap(find.byKey(const Key('cancel:wish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmCancelReservation')));
    await tester.pumpAndSettle();
    expect(reservations.cancelCalls, 1);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Reservation cancelled.'), findsOneWidget);
  });

  testWidgets(
    'revoked list reservations can be cancelled without revealing content',
    (tester) async {
      final reservations = _Reservations()
        ..own = [
          OwnReservation(
            'revoked',
            'wish',
            DateTime.utc(2026, 12, 1),
            'version',
          ),
        ];
      await _pump(
        tester,
        const SharedListsScreen(),
        _Sharing(),
        _Auth(),
        reservations: reservations,
      );
      expect(find.text('List no longer available'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('cancel:wish')));
      await tester.tap(find.byKey(const Key('cancel:wish')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmCancelReservation')));
      await tester.pumpAndSettle();
      expect(reservations.cancelCalls, 1);
      expect(find.byKey(const Key('cancel:wish')), findsNothing);
    },
  );

  testWidgets('unverified email does not prevent cancelling my reservation', (
    tester,
  ) async {
    final reservations = _Reservations()
      ..own = [
        OwnReservation('revoked', 'wish', DateTime.utc(2026, 12, 1), 'version'),
      ];
    final sharing = _Sharing()..listResult = SharingResult.verifyEmail;
    await _pump(
      tester,
      const SharedListsScreen(),
      sharing,
      _Auth(),
      reservations: reservations,
    );
    await tester.ensureVisible(find.byKey(const Key('cancel:wish')));
    await tester.tap(find.byKey(const Key('cancel:wish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmCancelReservation')));
    await tester.pumpAndSettle();
    expect(reservations.cancelCalls, 1);
  });

  test(
    'own reservation client uses authenticated discovery and cancellation',
    () async {
      final requests = <http.Request>[];
      final client = ApiReservationClient(
        'https://api.example.com',
        MockClient((request) async {
          requests.add(request);
          if (request.method == 'GET') {
            return http.Response(
              '{"items":[{"listId":"list","wishId":"wish","createdAt":"2026-12-01T00:00:00Z","token":"version"}]}',
              200,
            );
          }
          return http.Response('', 204);
        }),
      );
      final reply = await client.mine('token');
      expect(reply.items.single.wishId, 'wish');
      expect(
        await client.cancel('token', 'list', 'wish', 'version'),
        ReservationResult.cancelled,
      );
      expect(requests.map((r) => r.url.path), [
        '/v1/my-reservations',
        '/v1/lists/list/wishes/wish/reservation',
      ]);
      expect(requests.map((r) => r.method), ['GET', 'DELETE']);
      expect(requests.last.url.queryParameters['token'], 'version');
      expect(
        requests.every((r) => r.headers['authorization'] == 'Bearer token'),
        isTrue,
      );
    },
  );

  testWidgets('offline reservation cannot be cancelled', (tester) async {
    final reservations = _Reservations()
      ..items = [const SharedReservation('wish', null, true, 'version')];
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: _Wishes(),
      reservations: reservations,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SharedListsScreen)),
    );
    (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
      false,
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextButton>(find.byKey(const Key('cancel:wish'))).onPressed,
      isNull,
    );
    expect(reservations.cancelCalls, 0);
  });

  testWidgets('offline shared wishes cannot be reserved', (tester) async {
    final reservations = _Reservations();
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: _Wishes(),
      reservations: reservations,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SharedListsScreen)),
    );
    (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
      false,
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('reserve:wish')))
          .onPressed,
      isNull,
    );
    expect(reservations.calls, 0);
  });

  testWidgets(
    'shared wish shows who reserved it and refreshes after reconnect',
    (tester) async {
      final reservations = _Reservations()
        ..items = [const SharedReservation('wish', 'Alex', false)];
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        _Auth(),
        wishes: _Wishes(),
        reservations: reservations,
      );
      expect(find.text('Reserved by Alex'), findsOneWidget);
      expect(find.byKey(const Key('reserve:wish')), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SharedListsScreen)),
      );
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Reserved by Alex'), findsOneWidget);
      reservations.items = [];
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        true,
      );
      await tester.pumpAndSettle();
      expect(find.text('Available'), findsOneWidget);
      expect(find.byKey(const Key('reserve:wish')), findsOneWidget);
    },
  );

  testWidgets('reservation status failure never labels wishes available', (
    tester,
  ) async {
    final reservations = _Reservations()..listResult = ReservationResult.failed;
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: _Wishes(),
      reservations: reservations,
    );
    expect(find.text('Available'), findsNothing);
    expect(find.byKey(const Key('reserve:wish')), findsNothing);
  });

  testWidgets('conflicts never claim reservation success', (tester) async {
    final reservations = _Reservations()..result = ReservationResult.conflict;
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: _Wishes(),
      reservations: reservations,
    );
    await tester.tap(find.byKey(const Key('reserve:wish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmReservation')));
    await tester.pumpAndSettle();
    expect(find.text('Reserved by you'), findsNothing);
    expect(
      find.textContaining('the wish may already be reserved'),
      findsOneWidget,
    );
  });

  testWidgets('late reservation response is ignored after account switch', (
    tester,
  ) async {
    final auth = _Auth();
    final reservations = _Reservations()
      ..pending = Completer<ReservationResult>();
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      auth,
      wishes: _Wishes(),
      reservations: reservations,
    );
    await tester.tap(find.byKey(const Key('reserve:wish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmReservation')));
    await tester.pump();
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('reserve:wish')))
          .onPressed,
      isNull,
    );
    auth.switchUser();
    await tester.pumpAndSettle();
    reservations.pending!.complete(ReservationResult.created);
    await tester.pumpAndSettle();
    expect(find.text('Reserved by you'), findsNothing);
    expect(
      find.text('Wish reserved. The list owner cannot see your reservation.'),
      findsNothing,
    );
  });

  test(
    'client uses generated routes, fresh bearer and conditional share/revoke',
    () async {
      final requests = <http.Request>[];
      final client = ApiSharingClient(
        'https://api.example.test/',
        MockClient((request) async {
          requests.add(request);
          if (request.method != 'GET') return http.Response('', 204);
          if (request.url.path == '/v1/shared-lists') {
            return http.Response(
              jsonEncode({
                'items': [
                  {'id': 'list', 'name': 'Noël', 'ownerDisplayName': 'Marie'},
                  {
                    'id': 'other-list',
                    'name': 'Noël',
                    'ownerDisplayName': 'Alex',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'etag': '"v1"',
              'items': [
                {'id': 'marie', 'displayName': 'Marie', 'shared': true},
              ],
            }),
            200,
          );
        }),
      );
      final settings = await client.settings('one', 'list');
      expect(settings.etag, '"v1"');
      expect(settings.targets.single.shared, isTrue);
      expect(settings.targets.single.displayName, 'Marie');
      final shared = (await client.sharedLists('two')).lists;
      expect(shared.map((list) => list.name), ['Noël', 'Noël']);
      expect(shared.map((list) => list.ownerDisplayName), ['Marie', 'Alex']);
      expect(
        (await client.change(
          'three',
          'list',
          'marie',
          '"v1"',
          share: true,
        )).result,
        SharingResult.changed,
      );
      expect(
        (await client.change(
          'four',
          'list',
          'marie',
          '"v2"',
          share: false,
        )).result,
        SharingResult.changed,
      );
      expect(requests.map((r) => r.url.path), [
        '/v1/lists/list/sharing',
        '/v1/shared-lists',
        '/v1/lists/list/sharing/marie',
        '/v1/lists/list/sharing/marie',
      ]);
      expect(requests.map((r) => r.headers['authorization']), [
        'Bearer one',
        'Bearer two',
        'Bearer three',
        'Bearer four',
      ]);
      expect(requests.map((r) => r.method), ['GET', 'GET', 'PUT', 'DELETE']);
      expect(
        requests[2].headers['If-Match'] ?? requests[2].headers['if-match'],
        '"v1"',
      );
      expect(
        requests[3].headers['If-Match'] ?? requests[3].headers['if-match'],
        '"v2"',
      );
    },
  );

  for (final name in <String?>['Marie', null]) {
    test(
      'generated recipient model preserves nullable attribution $name without changing owner model',
      () {
        final payload = <String, dynamic>{
          'id': 'list',
          'name': 'Noël',
          'createdAt': '2026-12-25T12:00:00Z',
          'updatedAt': '2026-12-25T12:00:00Z',
          'etag': '"v1"',
          'ownerDisplayName': name,
        };
        final shared = generated.SharedListCollection.fromJson({
          'items': [payload],
        })!;
        expect(shared.items.single.ownerDisplayName, name);
        expect(shared.items.single.toJson()['ownerDisplayName'], name);
        expect(shared.items.single.toJson().keys, isNot(contains('ownerId')));
        final owned = generated.ListSummary.fromJson(
          {...payload}..remove('ownerDisplayName'),
        )!;
        expect(owned.toJson().keys, isNot(contains('ownerDisplayName')));
      },
    );
  }

  for (final locale in ['en', 'fr']) {
    testWidgets(
      'same-named shared lists show their owners and localized unnamed fallback in $locale',
      (tester) async {
        final sharing = _Sharing()
          ..lists = const [
            SharedWishlist('marie-list', 'Noël', ownerDisplayName: 'Marie'),
            SharedWishlist('alex-list', 'Noël', ownerDisplayName: 'Alex'),
            SharedWishlist('unnamed-list', 'Noël'),
            SharedWishlist('blank-list', 'Noël', ownerDisplayName: '   '),
          ];
        final wishes = _Wishes();
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const SharedListsScreen()),
            GoRoute(
              path: '/shared-lists/:listId',
              builder: (_, state) =>
                  SharedListsScreen(listId: state.pathParameters['listId']),
            ),
          ],
        );
        addTearDown(router.dispose);
        await _pump(
          tester,
          const SizedBox.shrink(),
          sharing,
          _Auth(),
          wishes: wishes,
          router: router,
          locale: locale,
        );
        expect(find.text('Noël'), findsNWidgets(4));
        expect(
          find.text(locale == 'en' ? 'Shared by Marie' : 'Partagée par Marie'),
          findsOneWidget,
        );
        expect(
          find.text(locale == 'en' ? 'Shared by Alex' : 'Partagée par Alex'),
          findsOneWidget,
        );
        expect(
          find.text(
            locale == 'en'
                ? 'Shared by a connection without a display name'
                : 'Partagée par une relation sans nom d’affichage',
          ),
          findsNWidgets(2),
        );
        expect(find.text('Secret'), findsNothing);
        expect(find.text('marie-list'), findsNothing);
        await tester.tap(find.byKey(const Key('shared:marie-list')));
        await tester.pumpAndSettle();
        expect(wishes.listIds.single, 'marie-list');
        expect(find.text('Livre'), findsOneWidget);
        expect(find.text('Édition française, grand format.'), findsOneWidget);
        expect(find.text('https://example.com/livre'), findsOneWidget);
      },
    );
  }

  for (final refusal in [
    (401, '', SharingResult.unauthorized),
    (403, '{"code":"email_unverified"}', SharingResult.verifyEmail),
    (403, '{"code":"onboarding_required"}', SharingResult.onboarding),
    (404, '', SharingResult.gone),
    (409, '{"code":"not_a_connection"}', SharingResult.notConnected),
    (412, '', SharingResult.conflict),
    (428, '', SharingResult.conflict),
    (500, 'unexpected', SharingResult.failed),
  ]) {
    test('client handles ${refusal.$1} without guessing success', () async {
      final client = ApiSharingClient(
        'https://api.example.test',
        MockClient((_) async => http.Response(refusal.$2, refusal.$1)),
      );
      expect((await client.settings('token', 'list')).result, refusal.$3);
      expect(
        (await client.change(
          'token',
          'list',
          'marie',
          '"v1"',
          share: true,
        )).result,
        refusal.$3,
      );
    });
  }

  for (final locale in ['en', 'fr']) {
    testWidgets(
      'owner selects Marie only and revokes in $locale with accessible switches',
      (tester) async {
        final sharing = _Sharing();
        final auth = _Auth();
        await _pump(
          tester,
          const SharingScreen(listId: 'list'),
          sharing,
          auth,
          locale: locale,
        );
        var switches = tester
            .widgetList<SwitchListTile>(find.byType(SwitchListTile))
            .toList();
        expect(switches.map((s) => s.value), [false, false]);
        final semantics = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
        await tester.tap(find.byKey(const Key('share:marie')));
        await tester.pumpAndSettle();
        switches = tester
            .widgetList<SwitchListTile>(find.byType(SwitchListTile))
            .toList();
        expect(switches.map((s) => s.value), [true, false]);
        expect(sharing.changes.single, ('marie', true, '"v1"'));
        expect(
          find.text(locale == 'en' ? 'List shared.' : 'Liste partagée.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('share:marie')));
        await tester.pumpAndSettle();
        expect(sharing.changes.last, ('marie', false, '"v2"'));
        expect(
          find.text(locale == 'en' ? 'Access revoked.' : 'Accès révoqué.'),
          findsOneWidget,
        );
        expect(auth.tokens, [
          'token-1',
          'token-2',
          'token-3',
          'token-4',
          'token-5',
        ]);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('offline sharing is read only and performs no calls', (
    tester,
  ) async {
    final sharing = _Sharing();
    await _pump(
      tester,
      const SharingScreen(listId: 'list'),
      sharing,
      _Auth(),
      offline: true,
    );
    expect(find.text('Offline: sharing cannot be changed.'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(sharing.loads, 0);
    expect(sharing.changes, isEmpty);
  });

  testWidgets('going offline while fetching a token aborts sharing', (
    tester,
  ) async {
    final sharing = _Sharing();
    final auth = _Auth();
    await _pump(tester, const SharingScreen(listId: 'list'), sharing, auth);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SharingScreen)),
    );
    auth.tokenGate = Completer<String>();
    await tester.tap(find.byKey(const Key('share:marie')));
    await tester.pump();
    (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
      false,
    );
    auth.tokenGate!.complete('token');
    await tester.pump();
    expect(sharing.changes, isEmpty);
    expect(find.text('List shared.'), findsNothing);
  });

  testWidgets('conflict reloads settings without claiming success', (
    tester,
  ) async {
    final sharing = _Sharing()..changeResult = SharingResult.conflict;
    await _pump(tester, const SharingScreen(listId: 'list'), sharing, _Auth());
    await tester.tap(find.byKey(const Key('share:marie')));
    await tester.pumpAndSettle();
    expect(find.text('List shared.'), findsNothing);
    expect(find.textContaining('Sharing changed elsewhere.'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('share:marie'))).value,
      isFalse,
    );
    expect(sharing.loads, 2);
  });

  testWidgets(
    'in-flight change disables all switches and does not queue duplicates',
    (tester) async {
      final sharing = _Sharing()..pendingChange = Completer<SharingReply>();
      await _pump(
        tester,
        const SharingScreen(listId: 'list'),
        sharing,
        _Auth(),
      );
      await tester.tap(find.byKey(const Key('share:marie')));
      await tester.pump();
      expect(
        tester
            .widgetList<SwitchListTile>(find.byType(SwitchListTile))
            .every((s) => s.onChanged == null),
        isTrue,
      );
      expect(sharing.changes.length, 1);
      sharing.pendingChange!.complete(const SharingReply(SharingResult.failed));
      await tester.pumpAndSettle();
      expect(find.text('List shared.'), findsNothing);
      expect(
        find.text('Could not load or change sharing. Try again.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'recipient discovers only granted list and opens names notes and links read only',
    (tester) async {
      final sharing = _Sharing();
      final wishes = _Wishes();
      final opened = <Uri>[];
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SharedListsScreen()),
          GoRoute(
            path: '/shared-lists/:listId',
            builder: (_, state) =>
                SharedListsScreen(listId: state.pathParameters['listId']),
          ),
        ],
      );
      addTearDown(router.dispose);
      await _pump(
        tester,
        const SizedBox.shrink(),
        sharing,
        _Auth(),
        wishes: wishes,
        router: router,
        opened: opened,
      );
      expect(find.text('Noël'), findsOneWidget);
      expect(find.text('Secret'), findsNothing);
      await tester.tap(find.byKey(const Key('shared:list')));
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsOneWidget);
      expect(find.text('Édition française, grand format.'), findsOneWidget);
      expect(find.text('https://example.com/livre'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      await tester.tap(find.text('https://example.com/livre'));
      await tester.pumpAndSettle();
      expect(opened.single.toString(), 'https://example.com/livre');
      wishes.outcome = const ListDetailNotFound();
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsNothing);
      expect(find.text('Édition française, grand format.'), findsNothing);
      expect(
        find.text('This list is no longer available to you.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'recipient reads loaded wishes offline and reconnect rechecks revocation',
    (tester) async {
      final wishes = _Wishes();
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        _Auth(),
        wishes: wishes,
      );
      expect(find.text('Livre'), findsOneWidget);
      final element = tester.element(find.byType(SharedListsScreen));
      final container = ProviderScope.containerOf(element);
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsOneWidget);
      expect(find.text('Édition française, grand format.'), findsOneWidget);
      expect(find.text('https://example.com/livre'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'https://example.com/livre'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.refresh))
            .onPressed,
        isNull,
      );
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(wishes.reads, 1);
      expect(
        find.text(
          'Offline: already-loaded shared wishes are read-only. Reconnect to check access.',
        ),
        findsOneWidget,
      );
      wishes.outcome = const ListDetailNotFound();
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        true,
      );
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsNothing);
      expect(
        find.text('This list is no longer available to you.'),
        findsOneWidget,
      );
      expect(wishes.reads, 2);
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsNothing);
    },
  );

  testWidgets(
    'offline background and resume retain loaded wishes without API reads',
    (tester) async {
      final wishes = _Wishes();
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        _Auth(),
        wishes: wishes,
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SharedListsScreen)),
      );
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        false,
      );
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsOneWidget);
      expect(wishes.reads, 1);
    },
  );

  testWidgets(
    'network loss during refresh preserves last success not late denied response',
    (tester) async {
      final wishes = _Wishes();
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        _Auth(),
        wishes: wishes,
      );
      final pending = Completer<ListDetailLoadOutcome>();
      wishes.pending = pending;
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();
      expect(find.text('Livre'), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SharedListsScreen)),
      );
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsOneWidget);
      pending.complete(const ListDetailNotFound());
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsOneWidget);
      wishes.pending = null;
      wishes.outcome = const ListDetailNotFound();
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        true,
      );
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsNothing);
      expect(wishes.reads, 3);
    },
  );

  for (final signedOut in [false, true]) {
    testWidgets(
      'offline ${signedOut ? "sign-out" : "account switch"} clears retained recipient content',
      (tester) async {
        final wishes = _Wishes();
        final auth = _Auth();
        await _pump(
          tester,
          const SharedListsScreen(listId: 'list'),
          _Sharing(),
          auth,
          wishes: wishes,
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SharedListsScreen)),
        );
        (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
          false,
        );
        await tester.pumpAndSettle();
        expect(find.text('Livre'), findsOneWidget);
        if (signedOut) {
          auth.clearUser();
        } else {
          auth.switchUser();
        }
        await tester.pumpAndSettle();
        expect(find.text('Livre'), findsNothing);
        expect(find.text('Édition française, grand format.'), findsNothing);
        expect(wishes.reads, 1);
      },
    );
  }

  testWidgets(
    'late recipient response cannot restore content after going offline',
    (tester) async {
      final wishes = _Wishes()..pending = Completer<ListDetailLoadOutcome>();
      final reservations = _Reservations();
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        _Auth(),
        wishes: wishes,
        reservations: reservations,
        settle: false,
      );
      await tester.pump();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SharedListsScreen)),
      );
      (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
        false,
      );
      await tester.pump();
      wishes.pending!.complete(ListDetailLoaded(_detail));
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsNothing);
      expect(reservations.listCalls, 0);
    },
  );

  testWidgets('recipient failed refresh clears formerly visible content', (
    tester,
  ) async {
    final wishes = _Wishes();
    await _pump(
      tester,
      const SharedListsScreen(listId: 'list'),
      _Sharing(),
      _Auth(),
      wishes: wishes,
    );
    wishes.outcome = const ListDetailFailed();
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('Livre'), findsNothing);
    expect(
      find.text('Could not load or change sharing. Try again.'),
      findsOneWidget,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SharedListsScreen)),
    );
    (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
      false,
    );
    await tester.pumpAndSettle();
    expect(find.text('Livre'), findsOneWidget);
    expect(find.text('Édition française, grand format.'), findsOneWidget);
  });

  testWidgets(
    'account change clears shared wishes and discards former account response',
    (tester) async {
      final wishes = _Wishes();
      final auth = _Auth();
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        auth,
        wishes: wishes,
      );
      expect(find.text('Livre'), findsOneWidget);
      final old = Completer<ListDetailLoadOutcome>();
      wishes.pending = old;
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();
      wishes.pending = null;
      wishes.outcome = const ListDetailNotFound();
      auth.switchUser();
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsNothing);
      old.complete(ListDetailLoaded(_detail));
      await tester.pumpAndSettle();
      expect(find.text('Livre'), findsNothing);
      expect(
        find.text('This list is no longer available to you.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'French sharing supports expanded text and RTL without overflow',
    (tester) async {
      await _pump(
        tester,
        const Directionality(
          textDirection: TextDirection.rtl,
          child: SharingScreen(listId: 'list'),
        ),
        _Sharing(),
        _Auth(),
        locale: 'fr',
        textScale: 2,
      );
      expect(find.text('Marie'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'revoked reservations fit narrow screens with expanded French text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final reservations = _Reservations()
        ..own = [
          OwnReservation(
            'revoked',
            '550e8400-e29b-41d4-a716-446655440000',
            DateTime.utc(2026, 12, 1),
            'version',
          ),
        ];
      await _pump(
        tester,
        const SharedListsScreen(),
        _Sharing(),
        _Auth(),
        reservations: reservations,
        locale: 'fr',
        textScale: 2,
      );
      await tester.ensureVisible(
        find.byKey(const Key('cancel:550e8400-e29b-41d4-a716-446655440000')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  for (final signedOut in [false, true]) {
    testWidgets(
      'session refresh loading clears A before ${signedOut ? "sign-out" : "B"} and discards late A response',
      (tester) async {
        final wishes = _Wishes();
        final auth = _Auth();
        await _pump(
          tester,
          const SharedListsScreen(listId: 'list'),
          _Sharing(),
          auth,
          wishes: wishes,
        );
        expect(find.text('Livre'), findsOneWidget);
        final old = Completer<ListDetailLoadOutcome>();
        wishes.pending = old;
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pump();
        final nextUser = Completer<SignedInUser?>();
        auth.nextInitial = nextUser;
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SharedListsScreen)),
        );
        container.invalidate(signedInUserProvider);
        await tester.pump();
        expect(container.read(signedInUserProvider).isLoading, isTrue);
        expect(find.text('Livre'), findsNothing);
        expect(find.text('Noël'), findsNothing);
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pump();
        expect(wishes.reads, 2);
        expect(auth.tokens.length, 2);
        // Offline cannot restore A's snapshot while identity is indeterminate.
        (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
          false,
        );
        await tester.pumpAndSettle();
        expect(find.text('Livre'), findsNothing);
        (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
          true,
        );
        await tester.pumpAndSettle();
        expect(wishes.reads, 2);
        wishes.pending = null;
        wishes.outcome = const ListDetailNotFound();
        nextUser.complete(
          signedOut ? null : const SignedInUser(email: 'new@example.com'),
        );
        await tester.pumpAndSettle();
        expect(wishes.reads, signedOut ? 2 : 3);
        old.complete(ListDetailLoaded(_detail));
        await tester.pumpAndSettle();
        expect(find.text('Livre'), findsNothing);
        expect(find.text('Édition française, grand format.'), findsNothing);
        expect(find.text('Noël'), findsNothing);
        (container.read(offlineStatusProvider.notifier) as _Online).setOnline(
          false,
        );
        await tester.pumpAndSettle();
        expect(find.text('Livre'), findsNothing);
      },
    );
  }

  testWidgets(
    'initial indeterminate session does not load shared data until stable',
    (tester) async {
      final wishes = _Wishes();
      final auth = _Auth()..nextInitial = Completer<SignedInUser?>();
      await _pump(
        tester,
        const SharedListsScreen(listId: 'list'),
        _Sharing(),
        auth,
        wishes: wishes,
      );
      expect(wishes.reads, 0);
      expect(auth.tokens, isEmpty);
      auth.nextInitial!.complete(
        const SignedInUser(email: 'viewer@example.com'),
      );
      await tester.pumpAndSettle();
      expect(wishes.reads, 1);
      expect(find.text('Livre'), findsOneWidget);
    },
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  _Sharing sharing,
  _Auth auth, {
  String locale = 'en',
  bool offline = false,
  _Wishes? wishes,
  _Reservations? reservations,
  _Reports? reports,
  GoRouter? router,
  List<Uri>? opened,
  bool settle = true,
  double textScale = 1,
}) async {
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authGatewayProvider.overrideWithValue(auth),
        sharingClientProvider.overrideWithValue(sharing),
        if (reports != null) reportClientProvider.overrideWithValue(reports),
        if (wishes != null) wishesClientProvider.overrideWithValue(wishes),
        reservationClientProvider.overrideWithValue(
          reservations ?? _Reservations(),
        ),
        offlineStatusProvider.overrideWith(
          offline ? _Offline.new : _Online.new,
        ),
        openLinkProvider.overrideWithValue((uri) async {
          opened?.add(uri);
          return true;
        }),
      ],
      child: router == null
          ? MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: screen,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
            )
          : MaterialApp.router(
              locale: Locale(locale),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

class _Online extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.online;
  void setOnline(bool online) =>
      state = online ? OfflineStatus.online : OfflineStatus.offline;
}

class _Reports implements ReportClient {
  ReportResult result = ReportResult.created;
  Completer<ReportResult>? pending;
  int calls = 0;
  String? reason;
  @override
  Future<ReportResult> submit(
    String token,
    String targetKind,
    String targetId,
    String reason,
  ) async {
    calls++;
    this.reason = reason;
    if (pending != null) return pending!.future;
    return result;
  }
}

class _Reservations implements ReservationClient {
  int calls = 0;
  int listCalls = 0;
  ReservationResult listResult = ReservationResult.loaded;
  List<SharedReservation> items = [];
  ReservationResult result = ReservationResult.created;
  Completer<ReservationResult>? pending;
  List<OwnReservation> own = [];
  int cancelCalls = 0;
  String? createdVisibility;
  String? changedVisibility;
  @override
  Future<ReservationListReply> ownerList(String token, String listId) async =>
      ReservationListReply(ReservationResult.loaded, items);
  @override
  Future<ReservationResult> setVisibility(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String visibility,
  ) async {
    changedVisibility = visibility;
    return ReservationResult.updated;
  }

  @override
  Future<OwnReservationReply> mine(String token) async =>
      OwnReservationReply(ReservationResult.loaded, own);

  @override
  Future<ReservationResult> cancel(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  ) async {
    cancelCalls++;
    own.removeWhere((r) => r.listId == listId && r.wishId == wishId);
    return ReservationResult.cancelled;
  }

  @override
  Future<ReservationListReply> list(String token, String listId) async {
    listCalls++;
    return ReservationListReply(listResult, items);
  }

  @override
  Future<ReservationResult> reserve(
    String token,
    String listId,
    String wishId, {
    String visibility = 'nothing',
  }) async {
    calls++;
    createdVisibility = visibility;
    return pending?.future ?? result;
  }
}

class _Offline extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.offline;
}

class _Auth implements AuthGateway {
  final tokens = <String>[];
  final _changes = StreamController<SignedInUser?>.broadcast();
  Completer<SignedInUser?>? nextInitial;
  Completer<String>? tokenGate;
  @override
  Stream<SignedInUser?> signedInUser() async* {
    yield nextInitial == null
        ? const SignedInUser(email: 'viewer@example.com')
        : await nextInitial!.future;
    yield* _changes.stream;
  }

  void switchUser() =>
      _changes.add(const SignedInUser(email: 'new@example.com'));
  void clearUser() => _changes.add(null);
  Future<void> dispose() => _changes.close();
  @override
  Future<String> freshIdToken() async {
    final token = 'token-${tokens.length + 1}';
    tokens.add(token);
    final gate = tokenGate;
    return gate == null ? token : await gate.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sharing implements SharingClient {
  bool shared = false;
  int loads = 0;
  int version = 1;
  List<SharedWishlist> lists = const [SharedWishlist('list', 'Noël')];
  final changes = <(String, bool, String)>[];
  SharingResult changeResult = SharingResult.changed;
  SharingResult listResult = SharingResult.loaded;
  Completer<SharingReply>? pendingChange;
  @override
  Future<SharingReply> settings(String token, String listId) async {
    loads++;
    return SharingReply(
      SharingResult.loaded,
      etag: '"v$version"',
      targets: [
        ShareTarget('marie', 'Marie', shared),
        const ShareTarget('alex', 'Alex', false),
      ],
    );
  }

  @override
  Future<SharingReply> sharedLists(String token) async =>
      SharingReply(listResult, lists: lists);
  @override
  Future<SharingReply> change(
    String token,
    String listId,
    String targetId,
    String etag, {
    required bool share,
  }) async {
    changes.add((targetId, share, etag));
    if (pendingChange != null) return pendingChange!.future;
    if (changeResult == SharingResult.changed) {
      shared = share;
      version++;
    }
    return SharingReply(changeResult);
  }
}

final _detail = WishlistDetail(
  id: 'list',
  name: 'Noël',
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  etag: '"v1"',
  wishes: [
    WishItem(
      id: 'wish',
      name: 'Livre',
      notes: 'Édition française, grand format.',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      etag: '"wish"',
      links: ['https://example.com/livre'],
    ),
  ],
);

class _Wishes implements WishesClient {
  ListDetailLoadOutcome outcome = ListDetailLoaded(_detail);
  Completer<ListDetailLoadOutcome>? pending;
  int reads = 0;
  final listIds = <String>[];
  @override
  Future<ListDetailLoadOutcome> getDetail(String token, String listId) async {
    reads++;
    listIds.add(listId);
    return pending?.future ?? outcome;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
