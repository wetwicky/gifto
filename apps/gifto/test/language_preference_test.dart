import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/l10n/language_preference_store.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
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

class _FixedStatus extends OfflineStatusController {
  _FixedStatus(this._status);
  final OfflineStatus _status;
  @override
  OfflineStatus build() => _status;
}

class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway(this._user);

  SignedInUser? _user;
  final _controller = StreamController<SignedInUser?>.broadcast();

  @override
  Stream<SignedInUser?> signedInUser() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<String> freshIdToken() async => 'fake-token';

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMeClient implements MeClient {
  @override
  Future<MeLoadOutcome> get(String idToken) async => const MeLoaded(
    MeProfile(
      id: 'u1',
      email: 'alex@example.com',
      displayName: 'Alex',
      etag: 'm1-etag',
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeListsClient implements ListsClient {
  @override
  Future<ListsLoadOutcome> list(String idToken) async => const ListsLoaded([]);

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
            healthProbeProvider.overrideWith((ref) {}),
            offlineStatusProvider.overrideWith(
              () => _FixedStatus(OfflineStatus.online),
            ),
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
            healthProbeProvider.overrideWith((ref) {}),
            offlineStatusProvider.overrideWith(
              () => _FixedStatus(OfflineStatus.online),
            ),
            authGatewayProvider.overrideWithValue(_FakeAuthGateway(null)),
          ],
          child: const GiftoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(fr.signInStart), findsOneWidget);
      expect(find.text(fr.signUpStart), findsOneWidget);
    });

    testWidgets(
      'explicit preference overrides platform and survives sign-out',
      (tester) async {
        tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);

        final fr = lookupAppLocalizations(const Locale('fr'));
        final store = _MemoryLanguagePreferenceStore(const Locale('fr'));
        final controller = LanguagePreferenceController(
          store: store,
          initialLocale: const Locale('fr'),
        );
        final auth = _FakeAuthGateway(
          const SignedInUser(email: 'alex@example.com'),
        );

        await tester.pumpWidget(
          LanguagePreferenceScope(
            controller: controller,
            child: SessionScope(
              overrides: [
                healthProbeProvider.overrideWith((ref) {}),
                offlineStatusProvider.overrideWith(
                  () => _FixedStatus(OfflineStatus.online),
                ),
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

        await tester.tap(find.byKey(const Key('profileButton')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(fr.signOut));
        await tester.pumpAndSettle();

        expect(find.text(fr.signInStart), findsOneWidget);
        expect(find.text(fr.signUpStart), findsOneWidget);
        expect(controller.value, const Locale('fr'));
      },
    );
  });
}
