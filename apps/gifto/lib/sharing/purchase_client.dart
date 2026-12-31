import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum PurchaseResult { loaded, missing, invalid, conflict, unauthorized, failed }

class PurchaseParticipant {
  const PurchaseParticipant(this.userId, this.amountTenThousandths);
  final String userId;
  final int amountTenThousandths;
}

class Purchase {
  const Purchase(this.currency, this.participants, this.settled);
  final String currency;
  final List<PurchaseParticipant> participants;
  final bool settled;
}

class PurchaseReply {
  const PurchaseReply(this.result, [this.purchase]);
  final PurchaseResult result;
  final Purchase? purchase;
}

abstract class PurchaseClient {
  Future<PurchaseReply> get(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  );
  Future<PurchaseReply> create(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String? currency,
  );
  Future<PurchaseReply> setParticipant(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String userId,
    int amount,
  );
  Future<PurchaseReply> removeParticipant(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String userId,
  );
}

final purchaseClientProvider = Provider<PurchaseClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiPurchaseClient(apiBaseUrl, client);
});

class ApiPurchaseClient implements PurchaseClient {
  ApiPurchaseClient(this.baseUrl, this.httpClient);
  final String baseUrl;
  final http.Client httpClient;

  PurchasesApi _api(String token) => PurchasesApi(
    ApiClient(
      basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
      authentication: HttpBearerAuth()..accessToken = token,
    )..client = httpClient,
  );

  @override
  Future<PurchaseReply> get(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  ) => _request(
    () =>
        _api(token)
            .getSharedPurchaseWithHttpInfo(listId, wishId, reservationToken),
    200,
  );

  @override
  Future<PurchaseReply> create(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String? currency,
  ) => _request(
    () => _api(token).createSharedPurchaseWithHttpInfo(
      listId,
      wishId,
      reservationToken,
      CreateSharedPurchaseRequest(currency: currency),
    ),
    201,
  );

  @override
  Future<PurchaseReply> setParticipant(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String userId,
    int amount,
  ) => _request(
    () => _api(token).setSharedPurchaseParticipantWithHttpInfo(
      listId,
      wishId,
      userId,
      reservationToken,
      SetPurchaseParticipantRequest(amountTenThousandths: amount),
    ),
    200,
  );

  @override
  Future<PurchaseReply> removeParticipant(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String userId,
  ) => _request(
    () => _api(token).removeSharedPurchaseParticipantWithHttpInfo(
      listId,
      wishId,
      userId,
      reservationToken,
    ),
    200,
  );

  Future<PurchaseReply> _request(
    Future<http.Response> Function() send,
    int success,
  ) async {
    try {
      final response = await send().timeout(const Duration(seconds: 10));
      if (response.statusCode != success) {
        return PurchaseReply(switch (response.statusCode) {
          400 => PurchaseResult.invalid,
          401 => PurchaseResult.unauthorized,
          403 || 404 => PurchaseResult.missing,
          409 => PurchaseResult.conflict,
          _ => PurchaseResult.failed,
        });
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final participants = (body['participants'] as List<dynamic>).map((value) {
        final item = value as Map<String, dynamic>;
        return PurchaseParticipant(
          item['userId'] as String,
          item['amountTenThousandths'] as int,
        );
      }).toList();
      return PurchaseReply(
        PurchaseResult.loaded,
        Purchase(
          body['currency'] as String,
          List.unmodifiable(participants),
          body['settled'] as bool,
        ),
      );
    } on Object {
      return const PurchaseReply(PurchaseResult.failed);
    }
  }
}
