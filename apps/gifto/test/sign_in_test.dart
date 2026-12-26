import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/clock.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:material_ui/material_ui.dart';

const _email = 'marie@example.com';
const _signIn = 'Se connecter';
const _password = 'correct horse battery';
const _inboxTitle = 'Vérifie ta boîte courriel';
const _ageQuestion = 'Quel est ton mois et ton année de naissance?';
const _signUp = 'Créer un compte';
const _signOut = 'Se déconnecter';
const _homeAccount = 'Compte : marie@example.com';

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

  Future<void> pumpApp(WidgetTester tester) async {
    pinFrenchLocale(tester);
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

  Future<void> openSignIn(WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('signInStart')));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String email, String password) async {
    await tester.enterText(find.byKey(const Key('email')), email);
    await tester.enterText(find.byKey(const Key('password')), password);
  }

  Future<void> submitSignIn(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, _signIn));
    await tester.pumpAndSettle();
  }

  bool passwordObscured(WidgetTester tester) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('password')),
          matching: find.byType(EditableText),
        ),
      )
      .obscureText;

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(GiftoApp)));

  group('start screen', () {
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
      await openProfile(tester);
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

      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
      expect(find.text(_signIn), findsNothing);
    });
  });

  group('sign in with an email address and password', () {
    const invalid = 'Le courriel ou le mot de passe n\'est pas correct.';

    testWidgets('« Se connecter » opens the sign-in screen, without the age '
        'question', (tester) async {
      await openSignIn(tester);

      expect(find.widgetWithText(AppBar, _signIn), findsOneWidget);
      expect(find.byKey(const Key('email')), findsOneWidget);
      expect(find.byKey(const Key('password')), findsOneWidget);
      expect(find.text(_ageQuestion), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.text('Mot de passe oublié?'), findsNothing);
    });

    testWidgets('the password is hidden by default, and the toggle reveals '
        'it', (tester) async {
      await openSignIn(tester);

      expect(passwordObscured(tester), isTrue);
      await tester.tap(find.byTooltip('Afficher le mot de passe'));
      await tester.pumpAndSettle();
      expect(passwordObscured(tester), isFalse);
      await tester.tap(find.byTooltip('Masquer le mot de passe'));
      await tester.pumpAndSettle();
      expect(passwordObscured(tester), isTrue);
    });

    testWidgets('an empty email is refused before Firebase', (tester) async {
      await openSignIn(tester);

      await fill(tester, '   ', _password);
      await submitSignIn(tester);

      expect(find.text('Entre ton courriel.'), findsOneWidget);
      expect(auth.signIns, isEmpty);
    });

    testWidgets('an email that is not one is refused before Firebase', (
      tester,
    ) async {
      await openSignIn(tester);

      for (final email in ['marie', 'marie@', '@example.com']) {
        await fill(tester, email, _password);
        await submitSignIn(tester);
        expect(find.text('Ce courriel n\'est pas valide.'), findsOneWidget);
      }
      expect(auth.signIns, isEmpty);
    });

    testWidgets('an empty password is refused before Firebase', (tester) async {
      await openSignIn(tester);

      await fill(tester, _email, '');
      await submitSignIn(tester);

      expect(find.text('Entre ton mot de passe.'), findsOneWidget);
      expect(auth.signIns, isEmpty);
    });

    testWidgets('the right email and password sign in to the account, '
        'without asking the age or the legal texts again', (tester) async {
      await openSignIn(tester);

      await fill(tester, '  marie@example.com ', _password);
      await submitSignIn(tester);

      expect(auth.signIns, [(_email, _password)]);
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
      expect(find.text(_signOut), findsOneWidget);
      expect(find.text(_ageQuestion), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byKey(const Key('password')), findsNothing);
    });

    testWidgets('a short password is sent as is: the 12-character rule is '
        'for account creation', (tester) async {
      auth.signInOutcome = SignInOutcome.invalidCredentials;
      await openSignIn(tester);

      await fill(tester, _email, 'short');
      await submitSignIn(tester);

      expect(auth.signIns, [(_email, 'short')]);
    });

    testWidgets('a wrong password or an unknown email gets the same message, '
        'and the password is cleared', (tester) async {
      auth.signInOutcome = SignInOutcome.invalidCredentials;
      await openSignIn(tester);

      await fill(tester, _email, 'wrong password here');
      await submitSignIn(tester);

      expect(find.text(invalid), findsOneWidget);
      expect(find.text(_homeAccount), findsNothing);
      expect(find.byKey(const Key('email')), findsOneWidget);
      final password = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('password')),
          matching: find.byType(EditableText),
        ),
      );
      expect(password.controller.text, isEmpty);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('email')))
            .controller!
            .text,
        _email,
      );
    });

    const failures = {
      SignInOutcome.invalidEmail: 'Ce courriel n\'est pas valide.',
      SignInOutcome.tooManyRequests: 'Trop de tentatives. Réessaie plus tard.',
      SignInOutcome.networkFailed:
          'Pas de connexion. Vérifie ton réseau et réessaie.',
      SignInOutcome.failed: 'La connexion n\'a pas abouti. Réessaie.',
    };
    failures.forEach((outcome, message) {
      testWidgets('${outcome.name} shows its message and signs nobody in', (
        tester,
      ) async {
        auth.signInOutcome = outcome;
        await openSignIn(tester);

        await fill(tester, _email, _password);
        await submitSignIn(tester);

        expect(find.text(message), findsOneWidget);
        expect(find.text(_homeAccount), findsNothing);
      });
    });

    testWidgets('the error is announced to screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      auth.signInOutcome = SignInOutcome.invalidCredentials;
      await openSignIn(tester);

      await fill(tester, _email, _password);
      await submitSignIn(tester);

      expect(
        tester.getSemantics(find.text(invalid)),
        matchesSemantics(label: invalid, isLiveRegion: true),
      );
      handle.dispose();
    });

    testWidgets('while signing in, the button is disabled and a second tap '
        'does nothing', (tester) async {
      auth.holdSignIn = Completer<void>();
      await openSignIn(tester);
      await fill(tester, _email, _password);

      await tester.tap(find.widgetWithText(FilledButton, _signIn));
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(auth.signIns, hasLength(1));

      auth.holdSignIn!.complete();
      await tester.pumpAndSettle();
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
    });

    testWidgets('« Pas encore de compte? Créer un compte » opens the age '
        'screen', (tester) async {
      await openSignIn(tester);

      await tester.tap(find.text('Pas encore de compte? Créer un compte'));
      await tester.pumpAndSettle();

      expect(find.text(_ageQuestion), findsOneWidget);
    });

    testWidgets('Back returns to the start screen', (tester) async {
      await openSignIn(tester);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('signInStart')), findsOneWidget);
    });

    testWidgets('/connexion opened while signed in ends on home', (
      tester,
    ) async {
      auth = _FakeAuthGateway(user: const SignedInUser(email: _email))
        ..verified = true;
      await pumpApp(tester);
      container(tester).read(routerProvider).go('/connexion');
      await tester.pumpAndSettle();

      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
      expect(find.byKey(const Key('password')), findsNothing);
    });

    testWidgets('the sign-up message « Un compte existe déjà » offers '
        '« Se connecter », which opens sign-in', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text(_signUp));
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
      await fill(tester, _email, '123456789012');
      await tester.tap(find.text('Créer le compte'));
      await tester.pumpAndSettle();
      expect(
        find.text('Un compte existe déjà avec ce courriel. Connecte-toi.'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(TextButton, _signIn));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('password')), findsOneWidget);
      expect(find.widgetWithText(AppBar, _signIn), findsOneWidget);
    });
  });

  group('unfinished email sign-up resumed by signing in', () {
    const finishTitle = 'Termine la création de ton compte';
    const finishBody =
        'Ton adresse courriel est confirmée. Accepte la politique et les '
        'conditions pour terminer.';

    Future<void> signInUnverified(WidgetTester tester) async {
      auth.signInOutcome = SignInOutcome.signedInUnverified;
      await openSignIn(tester);
      await fill(tester, _email, _password);
      await submitSignIn(tester);
    }

    Future<void> verify(WidgetTester tester) async {
      auth.verified = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }

    Future<void> acceptAndContinue(WidgetTester tester) async {
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
    }

    Future<void> goTo(WidgetTester tester, String location) async {
      container(tester).read(routerProvider).go(location);
      await tester.pumpAndSettle();
    }

    testWidgets('an unverified email can sign in and lands on « Vérifie ta '
        'boîte courriel », with « Se déconnecter »', (tester) async {
      await signInUnverified(tester);

      expect(find.text(_inboxTitle), findsOneWidget);
      expect(find.text(_ageQuestion), findsNothing);
      expect(find.text(_signOut), findsOneWidget);
      expect(find.text('Renvoyer le courriel'), findsOneWidget);

      await tester.tap(find.text(_signOut));
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(find.byKey(const Key('signInStart')), findsOneWidget);
      expect(find.textContaining(_email), findsNothing);
    });

    testWidgets('« Renvoyer le courriel » sends it again, then waits 60 s', (
      tester,
    ) async {
      await signInUnverified(tester);

      await tester.tap(find.text('Renvoyer le courriel'));
      await tester.pumpAndSettle();
      expect(auth.resends, 1);
      final button = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Renvoyer le courriel'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(button.onPressed, isNull);

      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Renvoyer le courriel'));
      await tester.pumpAndSettle();
      expect(auth.resends, 2);
    });

    testWidgets('a failed resend says so', (tester) async {
      await signInUnverified(tester);
      auth.resendError = StateError('throttled');

      await tester.tap(find.text('Renvoyer le courriel'));
      await tester.pumpAndSettle();

      expect(
        find.text('L\'envoi n\'a pas abouti. Réessaie plus tard.'),
        findsOneWidget,
      );
    });

    testWidgets('once verified with no draft, « Termine la création de ton '
        'compte » asks the legal acceptance, not the age', (tester) async {
      await signInUnverified(tester);
      await verify(tester);

      expect(find.text(finishTitle), findsOneWidget);
      expect(find.text(finishBody), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);
      expect(find.text(_ageQuestion), findsNothing);
      expect(find.text(_signOut), findsOneWidget);
      expect(onboarding.calls, isEmpty);
    });

    testWidgets('accepting creates the profile with the attestation and the '
        'versions shown, then opens home', (tester) async {
      await signInUnverified(tester);
      await verify(tester);

      await acceptAndContinue(tester);

      expect(onboarding.calls, [
        (
          idToken: 'fresh-token',
          ageAttested14Plus: true,
          termsVersion: 'v-test-1',
          privacyVersion: 'v-test-1',
        ),
      ]);
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
      expect(find.text(_signOut), findsOneWidget);
    });

    testWidgets('« Continuer » waits for the checkbox', (tester) async {
      await signInUnverified(tester);
      await verify(tester);

      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(onboarding.calls, isEmpty);
      expect(find.text(finishTitle), findsOneWidget);
    });

    testWidgets('when the profile already exists (409 profile_exists), home '
        'opens', (tester) async {
      onboarding.outcomes = [OnboardingOutcome.alreadyExists];
      await signInUnverified(tester);
      await verify(tester);

      await acceptAndContinue(tester);

      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
    });

    testWidgets('outdated versions are loaded again and accepted again', (
      tester,
    ) async {
      onboarding.outcomes = [OnboardingOutcome.legalOutdated];
      await signInUnverified(tester);
      await verify(tester);
      final fetches = versions.fetches;

      await acceptAndContinue(tester);

      expect(find.text(finishTitle), findsOneWidget);
      expect(versions.fetches, fetches + 1);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

      await acceptAndContinue(tester);
      expect(onboarding.calls, hasLength(2));
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
    });

    testWidgets('403 email_unverified goes back to the verification screen', (
      tester,
    ) async {
      onboarding.outcomes = [OnboardingOutcome.emailUnverified];
      await signInUnverified(tester);
      await verify(tester);
      auth.verified = false;

      await acceptAndContinue(tester);

      expect(find.text(_inboxTitle), findsOneWidget);
    });

    testWidgets('401 signs out', (tester) async {
      onboarding.outcomes = [OnboardingOutcome.unauthorized];
      await signInUnverified(tester);
      await verify(tester);

      await acceptAndContinue(tester);

      expect(auth.signOuts, 1);
      expect(find.byKey(const Key('signInStart')), findsOneWidget);
    });

    testWidgets('a failed profile creation says so and can be retried', (
      tester,
    ) async {
      onboarding.outcomes = [OnboardingOutcome.failed];
      await signInUnverified(tester);
      await verify(tester);

      await acceptAndContinue(tester);

      expect(
        find.text('La création du compte n\'a pas abouti. Réessaie.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(onboarding.calls, hasLength(2));
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
    });

    testWidgets('« Se déconnecter » on the finish screen returns to the '
        'start screen', (tester) async {
      await signInUnverified(tester);
      await verify(tester);

      await tester.tap(find.text(_signOut));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('signInStart')), findsOneWidget);
    });

    testWidgets('/inscription/verification with a signed-in user and an '
        'empty draft stays there; signed out, it goes to the age screen', (
      tester,
    ) async {
      auth = _FakeAuthGateway(user: const SignedInUser(email: _email));
      await pumpApp(tester);
      await goTo(tester, '/inscription/verification');
      expect(find.text(_inboxTitle), findsOneWidget);

      auth = _FakeAuthGateway();
      await pumpApp(tester);
      await goTo(tester, '/inscription/verification');
      expect(find.text(_ageQuestion), findsOneWidget);
      expect(find.text(_inboxTitle), findsNothing);
    });

    testWidgets('/inscription/finaliser signed out goes to the start screen; '
        'signed in, it opens even with an empty draft', (tester) async {
      await pumpApp(tester);
      await goTo(tester, '/inscription/finaliser');
      expect(find.byKey(const Key('signInStart')), findsOneWidget);
      expect(find.text(finishTitle), findsNothing);

      auth = _FakeAuthGateway(user: const SignedInUser(email: _email));
      await pumpApp(tester);
      await goTo(tester, '/inscription/finaliser');
      expect(find.text(finishTitle), findsOneWidget);
    });

    testWidgets('/connexion opened while signed in with an unverified email '
        'ends on the verification screen', (tester) async {
      auth = _FakeAuthGateway(user: const SignedInUser(email: _email));
      await pumpApp(tester);
      await goTo(tester, '/connexion');

      expect(find.text(_inboxTitle), findsOneWidget);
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
  Future<SessionAccount?> currentAccount() async => _user == null
      ? null
      : const SessionAccount(emailVerified: true, providerIds: {'password'});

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
