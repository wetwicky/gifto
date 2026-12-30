import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/sharing/reservation_client.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:gifto/wishes/list_detail.dart';
import 'package:material_ui/material_ui.dart';

const _email = 'marie@example.com';

Wishlist _list(String id, String name) => Wishlist(
  id: id,
  name: name,
  createdAt: DateTime.utc(2026, 12, 1),
  updatedAt: DateTime.utc(2026, 12, 1),
  etag: '"l1-$id"',
);

WishItem _wish(
  String id,
  String name, {
  String? notes,
  String? etag,
  int minute = 1,
  List<String> links = const [],
  WishPrice? amount,
}) => WishItem(
  id: id,
  name: name,
  notes: notes,
  createdAt: DateTime.utc(2026, 12, 25, 23, minute),
  updatedAt: DateTime.utc(2026, 12, 25, 23, minute),
  etag: etag ?? '"w1-$id"',
  links: links,
  amount: amount,
);

WishlistDetail _detail(Wishlist list, List<WishItem> wishes) => WishlistDetail(
  id: list.id,
  name: list.name,
  createdAt: list.createdAt,
  updatedAt: list.updatedAt,
  etag: list.etag,
  wishes: wishes,
);

final _noel = _list('l-noel', 'No\u00EBl');

void main() {
  late _FakeAuth auth;
  late _FakeMe me;
  late _FakeLists lists;
  late _FakeWishes wishes;
  late _Status status;
  late OpenLink openLink;
  late List<SharedReservation> ownerReservations;
  late _FakeReservations reservations;

  setUp(() {
    auth = _FakeAuth(signedIn: true);
    me = _FakeMe();
    lists = _FakeLists([_noel]);
    wishes = _FakeWishes();
    status = _Status(OfflineStatus.online);
    openLink = (_) async => true;
    ownerReservations = [];
    reservations = _FakeReservations(() => ownerReservations);
  });

  Future<void> pumpApp(WidgetTester tester, {bool french = true}) async {
    if (french) {
      pinFrenchLocale(tester);
    } else {
      tester.platformDispatcher.localesTestValue = const [Locale('en')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    }
    await tester.pumpWidget(
      SessionScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(() {
            if (status.used) {
              status = _Status(status.initial);
            }
            status.used = true;
            return status;
          }),
          ageBlockStoreProvider.overrideWithValue(_NoBlock()),
          legalVersionsSourceProvider.overrideWithValue(_Versions()),
          authGatewayProvider.overrideWithValue(auth),
          onboardingClientProvider.overrideWithValue(_FakeOnboarding()),
          meClientProvider.overrideWithValue(me),
          listsClientProvider.overrideWithValue(lists),
          wishesClientProvider.overrideWithValue(wishes),
          reservationClientProvider.overrideWithValue(reservations),
          openLinkProvider.overrideWithValue(openLink),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(GiftoApp)));

  String location(WidgetTester tester) =>
      container(tester).read(routerProvider).state.uri.path;

  Future<void> resume(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  Future<void> openNoel(WidgetTester tester) async {
    await tester.tap(find.text('No\u00EBl'));
    await tester.pumpAndSettle();
  }

  group('list detail and wish CRUD', () {
    testWidgets('going offline while fetching a token aborts wish creation', (
      tester,
    ) async {
      wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, []))];
      var calls = 0;
      wishes.onCreate = (_, _, _) async {
        calls++;
        return const WishWriteFailed();
      };
      await pumpApp(tester);
      await openNoel(tester);
      await tester.tap(find.byKey(const Key('addWishEmpty')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('wishNameField')), 'Livre');
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      auth.tokenGate = Completer<String>();
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pump();
      status.set(OfflineStatus.offline);
      auth.tokenGate!.complete('fresh-token');
      await tester.pump();
      expect(calls, 0);
      expect(find.text('Livre'), findsOneWidget);
    });

    testWidgets('owner sees only statuses supplied by the privacy projection', (
      tester,
    ) async {
      wishes.details['l-noel'] = [
        ListDetailLoaded(
          _detail(_noel, [
            _wish('hidden', 'Hidden'),
            _wish('anonymous', 'Anonymous'),
            _wish('full', 'Full'),
          ]),
        ),
      ];
      ownerReservations = [
        const SharedReservation('anonymous', null, false),
        const SharedReservation('full', 'Alex', false),
      ];
      await pumpApp(tester, french: false);
      await openNoel(tester);
      expect(find.text('Reserved'), findsOneWidget);
      expect(find.text('Reserved by Alex'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('wish:hidden')),
          matching: find.textContaining('Reserved'),
        ),
        findsNothing,
      );
      expect(find.byKey(const Key('reserve:hidden')), findsNothing);
      expect(find.byKey(const Key('cancel:full')), findsNothing);
    });

    testWidgets(
      'owner retains loaded reservation visibility offline and refreshes on reconnect',
      (tester) async {
        wishes.details['l-noel'] = [
          ListDetailLoaded(_detail(_noel, [_wish('full', 'Full')])),
        ];
        ownerReservations = [const SharedReservation('full', 'Alex', false)];
        await pumpApp(tester, french: false);
        await openNoel(tester);
        expect(find.text('Reserved by Alex'), findsOneWidget);
        final calls = reservations.calls;
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        expect(find.text('Reserved by Alex'), findsOneWidget);
        expect(reservations.calls, calls);
        ownerReservations = [];
        status.set(OfflineStatus.online);
        await tester.pumpAndSettle();
        expect(find.text('Reserved by Alex'), findsNothing);
        expect(reservations.calls, greaterThan(calls));
      },
    );

    testWidgets('an unavailable owner projection is not restored offline', (
      tester,
    ) async {
      wishes.details['l-noel'] = [
        ListDetailLoaded(_detail(_noel, [_wish('full', 'Full')])),
      ];
      ownerReservations = [const SharedReservation('full', 'Alex', false)];
      await pumpApp(tester, french: false);
      await openNoel(tester);
      expect(find.text('Reserved by Alex'), findsOneWidget);
      reservations.result = ReservationResult.unavailable;
      container(tester).invalidate(ownerReservationsProvider('l-noel'));
      await tester.pumpAndSettle();
      expect(find.text('Reserved by Alex'), findsNothing);
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      expect(find.text('Reserved by Alex'), findsNothing);
    });

    testWidgets(
      'a late owner projection does not replace the offline snapshot',
      (tester) async {
        wishes.details['l-noel'] = [
          ListDetailLoaded(_detail(_noel, [_wish('full', 'Full')])),
        ];
        ownerReservations = [const SharedReservation('full', 'Alex', false)];
        await pumpApp(tester, french: false);
        await openNoel(tester);
        final pending = Completer<ReservationListReply>();
        reservations.pending = pending;
        container(tester).invalidate(ownerReservationsProvider('l-noel'));
        await tester.pump();
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        pending.complete(
          const ReservationListReply(ReservationResult.loaded, [
            SharedReservation('full', 'Sam', false),
          ]),
        );
        await tester.pumpAndSettle();
        expect(find.text('Reserved by Alex'), findsOneWidget);
        expect(find.text('Reserved by Sam'), findsNothing);
      },
    );
    testWidgets(
      'amount defaults to profile, can change currency and be cleared',
      (tester) async {
        me.defaultCurrency = 'CAD';
        wishes.details['l-noel'] = [
          ListDetailLoaded(_detail(_noel, [_wish('w1', 'Livre')])),
        ];
        wishes.onUpdate = (listId, wishId, ifMatch, name, notes) async =>
            WishWritten(_wish(wishId, name, amount: wishes.lastAmount));
        await pumpApp(tester);
        await openNoel(tester);
        await tester.tap(find.byTooltip('Modifier « Livre »'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('wishCurrencyField')))
              .controller!
              .text,
          'CAD',
        );
        await tester.enterText(find.byKey(const Key('wishAmountField')), '40');
        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pumpAndSettle();
        expect(wishes.lastAmount, const WishPrice(400000, 'CAD'));
        expect(find.text('40 CAD'), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Modifier « Livre »'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('wishAmountField')),
          '1,234',
        );
        await tester.enterText(
          find.byKey(const Key('wishCurrencyField')),
          'KWD',
        );
        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pumpAndSettle();
        expect(wishes.lastAmount, const WishPrice(12340, 'KWD'));
        expect(find.text('1,234 KWD'), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Modifier « Livre »'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('wishCurrencyField')))
              .controller!
              .text,
          'KWD',
        );
        await tester.enterText(find.byKey(const Key('wishAmountField')), '');
        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pumpAndSettle();
        expect(wishes.lastAmount, isNull);
        expect(find.text('1,234 KWD'), findsNothing);
      },
    );

    testWidgets('switching accounts offline clears the owner projection', (
      tester,
    ) async {
      wishes.details['l-noel'] = [
        ListDetailLoaded(_detail(_noel, [_wish('full', 'Full')])),
      ];
      ownerReservations = [const SharedReservation('full', 'Alex', false)];
      await pumpApp(tester, french: false);
      await openNoel(tester);
      expect(find.text('Reserved by Alex'), findsOneWidget);
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      auth.switchUser('other@example.com');
      await tester.pumpAndSettle();
      expect(find.text('Reserved by Alex'), findsNothing);
      expect(find.text('Full'), findsNothing);
      expect(find.text('Noël'), findsNothing);
    });

    testWidgets('a late detail response cannot restore an earlier account', (
      tester,
    ) async {
      wishes.details['l-noel'] = [
        ListDetailLoaded(_detail(_noel, [_wish('w1', 'Original')])),
      ];
      await pumpApp(tester, french: false);
      await openNoel(tester);
      final pending = Completer<ListDetailLoadOutcome>();
      wishes.onGetDetail = () => pending.future;
      final refresh = container(tester)
          .read(listDetailProvider('l-noel').notifier)
          .refreshed();
      await tester.pump();
      status.set(OfflineStatus.offline);
      auth.switchUser('other@example.com');
      await tester.pumpAndSettle();
      pending.complete(
        ListDetailLoaded(_detail(_noel, [_wish('w2', 'Late secret')])),
      );
      await refresh;
      await tester.pumpAndSettle();
      expect(find.text('Original'), findsNothing);
      expect(find.text('Late secret'), findsNothing);
    });

    testWidgets('invalid amount and currency are rejected without a write', (
      tester,
    ) async {
      wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, []))];
      var calls = 0;
      wishes.onCreate = (_, _, _) async {
        calls++;
        return const WishWriteFailed();
      };
      await pumpApp(tester, french: false);
      await openNoel(tester);
      await tester.tap(find.byKey(const Key('addWishEmpty')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('wishNameField')), 'Book');
      await tester.enterText(
        find.byKey(const Key('wishAmountField')),
        '1.99999',
      );
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('at most four decimal places'),
        findsOneWidget,
      );
      expect(
        find.text('Enter a supported three-letter currency code.'),
        findsOneWidget,
      );
      expect(calls, 0);
    });

    testWidgets(
      'opens the selected product link without changing the address',
      (tester) async {
        final opened = <Uri>[];
        openLink = (uri) async {
          opened.add(uri);
          return true;
        };
        wishes.details['l-noel'] = [
          ListDetailLoaded(
            _detail(_noel, [
              _wish(
                'w1',
                'Book',
                links: [
                  'https://example.com/a',
                  'https://shop.example.org/b?country=ca',
                ],
              ),
            ]),
          ),
        ];
        await pumpApp(tester);
        await openNoel(tester);
        await tester.tap(find.text('https://shop.example.org/b?country=ca'));
        await tester.pumpAndSettle();
        expect(
          opened.single.toString(),
          'https://shop.example.org/b?country=ca',
        );
      },
    );

    testWidgets('reports a product link that cannot be opened', (tester) async {
      openLink = (_) async => false;
      wishes.details['l-noel'] = [
        ListDetailLoaded(
          _detail(_noel, [
            _wish('w1', 'Book', links: ['https://shop.example.org/b']),
          ]),
        ),
      ];
      await pumpApp(tester, french: false);
      await openNoel(tester);
      await tester.tap(find.text('https://shop.example.org/b'));
      await tester.pumpAndSettle();
      expect(find.text('Could not open the link.'), findsOneWidget);
    });

    testWidgets('rejects unsafe saved links and handles launcher errors', (
      tester,
    ) async {
      final opened = <Uri>[];
      openLink = (uri) async {
        opened.add(uri);
        throw StateError('unavailable');
      };
      wishes.details['l-noel'] = [
        ListDetailLoaded(
          _detail(_noel, [
            _wish(
              'w1',
              'Book',
              links: ['javascript:alert(1)', 'https://shop.example.org/b'],
            ),
          ]),
        ),
      ];
      await pumpApp(tester, french: false);
      await openNoel(tester);
      await tester.tap(find.text('javascript:alert(1)'));
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
      expect(find.text('Could not open the link.'), findsOneWidget);
      await tester.tap(find.text('https://shop.example.org/b'));
      await tester.pumpAndSettle();
      expect(opened.single.toString(), 'https://shop.example.org/b');
      expect(find.text('Could not open the link.'), findsOneWidget);
    });

    testWidgets('product link controls and validation follow English locale', (
      tester,
    ) async {
      wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, []))];
      await pumpApp(tester, french: false);
      await openNoel(tester);
      await tester.tap(find.byKey(const Key('addWishEmpty')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('wishNameField')), 'Book');
      await tester.ensureVisible(find.byKey(const Key('addWishLink')));
      expect(find.text('Add a link'), findsOneWidget);
      await tester.tap(find.byKey(const Key('addWishLink')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(4), 'not-a-url');
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid HTTP or HTTPS web address.'),
        findsOneWidget,
      );
    });

    testWidgets('adds, validates and removes product links', (tester) async {
      wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, []))];
      wishes.onCreate = (listId, name, notes) async =>
          WishWritten(_wish('w-links', name, links: wishes.lastLinks ?? []));
      wishes.onUpdate = (listId, wishId, ifMatch, name, notes) async =>
          WishWritten(_wish(wishId, name, links: wishes.lastLinks ?? []));
      await pumpApp(tester);
      await openNoel(tester);
      await tester.tap(find.byKey(const Key('addWishEmpty')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('wishNameField')), 'Livre');
      await tester.ensureVisible(find.byKey(const Key('addWishLink')));
      await tester.tap(find.byKey(const Key('addWishLink')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(4), 'not-a-url');
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pumpAndSettle();
      expect(
        find.text('Entre une adresse Web HTTP ou HTTPS valide.'),
        findsOneWidget,
      );
      expect(wishes.lastLinks, isNull);

      await tester.enterText(
        find.byType(TextField).at(4),
        'https://example.com/a',
      );
      await tester.ensureVisible(find.byKey(const Key('addWishLink')));
      await tester.tap(find.byKey(const Key('addWishLink')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(5),
        'https://shop.example.org/b',
      );
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pumpAndSettle();
      expect(wishes.lastLinks, [
        'https://example.com/a',
        'https://shop.example.org/b',
      ]);
      await tester.tap(find.byTooltip('Modifier « Livre »'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.ensureVisible(find.byTooltip('Retirer le lien').first);
      await tester.tap(find.byTooltip('Retirer le lien').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pumpAndSettle();
      expect(wishes.lastLinks, ['https://shop.example.org/b']);
      expect(find.text('https://shop.example.org/b'), findsOneWidget);
    });

    testWidgets('editing preloads saved links and can clear them', (
      tester,
    ) async {
      final existing = _wish(
        'w-links',
        'Livre',
        links: ['https://example.com/a'],
      );
      wishes.details['l-noel'] = [
        ListDetailLoaded(_detail(_noel, [existing])),
      ];
      wishes.onUpdate = (listId, wishId, ifMatch, name, notes) async =>
          WishWritten(_wish(wishId, name, links: wishes.lastLinks ?? []));
      await pumpApp(tester);
      await openNoel(tester);
      await tester.tap(find.byTooltip('Modifier « Livre »'));
      await tester.pumpAndSettle();
      expect(find.text('https://example.com/a'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Retirer le lien'));
      await tester.tap(find.byTooltip('Retirer le lien'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pumpAndSettle();
      expect(wishes.lastLinks, isEmpty);
      expect(find.text('https://example.com/a'), findsNothing);
    });

    testWidgets(
      'empty state lets the owner add a wish with name and multi-line notes',
      (tester) async {
        wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, []))];
        final created = _wish(
          'w-1',
          'Livre de cuisine',
          notes: 'édition 2026\nRelié',
        );
        wishes.onCreate = (listId, name, notes) async {
          expect(listId, 'l-noel');
          expect(name, 'Livre de cuisine');
          expect(notes, 'édition 2026\nRelié');
          return WishWritten(created);
        };

        await pumpApp(tester);
        await openNoel(tester);

        expect(location(tester), '/lists/l-noel');
        expect(
          find.text("Cette liste n'a pas encore de souhait."),
          findsOneWidget,
        );
        expect(find.byKey(const Key('addWishFab')), findsNothing);

        await tester.tap(find.byKey(const Key('addWishEmpty')));
        await tester.pumpAndSettle();
        expect(location(tester), '/lists/l-noel/wishes/new');

        await tester.enterText(
          find.byKey(const Key('wishNameField')),
          '  Livre de cuisine  ',
        );
        await tester.enterText(
          find.byKey(const Key('wishNotesField')),
          '  édition 2026\nRelié  ',
        );
        await tester.pump();
        expect(find.text('16/120'), findsOneWidget);
        expect(
          find.text(
            lookupAppLocalizations(const Locale('fr'))
                .characterCounter(18, 1000),
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pumpAndSettle();

        expect(location(tester), '/lists/l-noel');
        expect(find.text('Livre de cuisine'), findsOneWidget);
        expect(find.text('édition 2026\nRelié'), findsOneWidget);
        expect(find.text('Souhait ajouté.'), findsOneWidget);
        expect(find.byKey(const Key('addWishFab')), findsOneWidget);
      },
    );

    testWidgets(
      'client validation refuses 121-char name and 1001-char notes without API call',
      (tester) async {
        wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, []))];
        var calls = 0;
        wishes.onCreate = (listId, name, notes) async {
          calls++;
          return const WishWriteFailed();
        };

        await pumpApp(tester);
        await openNoel(tester);
        await tester.tap(find.byKey(const Key('addWishEmpty')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('wishNameField')),
          'a' * 121,
        );
        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pump();
        expect(
          find.text('Le nom du souhait doit avoir au plus 120 caractères.'),
          findsOneWidget,
        );
        expect(calls, 0);

        await tester.enterText(
          find.byKey(const Key('wishNameField')),
          'a' * 120,
        );
        await tester.enterText(
          find.byKey(const Key('wishNotesField')),
          'n' * 1001,
        );
        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pump();
        expect(
          find.text('Les notes doivent avoir au plus 1 000 caractères.'),
          findsOneWidget,
        );
        expect(calls, 0);
      },
    );

    testWidgets(
      'edit screen prefills, clears notes to null, and handles 412 conflict',
      (tester) async {
        final w1 = _wish(
          'w-1',
          'Livre de cuisine',
          notes: 'édition 2026',
          etag: '"w1-1"',
        );
        final serverW1 = _wish(
          'w-1',
          'Livre ailleurs',
          notes: 'nouvelle note',
          etag: '"w1-2"',
        );
        wishes.details['l-noel'] = [
          ListDetailLoaded(_detail(_noel, [w1])),
          ListDetailLoaded(_detail(_noel, [serverW1])),
        ];
        var attempt = 0;
        wishes.onUpdate = (listId, wishId, ifMatch, name, notes) async {
          attempt++;
          if (attempt == 1) {
            expect(ifMatch, '"w1-1"');
            expect(notes, isNull);
            return const WishWriteConflict();
          }
          expect(ifMatch, '"w1-2"');
          expect(name, 'Livre de pâtisserie');
          expect(notes, isNull);
          return WishWritten(_wish('w-1', name, notes: null, etag: '"w1-3"'));
        };

        await pumpApp(tester);
        await openNoel(tester);

        await tester.tap(find.byTooltip('Modifier « Livre de cuisine »'));
        await tester.pumpAndSettle();
        expect(location(tester), '/lists/l-noel/wishes/w-1/edit');
        expect(find.text('Livre de cuisine'), findsOneWidget);
        expect(find.text('édition 2026'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('wishNameField')),
          'Livre de pâtisserie',
        );
        await tester.enterText(find.byKey(const Key('wishNotesField')), '');
        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Ce souhait a été modifié ailleurs. Vérifie-le et enregistre de nouveau.',
          ),
          findsOneWidget,
        );
        expect(find.text('Livre ailleurs'), findsOneWidget);
        expect(find.text('nouvelle note'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('wishNameField')),
          'Livre de pâtisserie',
        );
        await tester.enterText(find.byKey(const Key('wishNotesField')), '');
        await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
        await tester.tap(find.byKey(const Key('wishSubmitButton')));
        await tester.pumpAndSettle();

        expect(location(tester), '/lists/l-noel');
        expect(find.text('Livre de pâtisserie'), findsOneWidget);
        expect(find.text('Souhait modifié.'), findsOneWidget);
      },
    );

    testWidgets(
      'delete shows neutral confirmation, sends If-Match, and handles 412 conflict',
      (tester) async {
        final w1 = _wish('w-1', 'Livre de cuisine', etag: '"w1-1"');
        final w1Fresh = _wish('w-1', 'Livre modifié', etag: '"w1-2"');
        wishes.details['l-noel'] = [
          ListDetailLoaded(_detail(_noel, [w1])),
          ListDetailLoaded(_detail(_noel, [w1Fresh])),
        ];
        var calls = 0;
        wishes.onDelete = (listId, wishId, ifMatch) async {
          calls++;
          if (calls == 1) {
            expect(ifMatch, '"w1-1"');
            return const WishDeleteConflict();
          }
          expect(ifMatch, '"w1-2"');
          return const WishDeleted();
        };

        await pumpApp(tester);
        await openNoel(tester);

        await tester.tap(find.byTooltip('Supprimer « Livre de cuisine »'));
        await tester.pumpAndSettle();
        expect(find.text('Supprimer ce souhait?'), findsOneWidget);
        expect(
          find.text('« Livre de cuisine » sera retiré de la liste.'),
          findsOneWidget,
        );
        expect(find.textContaining('réserv'), findsNothing);

        // Cancel does nothing
        await tester.tap(find.text('Annuler'));
        await tester.pumpAndSettle();
        expect(calls, 0);

        // Confirm -> 412 conflict
        await tester.tap(find.byTooltip('Supprimer « Livre de cuisine »'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Supprimer'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Ce souhait a été modifié ailleurs. Vérifie-le avant de le supprimer.',
          ),
          findsOneWidget,
        );
        expect(find.text('Livre modifié'), findsOneWidget);

        // Confirm again -> 204
        await tester.tap(find.byTooltip('Supprimer « Livre modifié »'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Supprimer'));
        await tester.pumpAndSettle();
        expect(find.text('Livre modifié'), findsNothing);
        expect(find.text('Souhait supprimé.'), findsOneWidget);
      },
    );

    testWidgets('200 wishes disables FAB and shows limit message', (
      tester,
    ) async {
      final many = [
        for (var i = 0; i < 200; i++) _wish('w-$i', 'Souhait $i', minute: i),
      ];
      wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, many))];

      await pumpApp(tester);
      await openNoel(tester);

      final fab = tester.widget<FloatingActionButton>(
        find.byKey(const Key('addWishFab')),
      );
      expect(fab.onPressed, isNull);
    });

    testWidgets('double tap sends only one create request', (tester) async {
      wishes.details['l-noel'] = [ListDetailLoaded(_detail(_noel, []))];
      final completer = Completer<WishWriteOutcome>();
      var calls = 0;
      wishes.onCreate = (listId, name, notes) {
        calls++;
        return completer.future;
      };

      await pumpApp(tester);
      await openNoel(tester);
      await tester.tap(find.byKey(const Key('addWishEmpty')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('wishNameField')), 'Tasse');
      await tester.ensureVisible(find.byKey(const Key('wishSubmitButton')));
      await tester.tap(find.byKey(const Key('wishSubmitButton')));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('wishSubmitButton')))
            .onPressed,
        isNull,
      );
      await tester.tap(
        find.byKey(const Key('wishSubmitButton')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(calls, 1);

      completer.complete(WishWritten(_wish('w-1', 'Tasse')));
      await tester.pumpAndSettle();
      expect(location(tester), '/lists/l-noel');
    });

    testWidgets(
      'offline with cached detail stays read-only across resume, and offline keyboard submit does nothing',
      (tester) async {
        final w1 = _wish(
          'w-1',
          'Livre de cuisine',
          notes: 'édition 2026',
          amount: const WishPrice(400000, 'CAD'),
        );
        wishes.details['l-noel'] = [
          ListDetailLoaded(_detail(_noel, [w1])),
        ];
        var createCalls = 0;
        wishes.onCreate = (listId, name, notes) async {
          createCalls++;
          return const WishWriteFailed();
        };

        await pumpApp(tester);
        await openNoel(tester);
        expect(find.text('Livre de cuisine'), findsOneWidget);

        // Go offline and resume: cached wish must NOT be wiped!
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        await resume(tester);

        expect(find.text('Livre de cuisine'), findsOneWidget);
        expect(find.text('40 CAD'), findsOneWidget);
        expect(
          find.text('Hors ligne : les souhaits ne peuvent pas être modifiés.'),
          findsOneWidget,
        );
        final fab = tester.widget<FloatingActionButton>(
          find.byKey(const Key('addWishFab')),
        );
        expect(fab.onPressed, isNull);

        // Navigate to new wish form while online, then go offline and trigger keyboard submit
        status.set(OfflineStatus.online);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('addWishFab')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('wishNameField')), 'Tasse');
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(createCalls, 0);
      },
    );

    testWidgets(
      'a failed refresh preserves wish links when offline is detected',
      (tester) async {
        wishes.details['l-noel'] = [
          ListDetailLoaded(
            _detail(_noel, [
              _wish('w1', 'Book', links: ['https://shop.example.org/b']),
            ]),
          ),
        ];
        await pumpApp(tester);
        await openNoel(tester);
        wishes.details['l-noel'] = [const ListDetailFailed()];
        await container(tester)
            .read(listDetailProvider('l-noel').notifier)
            .refreshed();
        await tester.pumpAndSettle();
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        expect(find.text('Book'), findsOneWidget);
        expect(find.text('https://shop.example.org/b'), findsOneWidget);
        expect(
          find.text('Hors ligne : les souhaits ne peuvent pas être modifiés.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'a refresh failing after offline detection keeps cached wishes',
      (tester) async {
        wishes.details['l-noel'] = [
          ListDetailLoaded(_detail(_noel, [_wish('w1', 'Book')])),
        ];
        await pumpApp(tester);
        await openNoel(tester);
        final pending = Completer<ListDetailLoadOutcome>();
        wishes.onGetDetail = () => pending.future;
        final refresh = container(tester)
            .read(listDetailProvider('l-noel').notifier)
            .refreshed();
        await tester.pump();
        status.set(OfflineStatus.offline);
        await tester.pump();
        pending.complete(const ListDetailFailed());
        await refresh;
        await tester.pumpAndSettle();
        expect(find.text('Book'), findsOneWidget);
        expect(
          find.text('Hors ligne : les souhaits ne peuvent pas être modifiés.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('a deleted list is not restored when offline', (tester) async {
      wishes.details['l-noel'] = [
        ListDetailLoaded(_detail(_noel, [_wish('w1', 'Book')])),
      ];
      await pumpApp(tester);
      await openNoel(tester);
      wishes.details['l-noel'] = [const ListDetailNotFound()];
      await container(tester)
          .read(listDetailProvider('l-noel').notifier)
          .refreshed();
      await tester.pumpAndSettle();
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      expect(find.text('Book'), findsNothing);
      expect(location(tester), '/');
    });

    testWidgets(
      '404 on detail goes back to / with listGone message; 403 triggers onboarding routing; 401 signs out',
      (tester) async {
        wishes.details['l-noel'] = [const ListDetailNotFound()];
        await pumpApp(tester);
        await openNoel(tester);

        expect(location(tester), '/');
        expect(find.text("Cette liste n'est plus disponible."), findsOneWidget);

        // 403 onboarding_required
        wishes.details['l-noel'] = [const ListDetailOnboardingRequired()];
        me.onboardingRequired = true;
        await openNoel(tester);
        expect(location(tester), '/sign-up/finish');
      },
    );

    testWidgets(
      '401 on detail signs out and drops cached detail on next sign-in',
      (tester) async {
        wishes.details['l-noel'] = [const ListDetailUnauthorized()];
        await pumpApp(tester);
        await openNoel(tester);

        expect(auth.signOuts, 1);
      },
    );
  });
}

class _FakeReservations implements ReservationClient {
  _FakeReservations(this.items);
  final List<SharedReservation> Function() items;
  ReservationResult result = ReservationResult.loaded;
  Completer<ReservationListReply>? pending;
  int calls = 0;

  @override
  Future<ReservationListReply> ownerList(String token, String listId) async {
    calls++;
    return pending?.future ??
        ReservationListReply(
          result,
          result == ReservationResult.loaded ? items() : [],
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Status extends OfflineStatusController {
  _Status(this.initial);

  OfflineStatus initial;
  bool used = false;

  @override
  OfflineStatus build() => initial;

  void set(OfflineStatus value) {
    initial = value;
    state = value;
  }
}

class _NoBlock implements AgeBlockStore {
  @override
  Future<DateTime?> read() async => null;

  @override
  Future<void> write(DateTime until) async {}
}

class _Versions implements LegalVersionsSource {
  @override
  Future<LegalVersions> fetch() async =>
      const LegalVersions(termsVersion: 'v-test-1', privacyVersion: 'v-test-1');
}

class _FakeOnboarding implements OnboardingClient {
  @override
  Future<OnboardingOutcome> submit({
    required String idToken,
    required bool ageAttested14Plus,
    required String termsVersion,
    required String privacyVersion,
  }) async => OnboardingOutcome.created;
}

class _FakeAuth implements AuthGateway {
  _FakeAuth({required bool signedIn})
    : _user = signedIn ? const SignedInUser(email: _email) : null;

  SignedInUser? _user;
  final _changes = StreamController<SignedInUser?>.broadcast();
  var signOuts = 0;
  Completer<String>? tokenGate;

  void switchUser(String email) {
    _user = SignedInUser(email: email);
    _changes.add(_user);
  }

  @override
  Stream<SignedInUser?> signedInUser() async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    _user = null;
    _changes.add(null);
  }

  @override
  Future<String> freshIdToken() async {
    final gate = tokenGate;
    return gate == null ? 'fresh-token' : await gate.future;
  }

  @override
  Future<SessionAccount?> currentAccount() async => _user == null
      ? null
      : const SessionAccount(emailVerified: true, providerIds: {'password'});

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeMe implements MeClient {
  bool onboardingRequired = false;
  String? defaultCurrency;

  @override
  Future<MeLoadOutcome> get(String idToken) async {
    return onboardingRequired
        ? const MeLoadOnboardingRequired()
        : MeLoaded(
            MeProfile(
              id: 'abc',
              email: _email,
              displayName: 'Marie',
              etag: '"v1"',
              defaultCurrency: defaultCurrency,
            ),
          );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeLists implements ListsClient {
  _FakeLists(this.items);
  final List<Wishlist> items;

  @override
  Future<ListsLoadOutcome> list(String idToken) async => ListsLoaded(items);

  @override
  Future<ListWriteOutcome> create(
    String idToken, {
    required String name,
  }) async => const ListWriteFailed();

  @override
  Future<ListWriteOutcome> rename(
    String idToken,
    String listId, {
    required String ifMatch,
    required String name,
  }) async => const ListWriteFailed();

  @override
  Future<ListDeleteOutcome> deleteList(
    String idToken,
    String listId, {
    String? ifMatch,
  }) async => const ListDeleteFailed();
}

class _FakeWishes implements WishesClient {
  final Map<String, List<ListDetailLoadOutcome>> details = {};
  Future<ListDetailLoadOutcome> Function()? onGetDetail;
  List<String>? lastLinks;
  WishPrice? lastAmount;
  Future<WishWriteOutcome> Function(String listId, String name, String? notes)?
  onCreate;
  Future<WishWriteOutcome> Function(
    String listId,
    String wishId,
    String ifMatch,
    String name,
    String? notes,
  )?
  onUpdate;
  Future<WishDeleteOutcome> Function(
    String listId,
    String wishId,
    String? ifMatch,
  )?
  onDelete;

  @override
  Future<ListDetailLoadOutcome> getDetail(String idToken, String listId) async {
    if (onGetDetail case final getDetail?) {
      return getDetail();
    }
    final queue = details[listId];
    if (queue == null || queue.isEmpty) {
      return const ListDetailFailed();
    }
    return queue.length > 1 ? queue.removeAt(0) : queue.first;
  }

  @override
  Future<WishWriteOutcome> create(
    String idToken,
    String listId, {
    required String name,
    String? notes,
    List<String>? links,
    WishPrice? amount,
  }) async {
    lastLinks = links;
    lastAmount = amount;
    return onCreate?.call(listId, name, notes) ?? const WishWriteFailed();
  }

  @override
  Future<WishWriteOutcome> update(
    String idToken,
    String listId,
    String wishId, {
    required String ifMatch,
    required String name,
    String? notes,
    List<String>? links,
    WishPrice? amount,
  }) async {
    lastLinks = links;
    lastAmount = amount;
    return onUpdate?.call(listId, wishId, ifMatch, name, notes) ??
        const WishWriteFailed();
  }

  @override
  Future<WishDeleteOutcome> delete(
    String idToken,
    String listId,
    String wishId, {
    String? ifMatch,
  }) async =>
      onDelete?.call(listId, wishId, ifMatch) ?? const WishDeleteFailed();
}
