import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:gifto/sign_up/age_block_store.dart';

const _email = 'marie@example.com';
const _signOut = 'Se déconnecter';
const _signUp = 'Créer un compte';
const _ageQuestion = 'Quel est ton mois et ton année de naissance?';

/// The account details and sign-out action live on the profile screen.
Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profileButton')));
  await tester.pumpAndSettle();
}

void main() {
  late _FakeAuthGateway auth;

  setUp(() => auth = _FakeAuthGateway(const SignedInUser(email: _email)));

  Future<void> pumpApp(WidgetTester tester) async {
    pinFrenchLocale(tester);
    await tester.pumpWidget(
      SessionScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(
            () => _FixedStatus(OfflineStatus.online),
          ),
          ageBlockStoreProvider.overrideWithValue(_NoBlock()),
          authGatewayProvider.overrideWithValue(auth),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(GiftoApp)));

  group('sign out', () {
    testWidgets('a signed-in person sees their account and a way to sign out', (
      tester,
    ) async {
      await pumpApp(tester);
      await openProfile(tester);

      expect(find.textContaining(_email), findsOneWidget);
      expect(find.text(_signOut), findsOneWidget);
      expect(find.text(_signUp), findsNothing);
    });

    testWidgets('after signing out, the start screen shows no account', (
      tester,
    ) async {
      await pumpApp(tester);

      await openProfile(tester);
      await tester.tap(find.text(_signOut));
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(find.textContaining(_email), findsNothing);
      expect(find.text(_signOut), findsNothing);
      expect(find.text(_signUp), findsOneWidget);
      expect(find.text('Se connecter'), findsOneWidget);
    });

    testWidgets('signing out drops everything the app kept in memory', (
      tester,
    ) async {
      await pumpApp(tester);
      container(tester).read(_loaded.notifier).keep("Marie's lists");

      await openProfile(tester);
      await tester.tap(find.text(_signOut));
      await tester.pumpAndSettle();

      expect(container(tester).read(_loaded), isNull);
    });

    for (final next in [
      const SignedInUser(email: 'other@example.com'),
      SignedInUser(email: _email),
      const SignedInUser(email: null),
      null,
    ]) {
      testWidgets(
        'external account change to ${next?.email} clears session data',
        (tester) async {
          await pumpApp(tester);
          container(tester).read(_loaded.notifier).keep("Marie's lists");
          auth.switchUser(next);
          await tester.pumpAndSettle();
          expect(container(tester).read(_loaded), isNull);
        },
      );
    }

    testWidgets('signing in preserves the current sign-up session', (
      tester,
    ) async {
      auth = _FakeAuthGateway(null);
      await pumpApp(tester);
      container(tester).read(_loaded.notifier).keep('sign-up draft');
      auth.switchUser(const SignedInUser(email: _email));
      await tester.pumpAndSettle();
      expect(container(tester).read(_loaded), 'sign-up draft');
    });

    testWidgets('signing out opens the start screen, even when the app was '
        'opened on another page', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/sign-up/age';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await pumpApp(tester);
      expect(find.text(_ageQuestion), findsOneWidget);
      container(tester).read(routerProvider).go('/');
      await tester.pumpAndSettle();

      await openProfile(tester);
      await tester.tap(find.text(_signOut));
      await tester.pumpAndSettle();

      expect(find.text(_signUp), findsOneWidget);
      expect(find.text(_ageQuestion), findsNothing);
    });

    testWidgets('a person who is not signed in is offered sign-in and '
        'sign-up', (tester) async {
      auth = _FakeAuthGateway(null);
      await pumpApp(tester);

      expect(find.text(_signUp), findsOneWidget);
      expect(find.text('Se connecter'), findsOneWidget);
      expect(find.text(_signOut), findsNothing);
    });
  });
}

/// Stands for anything a screen loads for the signed-in person.
final _loaded = NotifierProvider<_Loaded, String?>(_Loaded.new);

class _Loaded extends Notifier<String?> {
  @override
  String? build() => null;

  void keep(String value) => state = value;
}

/// Like Firebase: the current user on listen, then every change.
class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway(this._user);

  SignedInUser? _user;
  final _changes = StreamController<SignedInUser?>.broadcast();
  var signOuts = 0;

  void switchUser(SignedInUser? user) {
    _user = user;
    _changes.add(user);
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
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FixedStatus extends OfflineStatusController {
  _FixedStatus(this.status);

  final OfflineStatus status;

  @override
  OfflineStatus build() => status;
}

class _NoBlock implements AgeBlockStore {
  @override
  Future<DateTime?> read() async => null;

  @override
  Future<void> write(DateTime until) async {}
}
