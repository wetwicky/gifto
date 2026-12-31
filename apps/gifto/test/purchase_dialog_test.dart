import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/invitations/connections_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/sharing/purchase_client.dart';
import 'package:gifto/sharing/purchase_dialog.dart';
import 'package:gifto/sharing/reservation_client.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('creates a purchase and records exact participant amounts', (
    tester,
  ) async {
    final purchases = _Purchases();
    await _pump(tester, purchases);
    await tester.tap(find.byKey(const Key('openPurchase')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('purchaseCurrency')), 'cad');
    await tester.tap(find.byKey(const Key('createPurchase')));
    await tester.pumpAndSettle();
    expect(purchases.currency, 'CAD');
    expect(find.text('CAD'), findsOneWidget);
    expect(
      find.textContaining('No email or push notification'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('purchaseParticipant')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('You').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addPurchaseParticipant')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('purchaseAmount')), '1.23456');
    await tester.tap(find.byKey(const Key('savePurchaseAmount')));
    await tester.pumpAndSettle();
    expect(find.textContaining('at most four decimal places'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('purchaseAmount')), '20.0001');
    await tester.tap(find.byKey(const Key('savePurchaseAmount')));
    await tester.pumpAndSettle();
    expect(purchases.lastAmount, 200001);
    expect(find.text('20.0001 CAD'), findsOneWidget);
    await tester.tap(find.byKey(const Key('purchaseParticipant')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alex').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addPurchaseParticipant')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('purchaseAmount')), '10');
    await tester.tap(find.byKey(const Key('savePurchaseAmount')));
    await tester.pumpAndSettle();
    expect(find.text('10 CAD'), findsOneWidget);
    expect(find.text('20.0001 CAD'), findsOneWidget);
    await tester.tap(
      find.widgetWithIcon(IconButton, Icons.delete_outline).first,
    );
    await tester.pumpAndSettle();
    expect(purchases.removed, 'self');
  });

  testWidgets('settled purchase is read-only', (tester) async {
    final purchases = _Purchases()
      ..purchase = const Purchase('CAD', [
        PurchaseParticipant('other', 100000),
      ], true);
    await _pump(tester, purchases);
    await tester.tap(find.byKey(const Key('openPurchase')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('A settlement has been recorded'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.edit))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.delete_outline),
          )
          .onPressed,
      isNull,
    );
    expect(find.byKey(const Key('addPurchaseParticipant')), findsNothing);
  });

  testWidgets('session change discards an in-flight response', (tester) async {
    final auth = _Auth();
    final purchases = _Purchases()..pending = Completer<PurchaseReply>();
    await _pump(tester, purchases, auth: auth);
    await tester.tap(find.byKey(const Key('openPurchase')));
    await tester.pump();
    auth.switchUser();
    await tester.pump();
    purchases.pending!.complete(
      const PurchaseReply(
        PurchaseResult.loaded,
        Purchase('CAD', [PurchaseParticipant('self', 200000)], false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Your session changed'), findsOneWidget);
    expect(find.text('20 CAD'), findsNothing);
  });

  testWidgets('going offline hides the amount editor and blocks saving', (
    tester,
  ) async {
    final purchases = _Purchases()
      ..purchase = const Purchase('CAD', [
        PurchaseParticipant('self', 200000),
      ], false);
    await _pump(tester, purchases);
    await tester.tap(find.byKey(const Key('openPurchase')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithIcon(IconButton, Icons.edit));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PurchaseDialog)),
    );
    (container.read(offlineStatusProvider.notifier) as _Online).setOffline();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('purchaseAmount')), findsNothing);
    expect(find.byKey(const Key('savePurchaseAmount')), findsNothing);
    expect(purchases.lastAmount, isNull);
  });

  testWidgets('French purchase editor fits a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final purchases = _Purchases()
      ..purchase = const Purchase('CAD', [
        PurchaseParticipant('other', 100001),
      ], false);
    await _pump(tester, purchases, locale: 'fr', textScale: 1.5);
    await tester.tap(find.byKey(const Key('openPurchase')));
    await tester.pumpAndSettle();
    expect(find.text('Achat partagé'), findsOneWidget);
    expect(find.text('10,0001 CAD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Purchases purchases, {
  _Auth? auth,
  String locale = 'en',
  double textScale = 1,
}) async {
  final gateway = auth ?? _Auth();
  addTearDown(gateway.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authGatewayProvider.overrideWithValue(gateway),
        offlineStatusProvider.overrideWith(_Online.new),
        meClientProvider.overrideWithValue(_Me()),
        connectionsClientProvider.overrideWithValue(_Connections()),
        purchaseClientProvider.overrideWithValue(purchases),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              final ready =
                  ref.watch(signedInUserProvider).asData?.value != null;
              return TextButton(
                key: const Key('openPurchase'),
                onPressed: !ready
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        builder: (_) => PurchaseDialog(
                          reservation: OwnReservation(
                            'list',
                            'wish',
                            DateTime(2026),
                            'reservation',
                          ),
                        ),
                      ),
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Online extends OfflineStatusController {
  @override
  OfflineStatus build() => OfflineStatus.online;
  void setOffline() => state = OfflineStatus.offline;
}

class _Auth extends Fake implements AuthGateway {
  final _changes = StreamController<SignedInUser?>.broadcast();
  @override
  Stream<SignedInUser?> signedInUser() async* {
    yield const SignedInUser(email: 'a@example.com');
    yield* _changes.stream;
  }

  void switchUser() => _changes.add(const SignedInUser(email: 'b@example.com'));
  Future<void> dispose() => _changes.close();
  @override
  Future<String> freshIdToken() async => 'auth';
}

class _Me extends Fake implements MeClient {
  @override
  Future<MeLoadOutcome> get(String idToken) async => const MeLoaded(
    MeProfile(id: 'self', email: null, displayName: null, etag: '1'),
  );
}

class _Connections extends Fake implements ConnectionsClient {
  @override
  Future<ConnectionsReply> get(String token) async => const ConnectionsReply(
    ConnectionsResult.loaded,
    [ConnectionItem('other', 'Alex', '1')],
  );
}

class _Purchases implements PurchaseClient {
  Purchase? purchase;
  Completer<PurchaseReply>? pending;
  String? currency;
  int? lastAmount;
  String? removed;
  @override
  Future<PurchaseReply> get(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  ) async =>
      pending?.future ??
      (purchase == null
          ? const PurchaseReply(PurchaseResult.missing)
          : PurchaseReply(PurchaseResult.loaded, purchase));
  @override
  Future<PurchaseReply> create(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String? currency,
  ) async {
    this.currency = currency;
    purchase = Purchase(currency ?? 'CAD', const [], false);
    return PurchaseReply(PurchaseResult.loaded, purchase);
  }

  @override
  Future<PurchaseReply> setParticipant(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String userId,
    int amount,
  ) async {
    lastAmount = amount;
    purchase = Purchase(purchase!.currency, [
      ...purchase!.participants.where((p) => p.userId != userId),
      PurchaseParticipant(userId, amount),
    ], false);
    return PurchaseReply(PurchaseResult.loaded, purchase);
  }

  @override
  Future<PurchaseReply> removeParticipant(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String userId,
  ) async {
    removed = userId;
    purchase = Purchase(
      purchase!.currency,
      purchase!.participants.where((p) => p.userId != userId).toList(),
      false,
    );
    return PurchaseReply(PurchaseResult.loaded, purchase);
  }
}
