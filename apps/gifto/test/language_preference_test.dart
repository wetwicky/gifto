import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/l10n/language_preference_store.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryLanguagePreferenceStore implements LanguagePreferenceStore {
  _MemoryLanguagePreferenceStore([this._stored]);

  Locale? _stored;

  @override
  Future<Locale?> read() async => _stored;

  @override
  Future<void> write(Locale locale) async {
    _stored = locale;
  }

  @override
  Future<void> clear() async {
    _stored = null;
  }
}

class _ThrowingLanguagePreferenceStore implements LanguagePreferenceStore {
  @override
  Future<Locale?> read() async => throw StateError('storage unavailable');

  @override
  Future<void> write(Locale locale) async {}

  @override
  Future<void> clear() async {}
}

class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway(this._user);

  SignedInUser? _user;

  @override
  Stream<SignedInUser?> watchUser() => Stream.value(_user);

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMeClient implements MeClient {
  @override
  Future<MeResult> fetch() async => const MeLoaded(
    profile: MeProfile(displayName: 'Alex'),
    etag: 'm1-etag',
  );

  @override
  Future<MeResult> updateDisplayName({
    required String displayName,
    String? ifMatch,
  }) => throw UnimplementedError();
}

class _FakeListsClient implements ListsClient {
  @override
  Future<ListsResult> fetchLists() async =>
      const ListsLoaded(lists: [], etag: 'l1-empty');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('LanguagePreferenceController and locale rendering', () {
    test('stores, updates, and clears explicit locale preference', () async {
      final store = _MemoryLanguagePreferenceStore();
      final controller = LanguagePreferenceController(
        store: store,
        initialLocale: null,
      );

      expect(controller.value, isNull);
      await controller.setLocale(const Locale('fr'));
      expect(controller.value, const Locale('fr'));
      expect(await store.read(), const Locale('fr'));

      await controller.setLocale(const Locale('xx'));
      expect(controller.value, const Locale('fr'));

      await controller.clear();
      expect(controller.value, isNull);
      expect(await store.read(), isNull);
    });

    test('readInitialLocalePreference ignores read errors', () async {
      final locale = await readInitialLocalePreference(
        _ThrowingLanguagePreferenceStore(),
      );
      expect(locale, isNull);
    });

    testWidgets('start screen renders English when platform locale is en-US', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      final en = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        SessionScope(
          overrides: [
            healthProbeProvider.overrideWith((ref) => const Stream.empty()),
            authGatewayProvider.overrideWithValue(_FakeAuthGateway(null)),
          ],
          child: const GiftoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(en.signInStart), findsOneWidget);
      expect(find.text(en.signUpStart), findsOneWidget);
    });

    testWidgets('start screen renders French when platform locale is fr-CA', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'CA')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      final fr = lookupAppLocalizations(const Locale('fr'));
      await tester.pumpWidget(
        SessionScope(
          overrides: [
            healthProbeProvider.overrideWith((ref) => const Stream.empty()),
            authGatewayProvider.overrideWithValue(_FakeAuthGateway(null)),
          ],
          child: const GiftoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(fr.signInStart), findsOneWidget);
      expect(find.text(fr.signUpStart), findsOneWidget);
    });

    testWidgets('explicit preference overrides platform and survives sign-out', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      final fr = lookupAppLocalizations(const Locale('fr'));
      final store = _MemoryLanguagePreferenceStore(const Locale('fr'));
      final controller = LanguagePreferenceController(
        store: store,
        initialLocale: const Locale('fr'),
      );
      final auth = _FakeAuthGateway(
        const SignedInUser(
          uid: 'u1',
          email: 'alex@example.com',
          emailVerified: true,
        ),
      );

      await tester.pumpWidget(
        LanguagePreferenceScope(
          controller: controller,
          child: SessionScope(
            overrides: [
              healthProbeProvider.overrideWith((ref) => const Stream.empty()),
              authGatewayProvider.overrideWithValue(auth),
              meClientProvider.overrideWithValue(_FakeMeClient()),
              listsClientProvider.overrideWithValue(_FakeListsClient()),
            ],
            child: const GiftoApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(fr.listsTitle), findsOneWidget);

      await tester.tap(find.byTooltip(fr.profileTooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.signOut));
      await tester.pumpAndSettle();

      expect(find.text(fr.signInStart), findsOneWidget);
      expect(find.text(fr.signUpStart), findsOneWidget);
      expect(controller.value, const Locale('fr'));
    });
  });
}
