import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:http/http.dart' as http;

enum PurchaseInvitationsResult { loaded, unauthorized, failed }

class PurchaseInvitation {
  const PurchaseInvitation({
    required this.id,
    required this.inviter,
    required this.amount,
    required this.currency,
    required this.createdAt,
  });

  final String id;
  final String? inviter;
  final int amount;
  final String currency;
  final DateTime createdAt;
}

class PurchaseInvitationsReply {
  const PurchaseInvitationsReply(this.result, [this.items = const []]);

  final PurchaseInvitationsResult result;
  final List<PurchaseInvitation> items;
}

abstract class PurchaseInvitationsClient {
  Future<PurchaseInvitationsReply> get(String token);
}

final purchaseInvitationsClientProvider = Provider<PurchaseInvitationsClient>((
  ref,
) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiPurchaseInvitationsClient(apiBaseUrl, client);
});

class ApiPurchaseInvitationsClient implements PurchaseInvitationsClient {
  ApiPurchaseInvitationsClient(this.baseUrl, this.httpClient);
  final String baseUrl;
  final http.Client httpClient;

  @override
  Future<PurchaseInvitationsReply> get(String token) async {
    final api = generated.PurchasesApi(
      generated.ApiClient(
        basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
        authentication: generated.HttpBearerAuth()..accessToken = token,
      )..client = httpClient,
    );
    try {
      final response = await api
          .getSharedPurchaseInvitationsWithHttpInfo()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return PurchaseInvitationsReply(
          response.statusCode == 401
              ? PurchaseInvitationsResult.unauthorized
              : PurchaseInvitationsResult.failed,
        );
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final items = (body['items'] as List<dynamic>)
          .map((value) {
            final item = value as Map<String, dynamic>;
            return PurchaseInvitation(
              id: item['id'] as String,
              inviter: item['inviterDisplayName'] as String?,
              amount: item['amountTenThousandths'] as int,
              currency: item['currency'] as String,
              createdAt: DateTime.parse(item['createdAt'] as String),
            );
          })
          .toList(growable: false);
      return PurchaseInvitationsReply(PurchaseInvitationsResult.loaded, items);
    } on Object {
      return const PurchaseInvitationsReply(PurchaseInvitationsResult.failed);
    }
  }
}
