import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/locale_test_helper.dart';

import 'package:gifto/app.dart';
import 'package:gifto/core/offline/api_transport.dart';
import 'package:gifto/core/offline/connectivity_source.dart';
import 'package:gifto/core/offline/offline_status.dart';

void main() {
  testWidgets(
    'a failing health probe shows Hors ligne without a connectivity hint and recovery clears it',
    (tester) async {
      final transport = _ScriptedTransport([
        const ApiCallResult(connectionError: true),
        const ApiCallResult(statusCode: 200),
      ]);

      pinFrenchLocale(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiTransportProvider.overrideWithValue(transport),
            connectivitySourceProvider.overrideWithValue(_WifiConnectivity()),
          ],
          child: const GiftoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hors ligne'), findsOneWidget);
      expect(transport.uris, [Uri.parse('http://localhost:5080/health')]);

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(find.text('Hors ligne'), findsNothing);
      expect(transport.uris, [
        Uri.parse('http://localhost:5080/health'),
        Uri.parse('http://localhost:5080/health'),
      ]);
    },
  );
}

class _ScriptedTransport implements ApiTransport {
  _ScriptedTransport(this._results);

  final List<ApiCallResult> _results;
  final uris = <Uri>[];

  @override
  Future<ApiCallResult> send(Uri uri) async {
    uris.add(uri);
    return _results[uris.length - 1];
  }
}

class _WifiConnectivity implements ConnectivitySource {
  @override
  Stream<List<ConnectivityResult>> watch() {
    return Stream.value([ConnectivityResult.wifi]);
  }
}
