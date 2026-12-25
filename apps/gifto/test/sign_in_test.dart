import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/clock.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:material_ui/material_ui.dart';

const _email = 'marie@example.com';
const _signIn = 'Se connecter';
const _signUp = 'Créer un compte';
const _signOut = 'Se déconnecter';
const _homeAccount = 'Compte : marie@example.com';

void main() {
  late _FakeAuthGateway auth;
  late _FakeOnboardingClient onboarding;
  late _FakeVersions versions;

  setUp(() {
    auth = _FakeAuthGateway();
    onboarding = _FakeOnboardingClient();
    versions = _FakeVersions();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      SessionScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(
            () => _FixedStatus(OfflineStatus.online),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 25, 12)),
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
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(GiftoApp)));

  group('US-GFT-45 start screen', () {
    testWidgets('a signed-out person is offered sign-in and sign-up', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(find.widgetWithText(FilledButton, _signIn), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, _signUp), findsOneWidget);
      expect(find.text(_signOut), findsNothing);
    });

    testWidgets('right after signing out, both are offered again', (
      tester,
    ) async {
      auth = _FakeAuthGateway(user: const SignedInUser(email: _email));
      await pumpApp(tester);
      expect(find.text(_homeAccount), findsOneWidget);

      await tester.tap(find.text(_signOut));
      await tester.pumpAndSettle();

      expect(find.text(_signIn), findsOneWidget);
      expect(find.text(_signUp), findsOneWidget);
      expect(find.textContaining(_email), findsNothing);
      expect(
        container(tester).read(signedInUserProvider),
        const AsyncData<SignedInUser?>(null),
      );
    });

    testWidgets('when the session cannot be read, the start screen says so '
        'and still offers sign-in, sign-up and sign-out', (tester) async {
      auth.sessionError = true;
      await pumpApp(tester);

      expect(find.text('Impossible de lire la session.'), findsOneWidget);
      expect(find.text(_signIn), findsOneWidget);
      expect(find.text(_signUp), findsOneWidget);
      expect(find.text(_signOut), findsOneWidget);

      await tester.tap(find.text(_signOut));
      await tester.pumpAndSettle();
      expect(auth.signOuts, 1);
    });

    testWidgets('a signed-in person still sees the account, not sign-in', (
      tester,
    ) async {
      auth = _FakeAuthGateway(user: const SignedInUser(email: _email));
      await pumpApp(tester);

      expect(find.text(_homeAccount), findsOneWidget);
      expect(find.text(_signIn), findsNothing);
    });
  });
}

/// Like Firebase: the current user on listen, then every change.
class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway({this._user});

  SignedInUser? _user;
  final _changes = StreamController<SignedInUser?>.broadcast();
  bool sessionError = false;
  var signOuts = 0;
  SignInOutcome signInOutcome = SignInOutcome.signedInVerified;
  final signIns = <(String, String)>[];
  Completer<void>? holdSignIn;
  bool verified = false;
  var resends = 0;
  Object? resendError;

  void _set(SignedInUser? user) {
    _user = user;
    _changes.add(user);
  }

  @override
  Stream<SignedInUser?> signedInUser() async* {
    if (sessionError) {
      yield* Stream<SignedInUser?>.error(StateError('session unreadable'));
      return;
    }
    yield _user;
    yield* _changes.stream;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    sessionError = false;
    _set(null);
  }

  @override
  Future<SignInOutcome> signIn({
    required String email,
    required String password,
  }) async {
    signIns.add((email, password));
    final hold = holdSignIn;
    if (hold != null) {
      await hold.future;
    }
    final outcome = signInOutcome;
    if (outcome == SignInOutcome.signedInVerified ||
        outcome == SignInOutcome.signedInUnverified) {
      verified = outcome == SignInOutcome.signedInVerified;
      _set(SignedInUser(email: email));
    }
    return outcome;
  }

  @override
  Future<bool> reloadEmailVerified() async => verified;

  @override
  Future<String> freshIdToken() async => 'fresh-token';

  @override
  Future<void> resendVerificationEmail() async {
    resends++;
    final error = resendError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<CreateAccountOutcome> createAccount({
    required String email,
    required String password,
  }) async => CreateAccountOutcome.emailAlreadyInUse;
}

class _FakeOnboardingClient implements OnboardingClient {
  final calls =
      <
        ({
          String idToken,
          bool ageAttested14Plus,
          String termsVersion,
          String privacyVersion,
        })
      >[];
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

  @override
  Future<LegalVersions> fetch() async {
    fetches++;
    return const LegalVersions(
      termsVersion: 'v-test-1',
      privacyVersion: 'v-test-1',
    );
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
