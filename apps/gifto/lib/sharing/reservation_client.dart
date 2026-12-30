import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum ReservationResult {
  loaded,
  created,
  conflict,
  unavailable,
  unauthorized,
  failed,
}

class SharedReservation {
  const SharedReservation(this.wishId, this.displayName, this.isMine);
  final String wishId;
  final String? displayName;
  final bool isMine;
}

class ReservationListReply {
  const ReservationListReply(this.result, [this.items = const []]);
  final ReservationResult result;
  final List<SharedReservation> items;
}

abstract class ReservationClient {
  Future<ReservationListReply> list(String token, String listId);
  Future<ReservationResult> reserve(String token, String listId, String wishId);
}

final reservationClientProvider = Provider<ReservationClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiReservationClient(apiBaseUrl, client);
});

class ApiReservationClient implements ReservationClient {
  ApiReservationClient(this.baseUrl, this.httpClient);
  final String baseUrl;
  final http.Client httpClient;

  ListsApi _api(String token) => ListsApi(
    ApiClient(
      basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
      authentication: HttpBearerAuth()..accessToken = token,
    )..client = httpClient,
  );

  @override
  Future<ReservationListReply> list(String token, String listId) async {
    try {
      final response = await _api(token)
          .getListReservationsWithHttpInfo(listId)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return ReservationListReply(_refusal(response.statusCode));
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return ReservationListReply(
        ReservationResult.loaded,
        (body['items'] as List<dynamic>).map((value) {
          final item = value as Map<String, dynamic>;
          return SharedReservation(
            item['wishId'] as String,
            item['displayName'] as String?,
            item['isMine'] as bool,
          );
        }).toList(),
      );
    } on Object {
      return const ReservationListReply(ReservationResult.failed);
    }
  }

  @override
  Future<ReservationResult> reserve(
    String token,
    String listId,
    String wishId,
  ) async {
    try {
      final response = await _api(token)
          .reserveWishWithHttpInfo(listId, wishId)
          .timeout(const Duration(seconds: 10));
      return switch (response.statusCode) {
        201 => ReservationResult.created,
        _ => _refusal(response.statusCode),
      };
    } on Object {
      return ReservationResult.failed;
    }
  }

  ReservationResult _refusal(int status) => switch (status) {
    409 => ReservationResult.conflict,
    403 || 404 => ReservationResult.unavailable,
    401 => ReservationResult.unauthorized,
    _ => ReservationResult.failed,
  };
}
