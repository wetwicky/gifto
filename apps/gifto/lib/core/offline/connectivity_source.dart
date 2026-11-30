import 'package:connectivity_plus/connectivity_plus.dart';

/// Connectivity updates, behind an interface so tests do not touch the plugin.
abstract class ConnectivitySource {
  Stream<List<ConnectivityResult>> watch();
}

class ConnectivityPlusSource implements ConnectivitySource {
  ConnectivityPlusSource(this._connectivity);

  final Connectivity _connectivity;

  @override
  Stream<List<ConnectivityResult>> watch() async* {
    yield await _connectivity.checkConnectivity();
    yield* _connectivity.onConnectivityChanged;
  }
}

bool isConnectivityNone(List<ConnectivityResult> results) {
  return results.isEmpty ||
      results.every((result) => result == ConnectivityResult.none);
}
