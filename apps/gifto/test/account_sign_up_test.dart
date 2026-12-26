import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/clock.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:material_ui/material_ui.dart';

const _alreadyExists = 'Un compte existe déjà avec ce courriel. Connecte-toi.';
const _homeAccount = 'Compte : marie@example.com';
const _inboxTitle = 'Vérifie ta boîte courriel';
const _spamHint =
    "Le courriel vient d'une adresse gratuite : s'il n'arrive pas, "
    'regarde dans tes courriels indésirables.';

/// The account details and sign-out action live on the profile screen.
Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profileButton')));
  await tester.pumpAndSettle();
}

void main() {
  late _FakeAuthGateway auth;
  late _FakeOnboardingClient onboarding;
  late _FakeVersions versions;

  setUp(() {
    auth = _FakeAuthGateway();
    onboarding = _FakeOnboardingClient();
    versions = _FakeVersions();
  });

  Future<void> reachAccountStep(WidgetTester tester) async {
    pinFrenchLocale(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(
            () => _FixedStatus(OfflineStatus.online),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 9, 16)),
          ageBlockStoreProvider.overrideWithValue(_NoBlock()),
          openLinkProvider.overrideWithValue((uri) async => true),
          legalVersionsSourceProvider.overrideWithValue(versions),
          authGatewayProvider.overrideWithValue(auth),
          onboardingClientProvider.overrideWithValue(onboarding),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    for (final (key, item) in [
      (const Key('birthMonth'), 'mai'),
      (const Key('birthYear'), '1990'),
    ]) {
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      final menu = find.byType(Scrollable).last;
      final menuItem = find.descendant(of: menu, matching: find.text(item));
      await tester.scrollUntilVisible(menuItem, 48, scrollable: menu);
      await tester.pumpAndSettle();
      await tester.tap(menuItem);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(
    WidgetTester tester,
    String email,
    String password,
  ) async {
    await tester.enterText(find.byKey(const Key('email')), email);
    await tester.enterText(find.byKey(const Key('password')), password);
    await tester.tap(find.text('Créer le compte'));
    await tester.pumpAndSettle();
  }

  group('create an account with an email address', () {
    testWidgets('the account step asks for an email and a password', (
      tester,
    ) async {
      await reachAccountStep(tester);

      expect(find.text('Courriel et mot de passe'), findsOneWidget);
      expect(find.byKey(const Key('email')), findsOneWidget);
      expect(find.byKey(const Key('password')), findsOneWidget);
      expect(find.text('Au moins 12 caractères.'), findsOneWidget);
    });

    testWidgets('a password under 12 characters creates nothing', (
      tester,
    ) async {
      await reachAccountStep(tester);

      await submit(tester, 'marie@example.com', '12345678901');

      expect(
        find.text('Le mot de passe doit avoir au moins 12 caractères.'),
        findsOneWidget,
      );
      expect(auth.created, isEmpty);
    });

    testWidgets('a new email gets an account and the check-your-inbox step', (
      tester,
    ) async {
      await reachAccountStep(tester);

      await submit(tester, 'marie@example.com', '123456789012');

      expect(auth.created, [('marie@example.com', '123456789012')]);
      expect(find.text(_inboxTitle), findsOneWidget);
      expect(find.text(_spamHint), findsOneWidget);
      expect(onboarding.calls, isEmpty);
    });

    testWidgets('an email that has an account is told to sign in instead', (
      tester,
    ) async {
      auth.outcome = CreateAccountOutcome.emailAlreadyInUse;
      await reachAccountStep(tester);

      await submit(tester, 'marie@example.com', '123456789012');

      expect(find.text(_alreadyExists), findsOneWidget);
      expect(find.text(_inboxTitle), findsNothing);
    });

    testWidgets('until the email is verified, it checks again every 5 s', (
      tester,
    ) async {
      await reachAccountStep(tester);
      await submit(tester, 'marie@example.com', '123456789012');
      final checksBefore = auth.verificationChecks;

      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));

      expect(auth.verificationChecks, checksBefore + 2);
      expect(find.text(_inboxTitle), findsOneWidget);
      expect(onboarding.calls, isEmpty);
    });

    testWidgets('once verified, the profile is created and home opens', (
      tester,
    ) async {
      await reachAccountStep(tester);
      await submit(tester, 'marie@example.com', '123456789012');

      auth.verified = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(onboarding.calls, [
        (
          idToken: 'fresh-token',
          ageAttested14Plus: true,
          termsVersion: 'v-test-1',
          privacyVersion: 'v-test-1',
        ),
      ]);
      expect(find.text(_inboxTitle), findsNothing);
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(GiftoApp)),
      );
      container.read(routerProvider).go('/inscription/compte');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('birthMonth')), findsOneWidget);
    });

    testWidgets('outdated versions send the person back to read them again', (
      tester,
    ) async {
      onboarding.outcomes = [OnboardingOutcome.legalOutdated];
      await reachAccountStep(tester);
      await submit(tester, 'marie@example.com', '123456789012');

      versions.current = const LegalVersions(
        termsVersion: 'v-test-2',
        privacyVersion: 'v-test-2',
      );
      auth.verified = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.text('Politique et conditions'), findsOneWidget);
      expect(versions.fetches, 2);
      expect(auth.created, hasLength(1));

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.text(_inboxTitle), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(onboarding.calls.last.termsVersion, 'v-test-2');
      expect(onboarding.calls.last.privacyVersion, 'v-test-2');
      expect(auth.created, hasLength(1));
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
    });

    testWidgets('a failed profile creation says so and tries again', (
      tester,
    ) async {
      onboarding.outcomes = [OnboardingOutcome.failed];
      await reachAccountStep(tester);
      await submit(tester, 'marie@example.com', '123456789012');

      auth.verified = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'La création du compte n’a pas abouti. Nouvel essai bientôt.',
        ),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(onboarding.calls, hasLength(2));
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
    });
  });
}

