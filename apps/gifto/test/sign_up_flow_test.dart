import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/app.dart';
import 'package:gifto/core/clock.dart';
import 'package:gifto/core/config/site_config.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';

final _now = DateTime(2026, 12, 9, 15, 30);

const _underFourteenMessage =
    "Cette version de l'app n'offre pas de compte aux personnes de moins de "
    "14 ans. Un accès avec le consentement d'un parent ou tuteur est prévu "
    'plus tard.';

void main() {
  late _MemoryAgeBlockStore blockStore;
  late List<Uri> openedLinks;
  late Future<bool> Function() linkOutcome;
  late _FakeVersions versions;

  setUp(() {
    blockStore = _MemoryAgeBlockStore();
    openedLinks = [];
    linkOutcome = () async => true;
    versions = _FakeVersions();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    pinFrenchLocale(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(
            () => _FixedStatus(OfflineStatus.online),
          ),
          clockProvider.overrideWithValue(() => _now),
          ageBlockStoreProvider.overrideWithValue(blockStore),
          legalVersionsSourceProvider.overrideWithValue(versions),
          openLinkProvider.overrideWithValue((uri) async {
            openedLinks.add(uri);
            return linkOutcome();
          }),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> goTo(WidgetTester tester, String location) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GiftoApp)),
    );
    container.read(routerProvider).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> openAgeScreen(WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, Key dropdown, String item) async {
    await tester.tap(find.byKey(dropdown));
    await tester.pumpAndSettle();
    final menu = find.byType(Scrollable).last;
    final menuItem = find.descendant(of: menu, matching: find.text(item));
    await tester.scrollUntilVisible(menuItem, 48, scrollable: menu);
    await tester.ensureVisible(menuItem);
    await tester.pumpAndSettle();
    await tester.tap(menuItem);
    await tester.pumpAndSettle();
  }

  Future<void> answerAge(WidgetTester tester, String month, int year) async {
    await choose(tester, const Key('birthMonth'), month);
    await choose(tester, const Key('birthYear'), '$year');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
  }

  bool continueEnabled(WidgetTester tester) {
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Continuer'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    return button.onPressed != null;
  }

  group('age screen', () {
    testWidgets('asks month and year with no default and no threshold', (
      tester,
    ) async {
      await openAgeScreen(tester);

      expect(
        find.text('Quel est ton mois et ton année de naissance?'),
        findsOneWidget,
      );
      expect(find.text('Mois'), findsOneWidget);
      expect(find.text('Année'), findsOneWidget);
      expect(find.textContaining('14'), findsNothing);
      expect(continueEnabled(tester), isFalse);

      await choose(tester, const Key('birthMonth'), 'mars');
      expect(find.text('mars'), findsOneWidget);
      expect(continueEnabled(tester), isFalse);
    });

    testWidgets('offers the current year back to 120 years ago, no further', (
      tester,
    ) async {
      await openAgeScreen(tester);
      await tester.tap(find.byKey(const Key('birthYear')));
      await tester.pumpAndSettle();
      final menu = find.byType(Scrollable).last;
      Finder year(int value) =>
          find.descendant(of: menu, matching: find.text('$value'));

      expect(year(2026), findsOneWidget);
      await tester.scrollUntilVisible(year(1906), 480, scrollable: menu);
      expect(year(1906), findsOneWidget);
      await tester.drag(menu, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(year(1905), findsNothing);
      expect(year(2027), findsNothing);
    });

    testWidgets('under 14 sees the neutral message and no account step', (
      tester,
    ) async {
      await openAgeScreen(tester);
      await answerAge(tester, 'janvier', 2013);

      expect(find.text(_underFourteenMessage), findsOneWidget);
      expect(find.text('Politique de confidentialité'), findsNothing);
      expect(blockStore.until, _now.add(const Duration(hours: 24)));
    });

    testWidgets('a retry within 24 hours shows the same message', (
      tester,
    ) async {
      blockStore.until = _now.add(const Duration(hours: 1));
      await openAgeScreen(tester);

      expect(find.text(_underFourteenMessage), findsOneWidget);
      expect(find.byKey(const Key('birthMonth')), findsNothing);
    });

    testWidgets('after the block expires the question is asked again', (
      tester,
    ) async {
      blockStore.until = _now.subtract(const Duration(minutes: 1));
      await openAgeScreen(tester);

      expect(find.text(_underFourteenMessage), findsNothing);
      expect(find.byKey(const Key('birthMonth')), findsOneWidget);
    });

    testWidgets('an under-14 answer withdraws an earlier attestation', (
      tester,
    ) async {
      await openAgeScreen(tester);
      await answerAge(tester, 'mai', 1990);
      await goTo(tester, '/');
      await tester.tap(find.text('Créer un compte'));
      await tester.pumpAndSettle();
      await answerAge(tester, 'janvier', 2013);

      await goTo(tester, '/inscription/conditions');

      expect(find.text('Politique de confidentialité'), findsNothing);
      expect(find.text(_underFourteenMessage), findsOneWidget);
    });

    testWidgets('an unreadable device flag still asks the question', (
      tester,
    ) async {
      blockStore.failing = true;
      await openAgeScreen(tester);

      expect(find.byKey(const Key('birthMonth')), findsOneWidget);

      await answerAge(tester, 'janvier', 2013);
      expect(find.text(_underFourteenMessage), findsOneWidget);
    });

    testWidgets('14 or over goes on to the policy and terms', (tester) async {
      await openAgeScreen(tester);
      await answerAge(tester, 'décembre', 2012);

      expect(find.text('Politique de confidentialité'), findsOneWidget);
      expect(blockStore.until, isNull);
    });
  });

  group('policy and terms', () {
    Future<void> reachTerms(WidgetTester tester) async {
      await openAgeScreen(tester);
      await answerAge(tester, 'mai', 1990);
    }

    testWidgets('the privacy policy and the terms can be opened', (
      tester,
    ) async {
      await reachTerms(tester);

      await tester.tap(find.text('Politique de confidentialité'));
      await tester.tap(find.text("Conditions d'utilisation"));
      await tester.pump();

      expect(openedLinks, [
        Uri.parse('$siteBaseUrl/confidentialite'),
        Uri.parse('$siteBaseUrl/conditions'),
      ]);
    });

    testWidgets('a link that does not open says so', (tester) async {
      linkOutcome = () async => false;
      await reachTerms(tester);

      await tester.tap(find.text('Politique de confidentialité'));
      await tester.pumpAndSettle();

      expect(find.text("Impossible d'ouvrir le lien."), findsOneWidget);
    });

    testWidgets('a link opener that throws says so too', (tester) async {
      linkOutcome = () async => throw StateError('no browser');
      await reachTerms(tester);

      await tester.tap(find.text("Conditions d'utilisation"));
      await tester.pumpAndSettle();

      expect(find.text("Impossible d'ouvrir le lien."), findsOneWidget);
    });

    testWidgets('the versions are fetched when the screen opens', (
      tester,
    ) async {
      await reachTerms(tester);

      expect(versions.fetches, 1);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(continueEnabled(tester), isTrue);
    });

    testWidgets('if the versions cannot be fetched the box stays disabled', (
      tester,
    ) async {
      versions.failing = true;
      await reachTerms(tester);

      expect(
        find.text(
          'Impossible de charger la version de la politique et des conditions.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(Checkbox), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(continueEnabled(tester), isFalse);

      versions.failing = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(versions.fetches, 2);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(continueEnabled(tester), isTrue);
    });

    testWidgets('the account step needs the acknowledgement', (tester) async {
      await reachTerms(tester);
      expect(continueEnabled(tester), isFalse);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(continueEnabled(tester), isTrue);

      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.text('Courriel et mot de passe'), findsOneWidget);
    });

    testWidgets('the policy step cannot be reached without the age screen', (
      tester,
    ) async {
      await pumpApp(tester);
      await goTo(tester, '/inscription/conditions');

      expect(find.byKey(const Key('birthMonth')), findsOneWidget);
    });

    testWidgets('leaving sign-up forgets the attestation and the acceptance', (
      tester,
    ) async {
      await reachTerms(tester);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.text('Courriel et mot de passe'), findsOneWidget);

      await goTo(tester, '/');
      await goTo(tester, '/inscription/compte');

      expect(find.byKey(const Key('birthMonth')), findsOneWidget);
      expect(find.text('Courriel et mot de passe'), findsNothing);
    });

    testWidgets('the system Back out of sign-up forgets the attestation and '
        'the acceptance', (tester) async {
      await reachTerms(tester);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.text('Courriel et mot de passe'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(GiftoApp)),
      );

      // Android's Back button or gesture: the platform pops the route, which
      // does not go through the router's redirect.
      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(handled, isTrue);
      expect(find.text('Créer un compte'), findsOneWidget);
      final draft = container.read(signUpDraftProvider);
      expect(draft.ageAttested14Plus, isFalse);
      expect(draft.legalAccepted, isFalse);
      await goTo(tester, '/inscription/compte');
      expect(find.byKey(const Key('birthMonth')), findsOneWidget);
      expect(find.text('Courriel et mot de passe'), findsNothing);
    });

    testWidgets('the account step cannot be reached without both steps', (
      tester,
    ) async {
      await pumpApp(tester);
      await goTo(tester, '/inscription/compte');
      expect(find.byKey(const Key('birthMonth')), findsOneWidget);

      await answerAge(tester, 'mai', 1990);
      await goTo(tester, '/inscription/compte');
      expect(find.text('Politique de confidentialité'), findsOneWidget);
    });
  });
}

class _MemoryAgeBlockStore implements AgeBlockStore {
  DateTime? until;
  bool failing = false;

  @override
  Future<DateTime?> read() async {
    if (failing) throw StateError('storage unavailable');
    return until;
  }

  @override
  Future<void> write(DateTime value) async {
    if (failing) throw StateError('storage unavailable');
    until = value;
  }
}

class _FakeVersions implements LegalVersionsSource {
  int fetches = 0;
  bool failing = false;

  @override
  Future<LegalVersions> fetch() async {
    fetches++;
    if (failing) throw StateError('site unreachable');
    return const LegalVersions(
      termsVersion: 'v-test-1',
      privacyVersion: 'v-test-1',
    );
  }
}

class _FixedStatus extends OfflineStatusController {
  _FixedStatus(this._initial);

  final OfflineStatus _initial;

  @override
  OfflineStatus build() => _initial;
}
