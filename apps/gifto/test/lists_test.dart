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
import 'package:gifto/lists/my_lists.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:material_ui/material_ui.dart';

const _email = 'marie@example.com';

Wishlist _list(String id, String name, {String? etag, int day = 1}) => Wishlist(
  id: id,
  name: name,
  createdAt: DateTime.utc(2026, 12, day),
  updatedAt: DateTime.utc(2026, 12, day),
  etag: etag ?? '"l1-$id"',
);

final _noel = _list('l-noel', 'No\u00EBl', day: 1);
final _anniv = _list('l-anniv', 'Anniversaire', day: 2);

void main() {
  late _FakeAuth auth;
  late _FakeMe me;
  late _FakeLists lists;
  late _FakeWishes wishes;
  late _Status status;

  setUp(() {
    auth = _FakeAuth(signedIn: true);
    me = _FakeMe();
    lists = _FakeLists();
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

  String location(WidgetTester tester) =>
      container(tester).read(routerProvider).state.uri.path;

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> openCreate(WidgetTester tester) async {
    final empty = find.byKey(const Key('createListEmpty'));
    await tester.tap(
      empty.evaluate().isNotEmpty
          ? empty
          : find.byKey(const Key('createListFab')),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openRename(WidgetTester tester, Wishlist list) async {
    await tester.tap(find.byTooltip('Renommer \u00AB ${list.name} \u00BB'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('listName')), text);
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('submitListName')));
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const Key('listName')))
      .controller!
      .text;

  List<String> shownNames(WidgetTester tester) => tester
      .widgetList<ListTile>(find.byType(ListTile))
      .map((tile) => (tile.title! as Text).data!)
      .toList();

  group('My lists', () {
    testWidgets('signed in with no list: empty state and one call to action', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(find.text('Mes listes'), findsOneWidget);
      expect(find.text("Tu n'as pas encore de liste."), findsOneWidget);
      expect(find.byKey(const Key('createListEmpty')), findsOneWidget);
      expect(find.byKey(const Key('createListFab')), findsNothing);
      expect(find.byTooltip('Profil'), findsOneWidget);
      expect(lists.tokens, ['fresh-token']);
    });

    testWidgets(
      'the profile icon opens /profile with the name, account and sign-out',
      (tester) async {
        me.name = 'Marie';
        await pumpApp(tester);
        await tester.tap(find.byKey(const Key('profileButton')));
        await tester.pumpAndSettle();

        expect(location(tester), '/profile');
        expect(find.text('Nom affiché : Marie'), findsOneWidget);
        expect(find.text('Compte : marie@example.com'), findsOneWidget);
        expect(find.text('Se déconnecter'), findsOneWidget);
      },
    );

    testWidgets(
      'lists are shown oldest first, and tapping a row opens the list detail',
      (tester) async {
        lists.loads.add(ListsLoaded([_noel, _anniv]));
        wishes.detail = ListDetailLoaded(
          WishlistDetail(
            id: _noel.id,
            name: _noel.name,
            createdAt: _noel.createdAt,
            updatedAt: _noel.updatedAt,
            etag: _noel.etag,
            wishes: const [],
          ),
        );
        await pumpApp(tester);

        expect(shownNames(tester), ['No\u00EBl', 'Anniversaire']);
        expect(find.byKey(const Key('createListFab')), findsOneWidget);

        await tester.tap(find.text('No\u00EBl'));
        await tester.pumpAndSettle();
        expect(location(tester), '/lists/l-noel');
        expect(
          find.text("Cette liste n'a pas encore de souhait."),
          findsOneWidget,
        );
      },
    );

    testWidgets('a failed load says so, and retry loads again', (tester) async {
      lists.loads.addAll([
        const ListsLoadFailed(),
        ListsLoaded([_noel]),
      ]);
      await pumpApp(tester);

      expect(
        find.text('Impossible de charger tes listes. Réessaie.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Profil'), findsOneWidget);
      await tapText(tester, 'Réessayer');

      expect(find.text('No\u00EBl'), findsOneWidget);
    });

    testWidgets(
      'with 50 lists the create button is disabled and the limit is shown',
      (tester) async {
        lists.loads.add(
          ListsLoaded([for (var i = 0; i < 50; i++) _list('l$i', 'Liste $i')]),
        );
        await pumpApp(tester);

        final fab = tester.widget<FloatingActionButton>(
          find.byKey(const Key('createListFab')),
        );
        expect(fab.onPressed, isNull);
        await tester.scrollUntilVisible(
          find.text('Tu as déjà 50 listes.'),
          300,
        );
        expect(find.text('Tu as déjà 50 listes.'), findsOneWidget);
      },
    );

    testWidgets('401 on the lists signs out', (tester) async {
      lists.loads.add(const ListsLoadUnauthorized());
      await pumpApp(tester);

      expect(auth.signOuts, 1);
      expect(find.text('Se connecter'), findsOneWidget);
    });

    testWidgets('onboarding_required on the profile keeps onboarding routing', (
      tester,
    ) async {
      me.onboardingRequired = true;
      await pumpApp(tester);

      expect(location(tester), '/sign-up/finish');
      expect(lists.tokens, isEmpty);
    });

    testWidgets('onboarding_required on the lists applies onboarding routing', (
      tester,
    ) async {
      me.onboardingRequiredAfterFirstLoad = true;
      lists.loads.add(const ListsLoadOnboardingRequired());
      await pumpApp(tester);

      expect(location(tester), '/sign-up/finish');
      expect(
        find.text('Impossible de charger tes listes. Réessaie.'),
        findsNothing,
      );
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('offline with cached lists shows them read-only', (
      tester,
    ) async {
      lists.loads.add(ListsLoaded([_noel, _anniv]));
      await pumpApp(tester);

      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();

      expect(shownNames(tester), ['No\u00EBl', 'Anniversaire']);
      expect(
        find.text('Hors ligne : tes listes ne peuvent pas être modifiées.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FloatingActionButton>(
              find.byKey(const Key('createListFab')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.edit_outlined).first,
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets(
      'a failed refresh cannot erase lists when offline is detected',
      (tester) async {
        lists.loads.add(ListsLoaded([_noel]));
        await pumpApp(tester);
        lists.loads.add(const ListsLoadFailed());
        await container(tester).read(myListsProvider.notifier).refreshed();
        await tester.pumpAndSettle();
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        expect(shownNames(tester), ['No\u00EBl']);
        expect(
          find.text('Hors ligne : tes listes ne peuvent pas être modifiées.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('resuming while offline keeps the cached lists read-only', (
      tester,
    ) async {
      lists.loads.add(ListsLoaded([_noel, _anniv]));
      await pumpApp(tester);
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      lists.loads.add(const ListsLoadFailed());

      await resume(tester);

      expect(shownNames(tester), ['No\u00EBl', 'Anniversaire']);
      expect(
        find.text('Hors ligne : tes listes ne peuvent pas être modifiées.'),
        findsOneWidget,
      );
      expect(
        find.text('Impossible de charger tes listes. Réessaie.'),
        findsNothing,
      );
    });

    testWidgets('offline with nothing cached says the lists cannot be loaded', (
      tester,
    ) async {
      status = _Status(OfflineStatus.offline);
      lists.loads.add(const ListsLoadFailed());
      await pumpApp(tester);

      expect(
        find.text('Impossible de charger tes listes. Réessaie.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Profil'), findsOneWidget);
    });

    testWidgets('coming back online reloads the lists', (tester) async {
      lists.loads.addAll([
        ListsLoaded([_noel]),
        ListsLoaded([_noel, _anniv]),
      ]);
      await pumpApp(tester);
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();

      status.set(OfflineStatus.online);
      await tester.pumpAndSettle();

      expect(shownNames(tester), ['No\u00EBl', 'Anniversaire']);
      expect(lists.tokens, hasLength(2));
    });

    testWidgets(
      'after signing out, the next person does not see the previous lists',
      (tester) async {
        lists.loads.addAll([
          ListsLoaded([_noel]),
          ListsLoaded([_anniv]),
        ]);
        await pumpApp(tester);
        expect(find.text('No\u00EBl'), findsOneWidget);

        await tester.tap(find.byKey(const Key('profileButton')));
        await tester.pumpAndSettle();
        await tapText(tester, 'Se déconnecter');
        auth.signInAs('lucie@example.com');
        await tester.pumpAndSettle();

        expect(find.text('No\u00EBl'), findsNothing);
        expect(find.text('Anniversaire'), findsOneWidget);
      },
    );
  });

  group('create a list', () {
    testWidgets('creates the trimmed name, shows it and confirms', (
      tester,
    ) async {
      lists.creates.add(ListWritten(_noel));
      await pumpApp(tester);
      await openCreate(tester);

      expect(location(tester), '/lists/new');
      expect(find.text('Nouvelle liste'), findsOneWidget);
      await type(tester, '  No\u00EBl ');
      expect(find.text('4/80'), findsOneWidget);
      await submit(tester);

      expect(lists.created, ['No\u00EBl']);
      expect(location(tester), '/');
      expect(find.text('No\u00EBl'), findsOneWidget);
      expect(find.text('Liste créée.'), findsOneWidget);
      expect(shownNames(tester), ['No\u00EBl']);
    });

    testWidgets('a second list appears after the first', (tester) async {
      lists.loads.add(ListsLoaded([_noel]));
      lists.creates.add(ListWritten(_anniv));
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'Anniversaire');
      await submit(tester);

      expect(shownNames(tester), ['No\u00EBl', 'Anniversaire']);
    });

    testWidgets('client checks refuse a name without calling the API', (
      tester,
    ) async {
      await pumpApp(tester);
      await openCreate(tester);

      await type(tester, 'a' * 81);
      await submit(tester);
      expect(
        find.text('Le nom de la liste doit avoir au plus 80 caractères.'),
        findsOneWidget,
      );

      await type(tester, '   ');
      await submit(tester);
      expect(find.text('Entre un nom de liste.'), findsOneWidget);

      await type(tester, 'No\u00EBl\u202E');
      await submit(tester);
      expect(
        find.text('Ce nom contient des caractères qui ne sont pas permis.'),
        findsOneWidget,
      );
      expect(lists.created, isEmpty);
      expect(location(tester), '/lists/new');
    });

    testWidgets('80 characters are accepted', (tester) async {
      lists.creates.add(ListWritten(_list('l80', 'a' * 80)));
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'a' * 80);
      expect(find.text('80/80'), findsOneWidget);
      await submit(tester);

      expect(lists.created, ['a' * 80]);
    });

    testWidgets('a server 400 is shown under the field', (tester) async {
      lists.creates.add(const ListWriteInvalid('invalid_characters'));
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'No\u00EBl');
      await submit(tester);

      expect(
        find.text('Ce nom contient des caractères qui ne sont pas permis.'),
        findsOneWidget,
      );
      expect(location(tester), '/lists/new');
    });

    testWidgets('409 list_limit_reached says the limit is reached', (
      tester,
    ) async {
      lists.creates.add(const ListWriteLimitReached());
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'Une de trop');
      await submit(tester);

      expect(find.text('Tu as déjà 50 listes.'), findsOneWidget);
      expect(location(tester), '/lists/new');
    });

    testWidgets('a double tap sends one POST', (tester) async {
      lists.creates.add(ListWritten(_noel));
      lists.holdWrite = Completer<void>();
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'No\u00EBl');

      await tester.tap(find.byKey(const Key('submitListName')));
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('submitListName')),
        warnIfMissed: false,
      );
      await tester.pump();
      lists.holdWrite!.complete();
      await tester.pumpAndSettle();

      expect(lists.created, hasLength(1));
    });

    testWidgets('no response keeps the typed text and says so', (tester) async {
      lists.creates.add(const ListWriteFailed());
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'No\u00EBl');
      await submit(tester);

      expect(
        find.text("La liste n'a pas été enregistrée. Réessaie."),
        findsOneWidget,
      );
      expect(fieldText(tester), 'No\u00EBl');
    });

    testWidgets('offline, the keyboard done action creates nothing', (
      tester,
    ) async {
      lists.creates.add(ListWritten(_anniv));
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'Anniversaire');

      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('submitListName')))
            .onPressed,
        isNull,
      );
      await tester.showKeyboard(find.byKey(const Key('listName')));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(lists.created, isEmpty);
      expect(location(tester), '/lists/new');
      expect(fieldText(tester), 'Anniversaire');
    });

    testWidgets('going offline while fetching a token aborts list creation', (
      tester,
    ) async {
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'Anniversaire');
      auth.tokenGate = Completer<String>();
      await tester.tap(find.byKey(const Key('submitListName')));
      await tester.pump();
      status.set(OfflineStatus.offline);
      auth.tokenGate!.complete('fresh-token');
      await tester.pump();
      expect(lists.created, isEmpty);
      expect(fieldText(tester), 'Anniversaire');
    });

    testWidgets('cancel goes back to the lists without creating', (
      tester,
    ) async {
      await pumpApp(tester);
      await openCreate(tester);
      await tapText(tester, 'Annuler');

      expect(location(tester), '/');
      expect(lists.created, isEmpty);
    });

    testWidgets('403 onboarding_required goes back to / for the routing', (
      tester,
    ) async {
      lists.creates.add(const ListWriteOnboardingRequired());
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'No\u00EBl');
      me.onboardingRequired = true;
      await submit(tester);

      expect(location(tester), '/sign-up/finish');
    });

    testWidgets('401 signs out', (tester) async {
      lists.creates.add(const ListWriteUnauthorized());
      await pumpApp(tester);
      await openCreate(tester);
      await type(tester, 'No\u00EBl');
      await submit(tester);

      expect(auth.signOuts, 1);
      expect(find.text('Se connecter'), findsOneWidget);
    });
  });

  group('rename a list', () {
    setUp(() {
      lists.loads.add(ListsLoaded([_noel, _anniv]));
    });

    testWidgets('renames with the list etag, and the list keeps its place', (
      tester,
    ) async {
      lists.renames.add(
        ListWritten(_list('l-noel', 'No\u00EBl 2026', etag: '"l1-new"')),
      );
      await pumpApp(tester);
      await openRename(tester, _noel);

      expect(location(tester), '/lists/l-noel/rename');
      expect(find.text('Renommer la liste'), findsOneWidget);
      expect(fieldText(tester), 'No\u00EBl');
      await type(tester, 'No\u00EBl 2026');
      await submit(tester);

      expect(lists.renamed, [
        (listId: 'l-noel', ifMatch: '"l1-l-noel"', name: 'No\u00EBl 2026'),
      ]);
      expect(location(tester), '/');
      expect(shownNames(tester), ['No\u00EBl 2026', 'Anniversaire']);
      expect(find.text('Liste renommée.'), findsOneWidget);
    });

    testWidgets(
      '412 reloads, shows the current name and the conflict message',
      (tester) async {
        lists.renames.addAll([
          const ListWriteConflict(),
          ListWritten(_list('l-noel', 'No\u00EBl 2027', etag: '"l1-v3"')),
        ]);
        await pumpApp(tester);
        await openRename(tester, _noel);
        lists.loads.add(
          ListsLoaded([_list('l-noel', 'Fêtes', etag: '"l1-v2"'), _anniv]),
        );
        await type(tester, 'No\u00EBl 2026');
        await submit(tester);

        expect(
          find.text(
            'Cette liste a été modifiée ailleurs. Vérifie son nom et enregistre de nouveau.',
          ),
          findsOneWidget,
        );
        expect(fieldText(tester), 'Fêtes');
        expect(location(tester), '/lists/l-noel/rename');

        await type(tester, 'No\u00EBl 2027');
        await submit(tester);
        expect(lists.renamed.last.ifMatch, '"l1-v2"');
        expect(shownNames(tester), ['No\u00EBl 2027', 'Anniversaire']);
      },
    );

    testWidgets('412 when the list is gone goes back with a message', (
      tester,
    ) async {
      lists.renames.add(const ListWriteConflict());
      await pumpApp(tester);
      await openRename(tester, _noel);
      lists.loads.add(ListsLoaded([_anniv]));
      await submit(tester);

      expect(location(tester), '/');
      expect(find.text("Cette liste n'est plus disponible."), findsOneWidget);
      expect(shownNames(tester), ['Anniversaire']);
    });

    testWidgets('404 goes back to the lists with a message', (tester) async {
      lists.renames.add(const ListWriteNotFound());
      await pumpApp(tester);
      await openRename(tester, _noel);
      lists.loads.add(ListsLoaded([_anniv]));
      await submit(tester);

      expect(location(tester), '/');
      expect(find.text("Cette liste n'est plus disponible."), findsOneWidget);
      expect(shownNames(tester), ['Anniversaire']);
    });

    testWidgets('offline, the keyboard done action renames nothing', (
      tester,
    ) async {
      lists.renames.add(ListWritten(_list('l-noel', 'Fêtes')));
      await pumpApp(tester);
      await openRename(tester, _noel);
      await type(tester, 'Fêtes');

      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      await tester.showKeyboard(find.byKey(const Key('listName')));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(lists.renamed, isEmpty);
      expect(location(tester), '/lists/l-noel/rename');
    });

    testWidgets('a deep link to a list that is not loaded goes to /', (
      tester,
    ) async {
      await pumpApp(tester);
      container(tester).read(routerProvider).go('/lists/unknown/rename');
      await tester.pumpAndSettle();

      expect(location(tester), '/');
      expect(find.text('Mes listes'), findsOneWidget);
    });
  });

  group('signed out', () {
    testWidgets('the new routes go to /', (tester) async {
      auth = _FakeAuth(signedIn: false);
      await pumpApp(tester);
      for (final path in ['/profile', '/lists/new', '/lists/l-noel/rename']) {
        container(tester).read(routerProvider).go(path);
        await tester.pumpAndSettle();
        expect(location(tester), '/', reason: path);
        expect(find.text('Se connecter'), findsOneWidget);
      }
    });
  });
}

