import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/sharing/purchase_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'purchase operations send reservation token and exact amounts',
    () async {
      final requests = <http.Request>[];
      final client = ApiPurchaseClient(
        'https://api.example.test/',
        MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'currency': 'CAD',
              'participants': [
                {'userId': 'person', 'amountTenThousandths': 200001},
              ],
              'settled': false,
            }),
            request.method == 'POST' ? 201 : 200,
          );
        }),
      );
      final created = await client.create(
        'auth',
        'list',
        'wish',
        'reservation',
        'CAD',
      );
      final loaded = await client.get('auth', 'list', 'wish', 'reservation');
      final updated = await client.setParticipant(
        'auth',
        'list',
        'wish',
        'reservation',
        'person',
        200001,
      );
      final removed = await client.removeParticipant(
        'auth',
        'list',
        'wish',
        'reservation',
        'person',
      );
      expect([
        created.result,
        loaded.result,
        updated.result,
        removed.result,
      ], everyElement(PurchaseResult.loaded));
      expect(
        updated.purchase!.participants.single.amountTenThousandths,
        200001,
      );
      expect(requests.map((r) => r.method), ['POST', 'GET', 'PUT', 'DELETE']);
      for (final request in requests) {
        expect(request.headers['authorization'], 'Bearer auth');
        expect(request.url.queryParameters['token'], 'reservation');
      }
      expect(jsonDecode(requests.first.body), {'currency': 'CAD'});
      expect(
        requests[2].url.path,
        '/v1/lists/list/wishes/wish/shared-purchase/participants/person',
      );
      expect(jsonDecode(requests[2].body), {'amountTenThousandths': 200001});
    },
  );

  test('refusals and malformed successes do not produce purchases', () async {
    var status = 400;
    final client = ApiPurchaseClient(
      'https://api.example.test',
      MockClient((_) async => http.Response('{}', status)),
    );
    for (final entry in {
      400: PurchaseResult.invalid,
      401: PurchaseResult.unauthorized,
      403: PurchaseResult.missing,
      404: PurchaseResult.missing,
      409: PurchaseResult.conflict,
      500: PurchaseResult.failed,
      200: PurchaseResult.failed,
    }.entries) {
      status = entry.key;
      final reply = await client.get('auth', 'list', 'wish', 'reservation');
      expect(reply.result, entry.value);
      expect(reply.purchase, isNull);
    }
  });
}
