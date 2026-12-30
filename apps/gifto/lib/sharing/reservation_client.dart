import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum ReservationResult { created, conflict, unavailable, unauthorized, failed }

abstract class ReservationClient {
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

  @override
  Future<ReservationResult> reserve(
    String token,
    String listId,
    String wishId,
  ) async {
    try {
      final api = ListsApi(
        ApiClient(
          basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
          authentication: HttpBearerAuth()..accessToken = token,
        )..client = httpClient,
      );
      final response = await api
          .reserveWishWithHttpInfo(listId, wishId)
          .timeout(const Duration(seconds: 10));
      return switch (response.statusCode) {
        201 => ReservationResult.created,
        409 => ReservationResult.conflict,
        403 || 404 => ReservationResult.unavailable,
        401 => ReservationResult.unauthorized,
        _ => ReservationResult.failed,
      };
    } on Object {
      return ReservationResult.failed;
    }
  }
}
