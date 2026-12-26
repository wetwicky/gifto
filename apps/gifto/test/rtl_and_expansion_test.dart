import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/app.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:material_ui/material_ui.dart';

class _FixedStatus extends OfflineStatusController {
  _FixedStatus(this._status);
  final OfflineStatus _status;
  @override
  OfflineStatus build() => _status;
}

class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway(this._user);
  final SignedInUser? _user;

  @override
  Stream<SignedInUser?> signedInUser() => Stream.value(_user);

  @override
  Future<String> freshIdToken() async => 'fake-token';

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
  Future<ListsLoadOutcome> list(String idToken) async => ListsLoaded([
    Wishlist(
      id: 'l-1',
      name: 'Holiday wishlist with a long descriptive title',
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
      etag: 'l1-etag',
    ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeWishesClient implements WishesClient {
  @override
  Future<ListDetailLoadOutcome> getDetail(
    String idToken,
    String listId,
  ) async => ListDetailLoaded(
    WishlistDetail(
      id: 'l-1',
      name: 'Holiday wishlist with a long descriptive title',
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
      etag: 'ld1-etag',
      wishes: [
        WishItem(
          id: 'w-1',
          name: 'Wool sweater with a very long localized name',
          notes: 'Medium size, dark green or navy blue, prefer merino wool.',
          createdAt: DateTime.utc(2026, 12, 1),
          updatedAt: DateTime.utc(2026, 12, 1),
          etag: 'w1-etag',
        ),
      ],
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _buildApp({SignedInUser? user}) => SessionScope(
  overrides: [
    healthProbeProvider.overrideWith((ref) {}),
    offlineStatusProvider.overrideWith(
      () => _FixedStatus(OfflineStatus.online),
    ),
    authGatewayProvider.overrideWithValue(_FakeAuthGateway(user)),
    meClientProvider.overrideWithValue(_FakeMeClient()),
    listsClientProvider.overrideWithValue(_FakeListsClient()),
    wishesClientProvider.overrideWithValue(_FakeWishesClient()),
  ],
  child: const GiftoApp(),
);

void main() {
  group('RTL directionality smoke tests', () {
    testWidgets('start screen renders cleanly under RTL', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: _buildApp(user: null),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('lists, detail, and wish form render cleanly under RTL', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: _buildApp(user: const SignedInUser(email: 'alex@example.com')),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(GiftoApp)),
      );
      container.read(routerProvider).go(AppRoutes.listDetailPath('l-1'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      container.read(routerProvider).go(AppRoutes.editWishPath('l-1', 'w-1'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('narrow-screen text expansion', () {
    testWidgets(
      'list detail and wish form do not overflow at 320x640 with large text',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.localesTestValue = const [Locale('fr')];
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearLocalesTestValue();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        await tester.pumpWidget(
          _buildApp(user: const SignedInUser(email: 'alex@example.com')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(GiftoApp)),
        );
        container.read(routerProvider).go(AppRoutes.listDetailPath('l-1'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        container.read(routerProvider).go(AppRoutes.editWishPath('l-1', 'w-1'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
