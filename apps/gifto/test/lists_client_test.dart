import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Map<String, Object> summary(String id, String name, String etag) => {
    'id': id,
    'name': name,
    'createdAt': '2026-12-25T22:10:03.512Z',
    'updatedAt': '2026-12-25T22:10:03.512Z',
    'etag': etag,
  };

  http.Response json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  http.Response problem(int status, String code, [String? reason]) =>
      http.Response(
        jsonEncode({'status': status, 'code': code, 'reason': ?reason}),
        status,
        headers: {'content-type': 'application/problem+json'},
      );

  ApiListsClient client(Future<http.Response> Function(http.Request) handler) =>
      ApiListsClient('http://api.test/', MockClient(handler));

  group('US-GFT-14 ListsClient', () {
    test(
      'GET /v1/lists sends the token and reads the lists in order',
      () async {
        late http.Request seen;
        final lists = client((request) async {
          seen = request;
          return json({
            'items': [
              summary('a', 'No\u00EBl', '"l1-a"'),
              summary('b', 'Anniversaire', '"l1-b"'),
            ],
          }, 200);
        });

        final outcome = await lists.list('token-1');

        expect(seen.method, 'GET');
        expect(seen.url.toString(), 'http://api.test/v1/lists');
        expect(seen.headers['Authorization'], 'Bearer token-1');
        final loaded = outcome as ListsLoaded;
        expect(loaded.lists.map((l) => l.name), ['No\u00EBl', 'Anniversaire']);
        expect(loaded.lists.first.etag, '"l1-a"');
        expect(
          loaded.lists.first.createdAt,
          DateTime.utc(2026, 12, 25, 22, 10, 3, 512),
        );
      },
    );

    test(
      'GET /v1/lists maps 403 onboarding_required, 401 and failures',
      () async {
        Future<ListsLoadOutcome> load(http.Response response) =>
            client((_) async => response).list('t');

        expect(await load(json({'items': []}, 200)), isA<ListsLoaded>());
        expect(
          await load(problem(403, 'onboarding_required')),
          isA<ListsLoadOnboardingRequired>(),
        );
        expect(await load(problem(401, '')), isA<ListsLoadUnauthorized>());
        expect(await load(json({'items': 'x'}, 200)), isA<ListsLoadFailed>());
        expect(await load(http.Response('', 500)), isA<ListsLoadFailed>());
        final offline = client((_) async => throw http.ClientException('down'));
        expect(await offline.list('t'), isA<ListsLoadFailed>());
      },
    );

    test('POST /v1/lists sends the name and reads the created list', () async {
      late http.Request seen;
      final lists = client((request) async {
        seen = request;
        return json(summary('a', 'No\u00EBl', '"l1-a"'), 201);
      });

      final outcome = await lists.create('token-1', name: 'No\u00EBl');

      expect(seen.method, 'POST');
      expect(seen.url.toString(), 'http://api.test/v1/lists');
      expect(jsonDecode(seen.body), {'name': 'No\u00EBl'});
      expect((outcome as ListWritten).list.id, 'a');
    });

    test('POST /v1/lists maps the limit, validation and refusals', () async {
      Future<ListWriteOutcome> create(http.Response response) =>
          client((_) async => response).create('t', name: 'No\u00EBl');

      expect(
        await create(problem(409, 'list_limit_reached')),
        isA<ListWriteLimitReached>(),
      );
      final invalid = await create(problem(400, 'validation_error', 'empty'));
      expect((invalid as ListWriteInvalid).reason, 'empty');
      expect(
        await create(problem(403, 'onboarding_required')),
        isA<ListWriteOnboardingRequired>(),
      );
      expect(await create(problem(401, '')), isA<ListWriteUnauthorized>());
      expect(await create(http.Response('', 503)), isA<ListWriteFailed>());
    });

    test('PATCH /v1/lists/{listId} sends If-Match and the name', () async {
      late http.Request seen;
      final lists = client((request) async {
        seen = request;
        return json(summary('a', 'No\u00EBl 2026', '"l1-b"'), 200);
      });

      final outcome = await lists.rename(
        'token-1',
        'a',
        ifMatch: '"l1-a"',
        name: 'No\u00EBl 2026',
      );

      expect(seen.method, 'PATCH');
      expect(seen.url.toString(), 'http://api.test/v1/lists/a');
      expect(seen.headers['If-Match'], '"l1-a"');
      expect(jsonDecode(seen.body), {'name': 'No\u00EBl 2026'});
      expect((outcome as ListWritten).list.etag, '"l1-b"');
    });

    test(
      'PATCH /v1/lists/{listId} maps conflict, not found and failures',
      () async {
        Future<ListWriteOutcome> rename(http.Response response) =>
            client((_) async => response)
                .rename('t', 'a', ifMatch: '"l1-a"', name: 'x');

        expect(
          await rename(problem(412, 'precondition_failed')),
          isA<ListWriteConflict>(),
        );
        expect(
          await rename(problem(404, 'not_found')),
          isA<ListWriteNotFound>(),
        );
        expect(
          await rename(problem(428, 'precondition_required')),
          isA<ListWriteFailed>(),
        );
        expect(
          (await rename(
            problem(400, 'validation_error', 'too_long'),
          ) as ListWriteInvalid).reason,
          'too_long',
        );
      },
    );

    test(
      'DELETE /v1/lists/{listId} sends bearer token and optional If-Match',
      () async {
        final seen = <http.Request>[];
        final lists = client((request) async {
          seen.add(request);
          return http.Response('', 204);
        });

        final withEtag = await lists.deleteList(
          'token-1',
          'a',
          ifMatch: '"l1-a"',
        );
        final withoutEtag = await lists.deleteList('token-2', 'b');
        final blankEtag = await lists.deleteList(
          'token-3',
          'c',
          ifMatch: '   ',
        );

        expect(withEtag, isA<ListDeleted>());
        expect(withoutEtag, isA<ListDeleted>());
        expect(blankEtag, isA<ListDeleted>());

        expect(seen[0].method, 'DELETE');
        expect(seen[0].url.toString(), 'http://api.test/v1/lists/a');
        expect(seen[0].headers['Authorization'], 'Bearer token-1');
        expect(seen[0].headers['If-Match'], '"l1-a"');

        expect(seen[1].headers.containsKey('If-Match'), isFalse);
        expect(seen[2].headers.containsKey('If-Match'), isFalse);
      },
    );

    test(
      'DELETE /v1/lists/{listId} maps 404, 412, 403, 401 and failures',
      () async {
        Future<ListDeleteOutcome> del(http.Response response) =>
            client((_) async => response)
                .deleteList('t', 'a', ifMatch: '"l1-a"');

        expect(await del(problem(404, 'not_found')), isA<ListDeleteNotFound>());
        expect(
          await del(problem(412, 'precondition_failed')),
          isA<ListDeleteConflict>(),
        );
        expect(
          await del(problem(403, 'onboarding_required')),
          isA<ListDeleteOnboardingRequired>(),
        );
        expect(await del(problem(403, 'other')), isA<ListDeleteFailed>());
        expect(await del(problem(401, '')), isA<ListDeleteUnauthorized>());
        expect(await del(http.Response('', 500)), isA<ListDeleteFailed>());

        final broken = client((_) => throw Exception('offline'));
        expect(await broken.deleteList('t', 'a'), isA<ListDeleteFailed>());
      },
    );
  });
}
