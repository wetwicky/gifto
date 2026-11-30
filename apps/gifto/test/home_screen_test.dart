import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/app.dart';
import 'package:gifto/core/offline/connectivity_source.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_status.dart';

void main() {
  testWidgets('home screen shows the localized title', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProbeProvider.overrideWith((ref) {}),
          connectivitySourceProvider.overrideWithValue(_WifiConnectivity()),
        ],
        child: const GiftoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('gifto'), findsOneWidget);
  });
}

class _WifiConnectivity implements ConnectivitySource {
  @override
  Stream<List<ConnectivityResult>> watch() {
    return Stream.value([ConnectivityResult.wifi]);
  }
}
