import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum ReservationResult {
  loaded,
  created,
  cancelled,
  conflict,
  unavailable,
  unauthorized,
  failed,
}

class OwnReservation {
  const OwnReservation(this.listId, this.wishId, this.createdAt, this.token);
  final String listId;
  final String wishId;
  final DateTime createdAt;
  final String token;
}

class OwnReservationReply {
  const OwnReservationReply(this.result, [this.items = const []]);
  final ReservationResult result;
  final List<OwnReservation> items;
}

class SharedReservation {
  const SharedReservation(
    this.wishId,
    this.displayName,
    this.isMine, [
    this.token,
  ]);
  final String wishId;
  final String? displayName;
  final bool isMine;
  final String? token;
}

class ReservationListReply {
  const ReservationListReply(this.result, [this.items = const []]);
  final ReservationResult result;
  final List<SharedReservation> items;
}

abstract class ReservationClient {
  Future<ReservationListReply> list(String token, String listId);
  Future<OwnReservationReply> mine(String token);
  Future<ReservationResult> reserve(String token, String listId, String wishId);
  Future<ReservationResult> cancel(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  );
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
  Future<OwnReservationReply> mine(String token) async {
    try {
      final response = await _api(token)
          .getMyReservationsWithHttpInfo()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return OwnReservationReply(_refusal(response.statusCode));
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return OwnReservationReply(
        ReservationResult.loaded,
        (body['items'] as List<dynamic>).map((value) {
          final item = value as Map<String, dynamic>;
          return OwnReservation(
            item['listId'] as String,
            item['wishId'] as String,
            DateTime.parse(item['createdAt'] as String),
            item['token'] as String,
          );
        }).toList(),
      );
    } on Object {
      return const OwnReservationReply(ReservationResult.failed);
    }
  }

  @override
  Future<ReservationResult> cancel(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  ) async {
    try {
      final response = await _api(token)
          .cancelReservationWithHttpInfo(listId, wishId, reservationToken)
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 204
          ? ReservationResult.cancelled
          : _refusal(response.statusCode);
    } on Object {
      return ReservationResult.failed;
    }
  }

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
            item['token'] as String?,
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
