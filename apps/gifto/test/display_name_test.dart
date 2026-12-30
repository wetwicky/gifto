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
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:material_ui/material_ui.dart';

const _email = 'marie@example.com';
const _homeAccount = 'Compte : marie@example.com';
const _signOut = 'Se déconnecter';
const _finishTitle = 'Termine la création de ton compte';
const _verifyTitle = 'Vérifie ta boîte courriel';

MeProfile _profile(String? name, {String etag = '"v1"', String? currency}) =>
    MeProfile(
      id: 'abc',
      email: _email,
      displayName: name,
      etag: etag,
      defaultCurrency: currency,
    );

/// The display name, account details, and sign-out action live on the profile screen.
Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profileButton')));
  await tester.pumpAndSettle();
}

void main() {
  late _FakeAuth auth;
  late _FakeMe me;
  late _FakeOnboarding onboarding;
  late _Status status;
  late _FakeCurrency currency;

  setUp(() {
    auth = _FakeAuth(signedIn: true);
    me = _FakeMe();
    onboarding = _FakeOnboarding();
    status = _Status(OfflineStatus.online);
    currency = _FakeCurrency();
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
          onboardingClientProvider.overrideWithValue(onboarding),
          meClientProvider.overrideWithValue(me),
          currencyClientProvider.overrideWithValue(currency),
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

  Future<void> openEditor(WidgetTester tester, String button) async {
    await openProfile(tester);
    await tester.tap(find.text(button));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('displayName')), text);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();
  }

  group('home profile routing', () {
    testWidgets('sets and changes the default currency', (tester) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      currency.saves.addAll([
        MeSaved(_profile('Marie', etag: '"v2"', currency: 'CAD')),
        MeSaved(_profile('Marie', etag: '"v3"', currency: 'EUR')),
      ]);
      await pumpApp(tester);
      await openProfile(tester);
      expect(find.text('Aucune devise par défaut'), findsOneWidget);
      await tester.tap(find.byKey(const Key('editCurrency')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('currencyCode')), 'cad');
      await tester.tap(find.byKey(const Key('saveCurrency')));
      await tester.pumpAndSettle();
      expect(find.text('Devise par défaut : CAD'), findsOneWidget);
      await tester.tap(find.byKey(const Key('editCurrency')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('currencyCode')), 'EUR');
      await tester.tap(find.byKey(const Key('saveCurrency')));
      await tester.pumpAndSettle();
      expect(find.text('Devise par défaut : EUR'), findsOneWidget);
      expect(currency.updates, [
        (ifMatch: '"v1"', currency: 'CAD'),
        (ifMatch: '"v2"', currency: 'EUR'),
      ]);
    });

    testWidgets(
      'currency editing rejects invalid input and is disabled offline',
      (tester) async {
        me.loads.add(MeLoaded(_profile('Marie')));
        currency.saves.add(const MeSaveInvalid('invalid_currency'));
        await pumpApp(tester);
        await openProfile(tester);
        await tester.tap(find.byKey(const Key('editCurrency')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('currencyCode')), 'ZZZ');
        await tester.tap(find.byKey(const Key('saveCurrency')));
        await tester.pumpAndSettle();
        expect(
          find.text('Entre un code de devise valide à trois lettres.'),
          findsOneWidget,
        );
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('currencyCode')), 'CAD');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(currency.updates, hasLength(1));
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('saveCurrency')))
              .onPressed,
          isNull,
        );
      },
    );

    testWidgets(
      'currency save aborts if connectivity drops during token refresh',
      (tester) async {
        me.loads.add(MeLoaded(_profile('Marie')));
        await pumpApp(tester);
        await openProfile(tester);
        await tester.tap(find.byKey(const Key('editCurrency')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('currencyCode')), 'CAD');
        auth.tokenGate = Completer<String>();
        await tester.tap(find.byKey(const Key('saveCurrency')));
        await tester.pump();
        status.set(OfflineStatus.offline);
        auth.tokenGate!.complete('fresh-token');
        await tester.pumpAndSettle();
        expect(currency.updates, isEmpty);
        expect(find.byKey(const Key('currencyCode')), findsOneWidget);
        status.set(OfflineStatus.online);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('saveCurrency')))
              .onPressed,
          isNotNull,
        );
      },
    );

    testWidgets('open display name editor cannot save offline', (tester) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');
      await type(tester, 'Marie Nouvelle');
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('saveDisplayName')))
            .onPressed,
        isNull,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(me.updates, isEmpty);
    });

    testWidgets(
      'display name save aborts if connectivity drops during token refresh',
      (tester) async {
        me.loads.add(MeLoaded(_profile('Marie')));
        await pumpApp(tester);
        await openEditor(tester, 'Modifier le nom');
        await type(tester, 'Marie Nouvelle');
        auth.tokenGate = Completer<String>();
        await tester.tap(find.byKey(const Key('saveDisplayName')));
        await tester.pump();
        status.set(OfflineStatus.offline);
        auth.tokenGate!.complete('fresh-token');
        await tester.pumpAndSettle();
        expect(me.updates, isEmpty);
        status.set(OfflineStatus.online);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('saveDisplayName')))
              .onPressed,
          isNotNull,
        );
      },
    );

    testWidgets('currency conflict reloads the ETag before retrying', (
      tester,
    ) async {
      me.loads.addAll([
        MeLoaded(_profile('Marie', etag: '"v1"')),
        MeLoaded(_profile('Marie', etag: '"v2"', currency: 'EUR')),
      ]);
      currency.saves.addAll([
        const MeSaveConflict(),
        MeSaved(_profile('Marie', etag: '"v3"', currency: 'CAD')),
      ]);
      await pumpApp(tester);
      await openProfile(tester);
      await tester.tap(find.byKey(const Key('editCurrency')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('currencyCode')), 'CAD');
      await tester.tap(find.byKey(const Key('saveCurrency')));
      await tester.pumpAndSettle();
      expect(
        find.text('Ton profil a changé. Vérifie la devise et réessaie.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('saveCurrency')));
      await tester.pumpAndSettle();
      expect(find.text('Devise par défaut : CAD'), findsOneWidget);
      expect(currency.updates, [
        (ifMatch: '"v1"', currency: 'CAD'),
        (ifMatch: '"v2"', currency: 'CAD'),
      ]);
    });

    testWidgets('shows the display name and a way to change it', (
      tester,
    ) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      await pumpApp(tester);

      await openProfile(tester);
      expect(find.text('Nom affiché : Marie'), findsOneWidget);
      expect(find.text('Modifier le nom'), findsOneWidget);
      expect(find.text(_homeAccount), findsOneWidget);
      expect(me.getTokens, ['fresh-token']);
    });

    testWidgets(
      'without a display name, offers to add one and keeps the email',
      (tester) async {
        me.loads.add(MeLoaded(_profile(null)));
        await pumpApp(tester);

        await openProfile(tester);
        expect(find.text('Aucun nom affiché'), findsOneWidget);
        expect(find.text('Ajouter un nom'), findsOneWidget);
        expect(find.text(_homeAccount), findsOneWidget);
      },
    );

    testWidgets('keeps the profile in memory between visits to home', (
      tester,
    ) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(find.text('Nom affiché : Marie'), findsOneWidget);
      expect(me.getTokens, hasLength(1));
    });

    testWidgets('a failed load says so, and retry loads again', (tester) async {
      me.loads.addAll([const MeLoadFailed(), MeLoaded(_profile('Marie'))]);
      await pumpApp(tester);

      expect(
        find.text('Impossible de charger ton profil. Réessaie.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      await openProfile(tester);
      expect(find.text('Nom affiché : Marie'), findsOneWidget);
    });

    testWidgets('401 signs out and shows the start screen', (tester) async {
      me.loads.add(const MeLoadUnauthorized());
      await pumpApp(tester);

      expect(auth.signOuts, 1);
      expect(find.text('Se connecter'), findsOneWidget);
    });

    testWidgets('offline with a cached profile shows it and disables editing', (
      tester,
    ) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      await pumpApp(tester);

      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();

      await openProfile(tester);
      expect(find.text('Nom affiché : Marie'), findsOneWidget);
      final edit = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Modifier le nom'),
      );
      expect(edit.onPressed, isNull);
      expect(
        find.text('Hors ligne : le nom ne peut pas être modifié.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'a failed refresh restores the profile when offline is detected',
      (tester) async {
        me.loads.add(MeLoaded(_profile('Marie')));
        await pumpApp(tester);
        me.loads.add(const MeLoadFailed());
        await container(tester).read(meProfileProvider.notifier).reload();
        await tester.pumpAndSettle();
        status.set(OfflineStatus.offline);
        await tester.pumpAndSettle();
        await openProfile(tester);
        expect(find.text('Nom affiché : Marie'), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(
                find.widgetWithText(TextButton, 'Modifier le nom'),
              )
              .onPressed,
          isNull,
        );
      },
    );

    testWidgets('coming back online reloads the profile', (tester) async {
      me.loads.addAll([
        MeLoaded(_profile('Marie')),
        MeLoaded(_profile('Lucie')),
      ]);
      await pumpApp(tester);
      status.set(OfflineStatus.offline);
      await tester.pumpAndSettle();

      status.set(OfflineStatus.online);
      await tester.pumpAndSettle();

      await openProfile(tester);
      expect(find.text('Nom affiché : Lucie'), findsOneWidget);
      expect(me.getTokens, hasLength(2));
    });

    testWidgets(
      'offline with nothing cached says the profile cannot be loaded',
      (tester) async {
        status = _Status(OfflineStatus.offline);
        me.loads.add(const MeLoadFailed());
        await pumpApp(tester);

        expect(
          find.text('Impossible de charger ton profil. Réessaie.'),
          findsOneWidget,
        );
        await openProfile(tester);
        expect(find.text(_homeAccount), findsOneWidget);
        expect(find.text(_signOut), findsOneWidget);
      },
    );

    testWidgets(
      'after signing out, the next person does not see the previous name',
      (tester) async {
        me.loads.addAll([
          MeLoaded(_profile('Marie')),
          MeLoaded(_profile('Lucie')),
        ]);
        await pumpApp(tester);
        await openProfile(tester);
        expect(find.text('Nom affiché : Marie'), findsOneWidget);

        await tester.tap(find.text(_signOut));
        await tester.pumpAndSettle();
        auth.signInAs('lucie@example.com');
        await tester.pumpAndSettle();
        await openProfile(tester);

        expect(find.text('Nom affiché : Marie'), findsNothing);
        expect(find.text('Nom affiché : Lucie'), findsOneWidget);
      },
    );
  });

  group('edit the display name', () {
    testWidgets(
      'saves the trimmed name with the loaded ETag and shows it on home',
      (tester) async {
        me.loads.add(MeLoaded(_profile('Marie')));
        me.saves.add(MeSaved(_profile('Lucie Roy', etag: '"v2"')));
        await pumpApp(tester);
        await openEditor(tester, 'Modifier le nom');

        expect(location(tester), '/profile/display-name');
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('displayName')))
              .controller!
              .text,
          'Marie',
        );
        await type(tester, '  Lucie Roy ');
        expect(find.text('9/50'), findsOneWidget);
        await save(tester);

        expect(me.updates, [(ifMatch: '"v1"', displayName: 'Lucie Roy')]);
        expect(location(tester), '/profile');
        expect(find.text('Nom affiché : Lucie Roy'), findsOneWidget);
        expect(find.text('Nom affiché enregistré.'), findsOneWidget);
      },
    );

    testWidgets('adding a first name starts from an empty field', (
      tester,
    ) async {
      me.loads.add(MeLoaded(_profile(null)));
      await pumpApp(tester);
      await openEditor(tester, 'Ajouter un nom');

      expect(
        tester
            .widget<TextField>(find.byKey(const Key('displayName')))
            .controller!
            .text,
        '',
      );
    });

    testWidgets('client checks refuse a name without calling the API', (
      tester,
    ) async {
      me.loads.add(MeLoaded(_profile(null)));
      await pumpApp(tester);
      await openEditor(tester, 'Ajouter un nom');

      await type(tester, 'a' * 51);
      await save(tester);
      expect(
        find.text('Le nom affiché doit avoir au plus 50 caractères.'),
        findsOneWidget,
      );

      await type(tester, '   ');
      await save(tester);
      expect(find.text('Entre un nom affiché.'), findsOneWidget);

      await type(tester, 'Marie\u202E');
      await save(tester);
      expect(
        find.text('Ce nom contient des caractères qui ne sont pas permis.'),
        findsOneWidget,
      );

      expect(me.updates, isEmpty);
    });

    testWidgets('50 decomposed accents are accepted', (tester) async {
      me.loads.add(MeLoaded(_profile(null)));
      me.saves.add(MeSaved(_profile('é' * 50, etag: '"v2"')));
      await pumpApp(tester);
      await openEditor(tester, 'Ajouter un nom');

      await type(tester, 'e\u0301' * 50);
      expect(find.text('50/50'), findsOneWidget);
      await save(tester);

      expect(me.updates, hasLength(1));
    });

    testWidgets('a server 400 is shown under the field', (tester) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      me.saves.add(const MeSaveInvalid('invalid_characters'));
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');
      await save(tester);

      expect(
        find.text('Ce nom contient des caractères qui ne sont pas permis.'),
        findsOneWidget,
      );
      expect(location(tester), '/profile/display-name');
    });

    testWidgets('412 reloads the stored name and asks to check it', (
      tester,
    ) async {
      me.loads.addAll([
        MeLoaded(_profile('Marie')),
        MeLoaded(_profile('Lucie', etag: '"v3"')),
      ]);
      me.saves.addAll([
        const MeSaveConflict(),
        MeSaved(_profile('Anne', etag: '"v4"')),
      ]);
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');
      await type(tester, 'Anne');
      await save(tester);

      expect(
        find.text(
          'Ton nom a été modifié ailleurs. Vérifie-le et enregistre de nouveau.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('displayName')))
            .controller!
            .text,
        'Lucie',
      );

      await save(tester);
      expect(me.updates.last, (ifMatch: '"v3"', displayName: 'Lucie'));
    });

    testWidgets('a double tap sends one PATCH', (tester) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      me.saves.add(MeSaved(_profile('Marie', etag: '"v2"')));
      me.holdSave = Completer<void>();
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');

      await tester.tap(find.byKey(const Key('saveDisplayName')));
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('saveDisplayName')),
        warnIfMissed: false,
      );
      await tester.pump();
      me.holdSave!.complete();
      await tester.pumpAndSettle();

      expect(me.updates, hasLength(1));
    });

    testWidgets('a save that gets no response keeps the typed text', (
      tester,
    ) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      me.saves.add(const MeSaveFailed());
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');
      await type(tester, 'Lucie');
      await save(tester);

      expect(
        find.text("Le nom n'a pas été enregistré. Réessaie."),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('displayName')))
            .controller!
            .text,
        'Lucie',
      );
    });

    testWidgets('403 onboarding_required on save goes back to home', (
      tester,
    ) async {
      me.loads.addAll([
        MeLoaded(_profile('Marie')),
        const MeLoadOnboardingRequired(),
      ]);
      me.saves.add(const MeSaveOnboardingRequired());
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');
      await save(tester);

      expect(location(tester), '/sign-up/finish');
    });

    testWidgets('401 on save signs out', (tester) async {
      me.loads.add(MeLoaded(_profile('Marie')));
      me.saves.add(const MeSaveUnauthorized());
      await pumpApp(tester);
      await openEditor(tester, 'Modifier le nom');
      await save(tester);

      expect(auth.signOuts, 1);
      expect(find.text('Se connecter'), findsOneWidget);
    });

    testWidgets('/profile/display-name signed out goes home', (tester) async {
      auth = _FakeAuth(signedIn: false);
      await pumpApp(tester);
      container(tester).read(routerProvider).go('/profile/display-name');
      await tester.pumpAndSettle();

      expect(location(tester), '/');
      expect(find.text('Se connecter'), findsOneWidget);
    });
  });

  group('onboarding_required', () {
    testWidgets(
      'a verified password account finishes its sign-up, then sees home',
      (tester) async {
        me.loads.addAll([
          const MeLoadOnboardingRequired(),
          MeLoaded(_profile(null)),
        ]);
        await pumpApp(tester);

        expect(location(tester), '/sign-up/finish');
        expect(find.text(_finishTitle), findsOneWidget);

        await tester.tap(find.byType(CheckboxListTile));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
        await tester.pumpAndSettle();

        expect(location(tester), '/');
        await openProfile(tester);
        expect(find.text('Aucun nom affiché'), findsOneWidget);
        expect(me.getTokens, hasLength(2));
      },
    );

    testWidgets('an unverified email goes to the verification screen', (
      tester,
    ) async {
      auth.emailVerified = false;
      me.loads.add(const MeLoadOnboardingRequired());
      await pumpApp(tester);

      expect(location(tester), '/sign-up/verify-email');
      expect(find.text(_verifyTitle), findsOneWidget);
    });

    testWidgets('a Google-only account stays on home', (tester) async {
      auth.providerIds = {'google.com'};
      me.loads.add(const MeLoadOnboardingRequired());
      await pumpApp(tester);

      expect(location(tester), '/');
      await openProfile(tester);
      expect(find.text(_homeAccount), findsOneWidget);
      expect(find.text(_signOut), findsOneWidget);
    });

    testWidgets(
      'a second onboarding_required in a row shows retry instead of looping',
      (tester) async {
        me.loads.addAll([
          const MeLoadOnboardingRequired(),
          const MeLoadOnboardingRequired(),
        ]);
        onboarding.outcome = OnboardingOutcome.alreadyExists;
        await pumpApp(tester);
        expect(location(tester), '/sign-up/finish');

        await tester.tap(find.byType(CheckboxListTile));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
        await tester.pumpAndSettle();

        expect(location(tester), '/');
        expect(
          find.text('Impossible de charger ton profil. Réessaie.'),
          findsOneWidget,
        );
      },
    );
  });
}

