import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum ConnectionsResult { loaded, removed, unavailable, unauthorized, failed }

class ConnectionItem {
  const ConnectionItem(this.id, this.displayName, this.version);
  final String id;
  final String? displayName;
  final String version;
}

class ConnectionsReply {
  const ConnectionsReply(this.result, [this.items = const []]);
  final ConnectionsResult result;
  final List<ConnectionItem> items;
}

abstract class ConnectionsClient {
  Future<ConnectionsReply> get(String token);
  Future<ConnectionsReply> remove(String token, ConnectionItem connection);
}

final connectionsClientProvider = Provider<ConnectionsClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiConnectionsClient(apiBaseUrl, client);
});

class ApiConnectionsClient implements ConnectionsClient {
  ApiConnectionsClient(this.baseUrl, this.httpClient);
  final String baseUrl;
  final http.Client httpClient;

  ListsApi _api(String token) => ListsApi(
    ApiClient(
      basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
      authentication: HttpBearerAuth()..accessToken = token,
    )..client = httpClient,
  );

  @override
  Future<ConnectionsReply> get(String token) async {
    try {
      final response = await _api(token)
          .getConnectionsWithHttpInfo()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return _refusal(response.statusCode);
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return ConnectionsReply(
        ConnectionsResult.loaded,
        (body['items'] as List<dynamic>).map((item) {
          final value = item as Map<String, dynamic>;
          return ConnectionItem(
            value['id'] as String,
            value['displayName'] as String?,
            value['version'] as String,
          );
        }).toList(),
      );
    } on Object {
      return const ConnectionsReply(ConnectionsResult.failed);
    }
  }

  @override
  Future<ConnectionsReply> remove(
    String token,
    ConnectionItem connection,
  ) async {
    try {
      final response = await _api(token)
          .removeConnectionWithHttpInfo(connection.id, connection.version)
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 204
          ? const ConnectionsReply(ConnectionsResult.removed)
          : _refusal(response.statusCode);
    } on Object {
      return const ConnectionsReply(ConnectionsResult.failed);
    }
  }

  ConnectionsReply _refusal(int status) => ConnectionsReply(switch (status) {
    401 => ConnectionsResult.unauthorized,
    404 => ConnectionsResult.unavailable,
    _ => ConnectionsResult.failed,
  });
}
