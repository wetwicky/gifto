import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/offline/api_transport.dart';
import 'package:gifto/core/offline/connectivity_source.dart';
import 'package:http/http.dart' as http;

enum OfflineStatus { online, offline }

const _gatewayStatuses = <int>{502, 503, 504};

final apiTransportProvider = Provider<ApiTransport>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return HttpApiTransport(client);
});

final connectivitySourceProvider = Provider<ConnectivitySource>((ref) {
  return ConnectivityPlusSource(Connectivity());
});

final connectivityResultsProvider = StreamProvider<List<ConnectivityResult>>((
  ref,
) {
  return ref.watch(connectivitySourceProvider).watch();
});

final offlineStatusProvider =
    NotifierProvider<OfflineStatusController, OfflineStatus>(
      OfflineStatusController.new,
    );

class OfflineStatusController extends Notifier<OfflineStatus> {
  @override
  OfflineStatus build() {
    ref.listen(connectivityResultsProvider, (_, next) {
      final results = next.asData?.value;
      if (results != null && isConnectivityNone(results)) {
        state = OfflineStatus.offline;
      }
    });

    final initial = ref.read(connectivityResultsProvider).asData?.value;
    if (initial != null && isConnectivityNone(initial)) {
      return OfflineStatus.offline;
    }
    return OfflineStatus.online;
  }

  /// Performs one API call and updates [OfflineStatus] from the outcome.
  ///
  /// A 502, 503, or 504 is retried once. Offline is set when the call gets no
  /// HTTP response, or when the retry is also 502, 503, or 504. Any 2xx
  /// response clears offline. 401, other 4xx, and 500 leave the status as it is.
  Future<ApiCallResult> send(Uri uri) async {
    final transport = ref.read(apiTransportProvider);
    final first = await transport.send(uri);
    if (_isGateway(first)) {
      final second = await transport.send(uri);
      _apply(second, afterGatewayFailure: true);
      return second;
    }
    _apply(first, afterGatewayFailure: false);
    return first;
  }

  void _apply(ApiCallResult result, {required bool afterGatewayFailure}) {
    if (_isNoResponse(result)) {
      state = OfflineStatus.offline;
      return;
    }
    if (_isSuccess(result)) {
      state = OfflineStatus.online;
      return;
    }
    if (afterGatewayFailure && _isGateway(result)) {
      state = OfflineStatus.offline;
    }
  }

  bool _isGateway(ApiCallResult result) {
    return result.hasHttpResponse &&
        _gatewayStatuses.contains(result.statusCode);
  }

  bool _isNoResponse(ApiCallResult result) {
    return result.timedOut ||
        result.connectionError ||
        result.statusCode == null;
  }

  bool _isSuccess(ApiCallResult result) {
    final code = result.statusCode;
    return result.hasHttpResponse && code != null && code >= 200 && code < 300;
  }
}
