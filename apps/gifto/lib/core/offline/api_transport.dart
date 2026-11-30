import 'dart:async';

import 'package:http/http.dart' as http;

import 'connection_failure_stub.dart'
    if (dart.library.io) 'connection_failure_io.dart';

/// Result of one attempt to call the API.
class ApiCallResult {
  const ApiCallResult({
    this.statusCode,
    this.connectionError = false,
    this.timedOut = false,
  });

  final int? statusCode;
  final bool connectionError;
  final bool timedOut;

  bool get hasHttpResponse =>
      statusCode != null && !connectionError && !timedOut;
}

/// Sends one HTTP request. Implementations apply the 10 second timeout.
abstract class ApiTransport {
  static const Duration timeout = Duration(seconds: 10);

  Future<ApiCallResult> send(Uri uri);
}

class HttpApiTransport implements ApiTransport {
  HttpApiTransport(this._client);

  final http.Client _client;

  @override
  Future<ApiCallResult> send(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(ApiTransport.timeout);
      return ApiCallResult(statusCode: response.statusCode);
    } on TimeoutException {
      return const ApiCallResult(timedOut: true);
    } catch (error) {
      if (isConnectionFailure(error)) {
        return const ApiCallResult(connectionError: true);
      }
      rethrow;
    }
  }
}
