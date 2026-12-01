import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/core/offline/api_transport.dart';
import 'package:gifto/core/offline/connectivity_source.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final uri = Uri.parse('http://localhost/health');

  test('a socket failure from the HTTP client marks the API offline', () async {
    final harness = TransportHarness(
      MockClient((request) async {
        throw const SocketException('Connection refused');
      }),
    );
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.status, OfflineStatus.offline);
  });

  testWidgets('a timeout from the HTTP client marks the API offline', (
    tester,
  ) async {
    final harness = TransportHarness(
      MockClient((request) async {
        await Future<void>.delayed(const Duration(minutes: 1));
        return http.Response('', 200);
      }),
    );
    addTearDown(harness.dispose);

    final pending = harness.send(uri);
    await tester.pump(const Duration(seconds: 10));

    expect(harness.status, OfflineStatus.offline);

    await tester.pump(const Duration(minutes: 1));
    await pending;
  });
}

class TransportHarness {
  TransportHarness(http.Client client) : _client = client {
    container = ProviderContainer(
      overrides: [
        apiTransportProvider.overrideWithValue(HttpApiTransport(_client)),
        connectivitySourceProvider.overrideWithValue(
          const _QuietConnectivity(),
        ),
      ],
    );
    container.listen(offlineStatusProvider, (_, _) {});
  }

  final http.Client _client;
  late final ProviderContainer container;

  OfflineStatus get status => container.read(offlineStatusProvider);

  Future<ApiCallResult> send(Uri uri) {
    return container.read(offlineStatusProvider.notifier).send(uri);
  }

  void dispose() {
    container.dispose();
    _client.close();
  }
}

class _QuietConnectivity implements ConnectivitySource {
  const _QuietConnectivity();

  @override
  Stream<List<ConnectivityResult>> watch() {
    return const Stream<List<ConnectivityResult>>.empty();
  }
}
