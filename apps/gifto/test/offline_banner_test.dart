import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/app.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';

void main() {
  testWidgets('offline shows Hors ligne', (tester) async {
    pinFrenchLocale(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(
            () => _FixedStatus(OfflineStatus.offline),
          ),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hors ligne'), findsOneWidget);
  });

  testWidgets('online shows no banner', (tester) async {
    pinFrenchLocale(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(
            () => _FixedStatus(OfflineStatus.online),
          ),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hors ligne'), findsNothing);
  });

  testWidgets('going offline then online hides the banner', (tester) async {
    final status = _FixedStatus(OfflineStatus.online);
    pinFrenchLocale(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          offlineStatusProvider.overrideWith(() => status),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hors ligne'), findsNothing);

    status.update(OfflineStatus.offline);
    await tester.pump();
    expect(find.text('Hors ligne'), findsOneWidget);

    status.update(OfflineStatus.online);
    await tester.pump();
    expect(find.text('Hors ligne'), findsNothing);
  });
}

class _FixedStatus extends OfflineStatusController {
  _FixedStatus(this._initial);

  final OfflineStatus _initial;

  @override
  OfflineStatus build() => _initial;

  void update(OfflineStatus value) => state = value;
}