class _FakeAuth implements AuthGateway {
  _FakeAuth({required bool signedIn})
    : _user = signedIn ? const SignedInUser(email: _email) : null;

  SignedInUser? _user;
  final _changes = StreamController<SignedInUser?>.broadcast();
  var signOuts = 0;
  Completer<String>? tokenGate;

  void signInAs(String email) {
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
  String? name;
  bool onboardingRequired = false;

  bool onboardingRequiredAfterFirstLoad = false;
  var loads = 0;

  @override
  Future<MeLoadOutcome> get(String idToken) async {
    loads++;
    return onboardingRequired || (onboardingRequiredAfterFirstLoad && loads > 1)
        ? const MeLoadOnboardingRequired()
        : MeLoaded(
            MeProfile(
              id: 'abc',
              email: _email,
              displayName: name,
              etag: '"v1"',
            ),
          );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeLists implements ListsClient {
  final loads = <ListsLoadOutcome>[];
  ListsLoadOutcome? _last;
  final creates = <ListWriteOutcome>[];
  final renames = <ListWriteOutcome>[];
  final tokens = <String>[];
  final created = <String>[];
  final renamed = <({String listId, String ifMatch, String name})>[];
  Completer<void>? holdWrite;

  @override
  Future<ListsLoadOutcome> list(String idToken) async {
    tokens.add(idToken);
    if (loads.isNotEmpty) {
      _last = loads.removeAt(0);
    }
    return _last ?? const ListsLoaded([]);
  }

  Future<ListWriteOutcome> _next(List<ListWriteOutcome> outcomes) async {
    final hold = holdWrite;
    if (hold != null) {
      await hold.future;
    }
    return outcomes.isEmpty ? const ListWriteFailed() : outcomes.removeAt(0);
  }

  @override
  Future<ListWriteOutcome> create(String idToken, {required String name}) {
    created.add(name);
    return _next(creates);
  }

  @override
  Future<ListWriteOutcome> rename(
    String idToken,
    String listId, {
    required String ifMatch,
    required String name,
  }) {
    renamed.add((listId: listId, ifMatch: ifMatch, name: name));
    return _next(renames);
  }

  @override
  Future<ListDeleteOutcome> deleteList(
    String idToken,
    String listId, {
    String? ifMatch,
  }) async => const ListDeleteFailed();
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

class _Versions implements LegalVersionsSource {
  @override
  Future<LegalVersions> fetch() async =>
      const LegalVersions(termsVersion: 'v-test-1', privacyVersion: 'v-test-1');
}

class _NoBlock implements AgeBlockStore {
  @override
  Future<DateTime?> read() async => null;

  @override
  Future<void> write(DateTime until) async {}
}

class _Status extends OfflineStatusController {
  _Status(this.initial);

  final OfflineStatus initial;
  bool used = false;

  @override
  OfflineStatus build() => initial;

  void set(OfflineStatus status) => state = status;
}

class _FakeWishes implements WishesClient {
  ListDetailLoadOutcome detail = const ListDetailFailed();

  @override
  Future<ListDetailLoadOutcome> getDetail(
    String idToken,
    String listId,
  ) async => detail;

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
  }) async => const WishDeleteFailed();
}