typedef _OnboardingCall = ({
  String idToken,
  bool ageAttested14Plus,
  String termsVersion,
  String privacyVersion,
});

class _FakeAuthGateway implements AuthGateway {
  CreateAccountOutcome outcome = CreateAccountOutcome.created;
  final created = <(String, String)>[];
  bool verified = false;
  int verificationChecks = 0;
  SignedInUser? _user;
  final _changes = StreamController<SignedInUser?>.broadcast();

  @override
  Future<CreateAccountOutcome> createAccount({
    required String email,
    required String password,
  }) async {
    created.add((email, password));
    if (outcome == CreateAccountOutcome.created) {
      // Like Firebase, a created account is signed in.
      _user = SignedInUser(email: email);
      _changes.add(_user);
    }
    return outcome;
  }

  @override
  Stream<SignedInUser?> signedInUser() async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  Future<void> signOut() => throw UnimplementedError();

  @override
  Future<bool> reloadEmailVerified() async {
    verificationChecks++;
    return verified;
  }

  @override
  Future<String> freshIdToken() async => 'fresh-token';

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeOnboardingClient implements OnboardingClient {
  final calls = <_OnboardingCall>[];
  List<OnboardingOutcome> outcomes = [];

  @override
  Future<OnboardingOutcome> submit({
    required String idToken,
    required bool ageAttested14Plus,
    required String termsVersion,
    required String privacyVersion,
  }) async {
    calls.add((
      idToken: idToken,
      ageAttested14Plus: ageAttested14Plus,
      termsVersion: termsVersion,
      privacyVersion: privacyVersion,
    ));
    return outcomes.isEmpty ? OnboardingOutcome.created : outcomes.removeAt(0);
  }
}

class _FakeVersions implements LegalVersionsSource {
  int fetches = 0;
  LegalVersions current = const LegalVersions(
    termsVersion: 'v-test-1',
    privacyVersion: 'v-test-1',
  );

  @override
  Future<LegalVersions> fetch() async {
    fetches++;
    return current;
  }
}

class _NoBlock implements AgeBlockStore {
  @override
  Future<DateTime?> read() async => null;

  @override
  Future<void> write(DateTime value) async {}
}

class _FixedStatus extends OfflineStatusController {
  _FixedStatus(this._initial);

  final OfflineStatus _initial;

  @override
  OfflineStatus build() => _initial;
}
