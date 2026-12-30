import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:gifto/wishes/list_detail.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:material_ui/material_ui.dart';

const _email = 'marie@example.com';

Wishlist _list(String id, String name, {String? etag}) => Wishlist(
  id: id,
  name: name,
  createdAt: DateTime.utc(2026, 12, 1),
  updatedAt: DateTime.utc(2026, 12, 1),
  etag: etag ?? '"l1-$id"',
);

WishItem _wish(String id, String name, {int minute = 1}) => WishItem(
  id: id,
  name: name,
  notes: null,
  createdAt: DateTime.utc(2026, 12, 25, 23, minute),
  updatedAt: DateTime.utc(2026, 12, 25, 23, minute),
  etag: '"w1-$id"',
);

WishlistDetail _detail(Wishlist list, List<WishItem> wishes) => WishlistDetail(
  id: list.id,
  name: list.name,
  createdAt: list.createdAt,
  updatedAt: list.updatedAt,
  etag: list.etag,
  wishes: wishes,
);

final _noel = _list('l-noel', 'Noël');
final _anniv = _list('l-anniv', 'Anniversaire');

void main() {
  late _FakeAuth auth;
  late _FakeMe me;
  late _FakeLists lists;
  late _FakeWishes wishes;
  late _Status status;

  setUp(() {
    auth = _FakeAuth(signedIn: true);
    me = _FakeMe();
    lists = _FakeLists([_noel, _anniv]);
    wishes = _FakeWishes();
    status = _Status(OfflineStatus.online);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    pinFrenchLocale(tester);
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

  Future<void> openNoel(WidgetTester tester) async {
    await tester.tap(find.text('Noël'));
    await tester.pumpAndSettle();
  }

  group('delete a list I own', () {
    for (final isWish in [false, true]) {
      testWidgets(
        'an open ${isWish ? "wish" : "list"} confirmation becomes read-only offline',
        (tester) async {
          wishes.details[_noel.id] = [
            ListDetailLoaded(_detail(_noel, [_wish('w1', 'Livre')])),
          ];
          await pumpApp(tester);
          await openNoel(tester);
          await tester.tap(
            isWish
                ? find.byTooltip('Supprimer « Livre »')
                : find.byKey(const Key('deleteListFromDetail')),
          );
          await tester.pumpAndSettle();
          status.set(OfflineStatus.offline);
          await tester.pump();
          final confirm = find.widgetWithText(FilledButton, 'Supprimer');
          expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
          expect(lists.deleted, isEmpty);
          expect(wishes.deleted, isEmpty);
          expect(find.widgetWithText(TextButton, 'Annuler'), findsOneWidget);
          status.set(OfflineStatus.online);
          await tester.pump();
          expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
        },
      );
      testWidgets(
        'going offline while fetching a token aborts ${isWish ? "wish" : "list"} deletion',
        (tester) async {
          wishes.details[_noel.id] = [
            ListDetailLoaded(_detail(_noel, [_wish('w1', 'Livre')])),
          ];
          await pumpApp(tester);
          await openNoel(tester);
          await tester.tap(
            isWish
                ? find.byTooltip('Supprimer « Livre »')
                : find.byKey(const Key('deleteListFromDetail')),
          );
          await tester.pumpAndSettle();
          auth.tokenGate = Completer<String>();
          await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
          await tester.pump();
          status.set(OfflineStatus.offline);
          auth.tokenGate!.complete('fresh-token');
          await tester.pump();
          expect(lists.deleted, isEmpty);
          expect(wishes.deleted, isEmpty);
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Supprimer'),
                )
                .onPressed,
            isNull,
          );
          expect(find.widgetWithText(TextButton, 'Annuler'), findsOneWidget);
        },
      );
    }

    testWidgets(
      'delete icon lives on the list detail app bar and not on Mes listes rows',
      (tester) async {
        wishes.details[_noel.id] = [ListDetailLoaded(_detail(_noel, []))];
        await pumpApp(tester);

        expect(find.byTooltip('Supprimer la liste'), findsNothing);
        expect(find.byIcon(Icons.delete_outline), findsNothing);

        await openNoel(tester);

        final button = find.byKey(const Key('deleteListFromDetail'));
        expect(button, findsOneWidget);
        expect(find.byTooltip('Supprimer la liste'), findsOneWidget);
        expect(tester.widget<IconButton>(button).onPressed, isNotNull);
      },
    );

    testWidgets(
      'confirmation text adapts to 0, 1, and many wishes, never mentions reservations, and Cancel sends nothing',
      (tester) async {
        // 0 wishes
        wishes.details[_noel.id] = [ListDetailLoaded(_detail(_noel, []))];
        await pumpApp(tester);
        await openNoel(tester);

        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();

        expect(find.text('Supprimer la liste « Noël »?'), findsOneWidget);
        expect(find.text('Cette action est définitive.'), findsOneWidget);
        expect(find.textContaining('réserv'), findsNothing);

        // Cancel has initial focus and sends nothing.
        final cancelButton = tester.widget<TextButton>(
          find.widgetWithText(TextButton, 'Annuler'),
        );
        expect(cancelButton.autofocus, isTrue);

        await tester.tap(find.text('Annuler'));
        await tester.pumpAndSettle();
        expect(lists.deleted, isEmpty);
        expect(location(tester), '/lists/l-noel');

        // 1 wish
        wishes.details[_noel.id] = [
          ListDetailLoaded(_detail(_noel, [_wish('w1', 'Livre')])),
        ];
        await container(tester)
            .read(listDetailProvider(_noel.id).notifier)
            .refreshed();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Son souhait sera aussi supprimé. Cette action est définitive.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('réserv'), findsNothing);
        await tester.tap(find.text('Annuler'));
        await tester.pumpAndSettle();

        // 3 wishes
        wishes.details[_noel.id] = [
          ListDetailLoaded(
            _detail(_noel, [
              _wish('w1', 'Livre', minute: 1),
              _wish('w2', 'Tasse', minute: 2),
              _wish('w3', 'Jeu', minute: 3),
            ]),
          ),
        ];
        await container(tester)
            .read(listDetailProvider(_noel.id).notifier)
            .refreshed();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Ses 3 souhaits seront aussi supprimés. Cette action est définitive.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('réserv'), findsNothing);
        await tester.tap(find.text('Annuler'));
        await tester.pumpAndSettle();
        expect(lists.deleted, isEmpty);
      },
    );

    testWidgets(
      'confirming sends DELETE with list etag, 204 returns to /, removes list, evicts cache, and Back cannot reopen',
      (tester) async {
        wishes.details[_noel.id] = [
          ListDetailLoaded(_detail(_noel, [_wish('w1', 'Livre')])),
          const ListDetailNotFound(),
        ];
        lists.onDelete = (id, ifMatch) async => const ListDeleted();
        await pumpApp(tester);
        await openNoel(tester);

        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
        await tester.pumpAndSettle();

        expect(lists.deleted, [(listId: _noel.id, ifMatch: _noel.etag)]);
        expect(location(tester), '/');
        expect(find.text('Noël'), findsNothing);
        expect(find.text('Anniversaire'), findsOneWidget);
        expect(find.text('Liste supprimée.'), findsOneWidget);
        expect(find.text("Cette liste n'est plus disponible."), findsNothing);
        expect(container(tester).read(routerProvider).canPop(), isFalse);

        // Cached detail is gone (no longer ListDetailReady in memory).
        final cached = container(tester).read(listDetailProvider(_noel.id));
        expect(cached.value, isNot(isA<ListDetailReady>()));
      },
    );

    testWidgets('404 on delete is treated as success', (tester) async {
      wishes.details[_noel.id] = [
        ListDetailLoaded(_detail(_noel, [])),
        const ListDetailNotFound(),
      ];
      lists.onDelete = (id, ifMatch) async => const ListDeleteNotFound();
      await pumpApp(tester);
      await openNoel(tester);

      await tester.tap(find.byKey(const Key('deleteListFromDetail')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await tester.pumpAndSettle();

      expect(location(tester), '/');
      expect(find.text('Noël'), findsNothing);
      expect(find.text('Liste supprimée.'), findsOneWidget);
      expect(find.text("Cette liste n'est plus disponible."), findsNothing);
    });

    testWidgets(
      'deleting one of 50 lists re-enables CreateListFab and removes the cap notice',
      (tester) async {
        final fifty = [for (var i = 0; i < 50; i++) _list('l-$i', 'Liste $i')];
        lists = _FakeLists(fifty)
          ..onDelete = (id, ifMatch) async => const ListDeleted();
        wishes.details['l-0'] = [ListDetailLoaded(_detail(fifty[0], []))];
        await pumpApp(tester);

        expect(
          tester
              .widget<FloatingActionButton>(
                find.byKey(const Key('createListFab')),
              )
              .onPressed,
          isNull,
        );

        await tester.tap(find.text('Liste 0'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
        await tester.pumpAndSettle();

        expect(location(tester), '/');
        expect(find.text('Tu as déjà 50 listes.'), findsNothing);
        expect(
          tester
              .widget<FloatingActionButton>(
                find.byKey(const Key('createListFab')),
              )
              .onPressed,
          isNotNull,
        );
      },
    );

    testWidgets(
      '412 conflict reloads the detail, shows the conflict message, and keeps the list',
      (tester) async {
        final renamed = _list(_noel.id, 'Noël 2026', etag: '"l1-new"');
        wishes.details[_noel.id] = [
          ListDetailLoaded(_detail(_noel, [])),
          ListDetailLoaded(_detail(renamed, [])),
        ];
        lists.onDelete = (id, ifMatch) async => const ListDeleteConflict();
        await pumpApp(tester);
        await openNoel(tester);

        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
        await tester.pumpAndSettle();

        expect(location(tester), '/lists/l-noel');
        expect(find.text('Noël 2026'), findsOneWidget);
        expect(
          find.text(
            'Cette liste a été modifiée ailleurs. Vérifie-la avant de la supprimer.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'failure stays on detail, shows failure message, and reloads Mes listes in the background',
      (tester) async {
        wishes.details[_noel.id] = [ListDetailLoaded(_detail(_noel, []))];
        lists.onDelete = (id, ifMatch) async => const ListDeleteFailed();
        await pumpApp(tester);
        final listLoadsBefore = lists.listCalls;
        await openNoel(tester);

        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
        await tester.pumpAndSettle();

        expect(location(tester), '/lists/l-noel');
        expect(
          find.text("La liste n'a pas été supprimée. Réessaie."),
          findsOneWidget,
        );
        expect(lists.listCalls, greaterThan(listLoadsBefore));
      },
    );

    testWidgets(
      'double tap sends one request and buttons are disabled while deleting',
      (tester) async {
        final gate = Completer<ListDeleteOutcome>();
        wishes.details[_noel.id] = [ListDetailLoaded(_detail(_noel, []))];
        lists.onDelete = (id, ifMatch) => gate.future;
        await pumpApp(tester);
        await openNoel(tester);

        await tester.tap(find.byKey(const Key('deleteListFromDetail')));
        await tester.pumpAndSettle();

        final confirm = find.byType(FilledButton).last;
        await tester.tap(confirm);
        await tester.pump();
        await tester.tap(confirm, warnIfMissed: false);
        await tester.pump();

        expect(lists.deleted.length, 1);
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Annuler'))
              .onPressed,
          isNull,
        );
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

        gate.complete(const ListDeleted());
        await tester.pumpAndSettle();
        expect(location(tester), '/');
      },
    );

    testWidgets('403 onboarding_required triggers onboarding routing', (
      tester,
    ) async {
      wishes.details[_noel.id] = [ListDetailLoaded(_detail(_noel, []))];
      lists.onDelete = (id, ifMatch) async {
        me.onboardingRequired = true;
        return const ListDeleteOnboardingRequired();
      };
      await pumpApp(tester);
      await openNoel(tester);

      await tester.tap(find.byKey(const Key('deleteListFromDetail')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await tester.pumpAndSettle();

      expect(location(tester), '/sign-up/finish');
    });

    testWidgets('401 signs out', (tester) async {
      wishes.details[_noel.id] = [ListDetailLoaded(_detail(_noel, []))];
      lists.onDelete = (id, ifMatch) async => const ListDeleteUnauthorized();
      await pumpApp(tester);
      await openNoel(tester);

      await tester.tap(find.byKey(const Key('deleteListFromDetail')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
    });

    testWidgets(
      'offline disables the delete icon while keeping detail readable',
      (tester) async {
        wishes.details[_noel.id] = [
          ListDetailLoaded(_detail(_noel, [_wish('w1', 'Livre')])),
        ];
        await pumpApp(tester);
        await openNoel(tester);

        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();

        final button = tester.widget<IconButton>(
          find.byKey(const Key('deleteListFromDetail')),
        );
        expect(button.onPressed, isNull);
        expect(find.text('Livre'), findsOneWidget);
      },
    );
  });
}

class _Status extends OfflineStatusController {
  _Status(this.initial);

  final OfflineStatus initial;
  bool used = false;

  @override
  OfflineStatus build() => initial;

  void set(OfflineStatus value) => state = value;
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

  @override
  Future<MeLoadOutcome> get(String idToken) async {
    return onboardingRequired
        ? const MeLoadOnboardingRequired()
        : const MeLoaded(
            MeProfile(
              id: 'abc',
              email: _email,
              displayName: 'Marie',
              etag: '"v1"',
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
  final deleted = <({String listId, String? ifMatch})>[];
  int listCalls = 0;
  Future<ListDeleteOutcome> Function(String listId, String? ifMatch)? onDelete;

  @override
  Future<ListsLoadOutcome> list(String idToken) async {
    listCalls++;
    return ListsLoaded(items);
  }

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
  }) async {
    deleted.add((listId: listId, ifMatch: ifMatch));
    return onDelete?.call(listId, ifMatch) ?? const ListDeleteFailed();
  }
}

class _FakeWishes implements WishesClient {
  final Map<String, List<ListDetailLoadOutcome>> details = {};
  final deleted = <String>[];

  @override
  Future<ListDetailLoadOutcome> getDetail(String idToken, String listId) async {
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
  }) async => const WishWriteFailed();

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
  }) async => const WishWriteFailed();

  @override
  Future<WishDeleteOutcome> delete(
    String idToken,
    String listId,
    String wishId, {
    String? ifMatch,
  }) async {
    deleted.add(wishId);
    return const WishDeleteFailed();
  }
}
