import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/core/offline/api_transport.dart';
import 'package:gifto/core/offline/connectivity_source.dart';
import 'package:gifto/core/offline/offline_status.dart';

void main() {
  const uri = 'https://api.test/health';

  test('API calls time out after 10 seconds', () {
    expect(ApiTransport.timeout, const Duration(seconds: 10));
  });

  test('a connection error marks the API offline', () async {
    final harness = OfflineHarness([
      const ApiCallResult(connectionError: true),
    ]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.status, OfflineStatus.offline);
    expect(harness.calls, 1);
  });

  test('a timeout marks the API offline', () async {
    final harness = OfflineHarness([const ApiCallResult(timedOut: true)]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.status, OfflineStatus.offline);
  });

  test('502 then 502 after one retry marks the API offline', () async {
    final harness = OfflineHarness([
      const ApiCallResult(statusCode: 502),
      const ApiCallResult(statusCode: 502),
    ]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.calls, 2);
    expect(harness.status, OfflineStatus.offline);
  });

  test('503 then 503 after one retry marks the API offline', () async {
    final harness = OfflineHarness([
      const ApiCallResult(statusCode: 503),
      const ApiCallResult(statusCode: 503),
    ]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.calls, 2);
    expect(harness.status, OfflineStatus.offline);
  });

  test('504 then 504 after one retry marks the API offline', () async {
    final harness = OfflineHarness([
      const ApiCallResult(statusCode: 504),
      const ApiCallResult(statusCode: 504),
    ]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.calls, 2);
    expect(harness.status, OfflineStatus.offline);
  });

  test('502 then 200 clears offline', () async {
    final harness = OfflineHarness([
      const ApiCallResult(statusCode: 502),
      const ApiCallResult(statusCode: 200),
    ]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.calls, 2);
    expect(harness.status, OfflineStatus.online);
  });

  test('a successful response clears offline', () async {
    final connectivity = StreamController<List<ConnectivityResult>>();
    addTearDown(connectivity.close);
    final harness = OfflineHarness([
      const ApiCallResult(statusCode: 200),
    ], connectivity: connectivity.stream);
    addTearDown(harness.dispose);
    connectivity.add([ConnectivityResult.none]);
    await pumpEventQueue();
    expect(harness.status, OfflineStatus.offline);

    await harness.send(uri);

    expect(harness.status, OfflineStatus.online);
  });

  test('401 is an error and does not mark the API offline', () async {
    final harness = OfflineHarness([const ApiCallResult(statusCode: 401)]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.calls, 1);
    expect(harness.status, OfflineStatus.online);
  });

  test('404 is an error and does not mark the API offline', () async {
    final harness = OfflineHarness([const ApiCallResult(statusCode: 404)]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.status, OfflineStatus.online);
  });

  test('500 is an error and does not mark the API offline', () async {
    final harness = OfflineHarness([const ApiCallResult(statusCode: 500)]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.status, OfflineStatus.online);
  });

  test('401 does not clear an existing offline status', () async {
    final connectivity = StreamController<List<ConnectivityResult>>();
    addTearDown(connectivity.close);
    final harness = OfflineHarness([
      const ApiCallResult(statusCode: 401),
    ], connectivity: connectivity.stream);
    addTearDown(harness.dispose);
    connectivity.add([ConnectivityResult.none]);
    await pumpEventQueue();
    expect(harness.status, OfflineStatus.offline);

    await harness.send(uri);

    expect(harness.status, OfflineStatus.offline);
  });

  test('503 then 500 is an error and does not mark the API offline', () async {
    final harness = OfflineHarness([
      const ApiCallResult(statusCode: 503),
      const ApiCallResult(statusCode: 500),
    ]);
    addTearDown(harness.dispose);

    await harness.send(uri);

    expect(harness.calls, 2);
    expect(harness.status, OfflineStatus.online);
  });

  test(
    'connectivity none turns offline and recovery does not clear it',
    () async {
      final connectivity = StreamController<List<ConnectivityResult>>();
      addTearDown(connectivity.close);
      final harness = OfflineHarness(
        const [],
        connectivity: connectivity.stream,
      );
      addTearDown(harness.dispose);

      expect(harness.status, OfflineStatus.online);

      connectivity.add([ConnectivityResult.none]);
      await pumpEventQueue();
      expect(harness.status, OfflineStatus.offline);

      connectivity.add([ConnectivityResult.wifi]);
      await pumpEventQueue();
      expect(harness.status, OfflineStatus.offline);
    },
  );
}

class OfflineHarness {
  OfflineHarness(
    List<ApiCallResult> script, {
    Stream<List<ConnectivityResult>>? connectivity,
  }) : _transport = _ScriptedTransport(script) {
    container = ProviderContainer(
      overrides: [
        apiTransportProvider.overrideWithValue(_transport),
        connectivitySourceProvider.overrideWithValue(
          _StaticConnectivity(
            connectivity ?? const Stream<List<ConnectivityResult>>.empty(),
          ),
        ),
      ],
    );
    container.listen(offlineStatusProvider, (_, _) {});
  }

  final _ScriptedTransport _transport;
  late final ProviderContainer container;

  OfflineStatus get status => container.read(offlineStatusProvider);

  int get calls => _transport.calls;

  Future<ApiCallResult> send(String uri) {
    return container.read(offlineStatusProvider.notifier).send(Uri.parse(uri));
  }

  void dispose() => container.dispose();
}

class _ScriptedTransport implements ApiTransport {
  _ScriptedTransport(this._script);

  final List<ApiCallResult> _script;
  int calls = 0;

  @override
  Future<ApiCallResult> send(Uri uri) async {
    final result = _script[calls];
    calls++;
    return result;
  }
}

class _StaticConnectivity implements ConnectivitySource {
  _StaticConnectivity(this._stream);

  final Stream<List<ConnectivityResult>> _stream;

  @override
  Stream<List<ConnectivityResult>> watch() => _stream;
}