class _FakeAuth implements AuthGateway {
  _FakeAuth({required bool signedIn})
    : _user = signedIn ? const SignedInUser(email: _email) : null;

  SignedInUser? _user;
  final _changes = StreamController<SignedInUser?>.broadcast();
  var signOuts = 0;
  bool emailVerified = true;
  Set<String> providerIds = {'password'};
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
  Future<String> freshIdToken() async => tokenGate?.future ?? 'fresh-token';

  @override
  Future<SessionAccount?> currentAccount() async => _user == null
      ? null
      : SessionAccount(emailVerified: emailVerified, providerIds: providerIds);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeMe implements MeClient {
  final loads = <MeLoadOutcome>[];
  final saves = <MeSaveOutcome>[];
  final getTokens = <String>[];
  final updates = <({String ifMatch, String displayName})>[];
  Completer<void>? holdSave;

  @override
  Future<MeLoadOutcome> get(String idToken) async {
    getTokens.add(idToken);
    return loads.length > 1 ? loads.removeAt(0) : loads.single;
  }

  @override
  Future<MeSaveOutcome> update(
    String idToken, {
    required String ifMatch,
    required String displayName,
  }) async {
    updates.add((ifMatch: ifMatch, displayName: displayName));
    final hold = holdSave;
    if (hold != null) {
      await hold.future;
    }
    return saves.isEmpty ? const MeSaveFailed() : saves.removeAt(0);
  }
}

class _FakeCurrency implements CurrencyClient {
  final saves = <MeSaveOutcome>[];
  final updates = <({String ifMatch, String currency})>[];

  @override
  Future<MeSaveOutcome> update(
    String idToken, {
    required String ifMatch,
    required String currency,
  }) async {
    updates.add((ifMatch: ifMatch, currency: currency));
    return saves.isEmpty ? const MeSaveFailed() : saves.removeAt(0);
  }
}

class _FakeOnboarding implements OnboardingClient {
  OnboardingOutcome outcome = OnboardingOutcome.created;

  @override
  Future<OnboardingOutcome> submit({
    required String idToken,
    required bool ageAttested14Plus,
    required String termsVersion,
    required String privacyVersion,
  }) async => outcome;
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
