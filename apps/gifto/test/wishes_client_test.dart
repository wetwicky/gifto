import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const listId = '3f0c2a9e-6d1b-4c55-9a7e-2b8f0d4e1a63';
  const wishId = '8c1d5e2a-4b7f-4e0c-a3d9-6f2b1c8e7a45';

  test(
    'generated requests send exact ten-thousandths and explicit null to clear',
    () async {
      final bodies = <Map<String, dynamic>>[];
      final client = ApiWishesClient(
        'https://api.example',
        MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          bodies.add(body);
          return http.Response(
            jsonEncode({
              'id': wishId,
              'name': 'Book',
              'notes': null,
              'links': [],
              'createdAt': '2026-12-25T23:00:00Z',
              'updatedAt': '2026-12-25T23:00:00Z',
              'etag': '"w1-1"',
              'amount': body['amount'],
            }),
            request.method == 'POST' ? 201 : 200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final created = await client.create(
        'tok',
        listId,
        name: 'Book',
        amount: const WishPrice(12340, 'KWD'),
      );
      expect(
        (created as WishWritten).wish.amount,
        const WishPrice(12340, 'KWD'),
      );
      expect(bodies[0]['amount'], {'tenThousandths': 12340, 'currency': 'KWD'});
      final maximum = await client.update(
        'tok',
        listId,
        wishId,
        ifMatch: '"w1-1"',
        name: 'Book',
        amount: const WishPrice(999999999999, 'JPY'),
      );
      expect(
        (maximum as WishWritten).wish.amount,
        const WishPrice(999999999999, 'JPY'),
      );
      expect(bodies[1]['amount'], {
        'tenThousandths': 999999999999,
        'currency': 'JPY',
      });
      final cleared = await client.update(
        'tok',
        listId,
        wishId,
        ifMatch: '"w1-1"',
        name: 'Book',
      );
      expect((cleared as WishWritten).wish.amount, isNull);
      expect(bodies[2].containsKey('amount'), isTrue);
      expect(bodies[2]['amount'], isNull);
    },
  );

  test('amount parsing uses bounded integer arithmetic', () {
    expect(parseWishAmount('0'), 0);
    expect(parseWishAmount('40,1'), 401000);
    expect(parseWishAmount('1.234'), 12340);
    expect(parseWishAmount('1.2345'), 12345);
    expect(parseWishAmount('99999999.9999'), 999999999999);
    expect(parseWishAmount('100000000'), isNull);
    expect(parseWishAmount('-1'), isNull);
    expect(parseWishAmount('0.00001'), isNull);
    expect(formatWishAmount(12340, french: true), '1,234');
    expect(formatWishAmount(12345, french: false), '1.2345');
    expect(formatWishAmount(10000, french: false), '1');
  });

  test(
    'getDetail parses ListDetail and maps 404, 403 onboarding_required, 401',
    () async {
      late http.Request captured;
      final client = ApiWishesClient(
        'https://api.example/',
        MockClient((request) async {
          captured = request;
          if (request.url.path.endsWith('/404')) {
            return http.Response('{"code":"not_found"}', 404);
          }
          if (request.url.path.endsWith('/403')) {
            return http.Response('{"code":"onboarding_required"}', 403);
          }
          if (request.url.path.endsWith('/401')) {
            return http.Response('', 401);
          }
          return http.Response(
            jsonEncode({
              'id': listId,
              'name': 'Noël',
              'createdAt': '2026-12-25T22:00:00Z',
              'updatedAt': '2026-12-25T22:00:00Z',
              'etag': '"l1-abc"',
              'wishes': [
                {
                  'id': wishId,
                  'name': 'Livre de cuisine',
                  'notes': 'édition 2026',
                  'createdAt': '2026-12-25T23:00:00Z',
                  'updatedAt': '2026-12-25T23:00:00Z',
                  'etag': '"w1-abc"',
                  'links': [
                    'https://example.com/a',
                    'https://shop.example.org/b',
                  ],
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json', 'etag': '"d1-xyz"'},
          );
        }),
      );

      final ok = await client.getDetail('tok', listId);
      expect(captured.headers['authorization'], 'Bearer tok');
      expect(ok, isA<ListDetailLoaded>());
      final detail = (ok as ListDetailLoaded).detail;
      expect(detail.name, 'Noël');
      expect(detail.wishes.single.notes, 'édition 2026');
      expect(detail.wishes.single.links, [
        'https://example.com/a',
        'https://shop.example.org/b',
      ]);

      expect(await client.getDetail('tok', '404'), isA<ListDetailNotFound>());
      expect(
        await client.getDetail('tok', '403'),
        isA<ListDetailOnboardingRequired>(),
      );
      expect(
        await client.getDetail('tok', '401'),
        isA<ListDetailUnauthorized>(),
      );
    },
  );

  test('create sends name and notes and maps 201, 400 field/reason, 409 wish_limit_reached', () async {
    final client = ApiWishesClient(
      'https://api.example',
      MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['name'] == 'Livre') {
          expect(body['links'], [
            'https://example.com/a',
            'https://shop.example.org/b',
          ]);
        }
        if (body['name'] == 'limit') {
          return http.Response('{"code":"wish_limit_reached"}', 409);
        }
        if (body['name'] == 'bad-notes') {
          return http.Response(
            '{"code":"validation_error","field":"notes","reason":"too_long"}',
            400,
          );
        }
        return http.Response(
          jsonEncode({
            'id': wishId,
            'name': body['name'],
            'notes': body['notes'],
            'createdAt': '2026-12-25T23:00:00Z',
            'updatedAt': '2026-12-25T23:00:00Z',
            'etag': '"w1-1"',
            'links': body['links'],
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final created = await client.create(
      'tok',
      listId,
      name: 'Livre',
      notes: null,
      links: ['https://example.com/a', 'https://shop.example.org/b'],
    );
    expect(created, isA<WishWritten>());
    expect((created as WishWritten).wish.notes, isNull);
    expect(created.wish.links, [
      'https://example.com/a',
      'https://shop.example.org/b',
    ]);

    final invalid = await client.create(
      'tok',
      listId,
      name: 'bad-notes',
      notes: 'x',
    );
    expect(invalid, isA<WishWriteInvalid>());
    expect((invalid as WishWriteInvalid).field, 'notes');
    expect(invalid.reason, 'too_long');

    expect(
      await client.create('tok', listId, name: 'limit'),
      isA<WishWriteLimitReached>(),
    );
  });

  test('update sends If-Match and maps 200, 412, 404, 403', () async {
    late http.Request captured;
    final client = ApiWishesClient(
      'https://api.example',
      MockClient((request) async {
        captured = request;
        if (request.headers['If-Match'] == '"stale"') {
          return http.Response('{"code":"precondition_failed"}', 412);
        }
        if (request.url.path.endsWith('/missing')) {
          return http.Response('{"code":"not_found"}', 404);
        }
        if (request.url.path.endsWith('/onboarding')) {
          return http.Response('{"code":"onboarding_required"}', 403);
        }
        return http.Response(
          jsonEncode({
            'id': wishId,
            'name': 'Livre de pâtisserie',
            'notes': null,
            'createdAt': '2026-12-25T23:00:00Z',
            'updatedAt': '2026-12-25T23:05:00Z',
            'etag': '"w1-2"',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final updated = await client.update(
      'tok',
      listId,
      wishId,
      ifMatch: '"w1-1"',
      name: 'Livre de pâtisserie',
      notes: null,
    );
    expect(captured.headers['If-Match'], '"w1-1"');
    expect(updated, isA<WishWritten>());
    expect((updated as WishWritten).wish.etag, '"w1-2"');

    expect(
      await client.update('tok', listId, wishId, ifMatch: '"stale"', name: 'x'),
      isA<WishWriteConflict>(),
    );
    expect(
      await client.update(
        'tok',
        listId,
        'missing',
        ifMatch: '"w1-1"',
        name: 'x',
      ),
      isA<WishWriteNotFound>(),
    );
    expect(
      await client.update(
        'tok',
        listId,
        'onboarding',
        ifMatch: '"w1-1"',
        name: 'x',
      ),
      isA<WishWriteOnboardingRequired>(),
    );
  });

  test('delete sends If-Match and maps 204, 404, 412, 403, 401', () async {
    late http.Request captured;
    final client = ApiWishesClient(
      'https://api.example',
      MockClient((request) async {
        captured = request;
        if (request.headers['If-Match'] == '"stale"') {
          return http.Response('{"code":"precondition_failed"}', 412);
        }
        if (request.url.path.endsWith('/missing')) {
          return http.Response('{"code":"not_found"}', 404);
        }
        if (request.url.path.endsWith('/onboarding')) {
          return http.Response('{"code":"onboarding_required"}', 403);
        }
        if (request.url.path.endsWith('/unauth')) {
          return http.Response('', 401);
        }
        return http.Response('', 204);
      }),
    );

    expect(
      await client.delete('tok', listId, wishId, ifMatch: '"w1-1"'),
      isA<WishDeleted>(),
    );
    expect(captured.headers['If-Match'], '"w1-1"');
    expect(
      await client.delete('tok', listId, wishId, ifMatch: '"stale"'),
      isA<WishDeleteConflict>(),
    );
    expect(
      await client.delete('tok', listId, 'missing', ifMatch: '"w1-1"'),
      isA<WishDeleteNotFound>(),
    );
    expect(
      await client.delete('tok', listId, 'onboarding', ifMatch: '"w1-1"'),
      isA<WishDeleteOnboardingRequired>(),
    );
    expect(
      await client.delete('tok', listId, 'unauth', ifMatch: '"w1-1"'),
      isA<WishDeleteUnauthorized>(),
    );
  });
}
