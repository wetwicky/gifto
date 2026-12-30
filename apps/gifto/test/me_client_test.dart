import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  http.Response profile(String? name, String etag) => http.Response(
    jsonEncode({
      'id': 'abc',
      'email': 'marie@example.com',
      'displayName': name,
    }),
    200,
    headers: {'etag': etag, 'content-type': 'application/json'},
  );

  http.Response problem(int status, String code, [String? reason]) =>
      http.Response(
        jsonEncode({'status': status, 'code': code, 'reason': ?reason}),
        status,
        headers: {'content-type': 'application/problem+json'},
      );

  group('MeClient', () {
    test(
      'PUT currency sends the token, ETag and reads the saved code',
      () async {
        late http.Request seen;
        final client = ApiCurrencyClient(
          'http://api.test/',
          MockClient((request) async {
            seen = request;
            return http.Response(
              jsonEncode({
                'id': 'abc',
                'email': 'marie@example.com',
                'displayName': 'Marie',
                'defaultCurrency': 'CAD',
              }),
              200,
              headers: {'etag': '"v2"', 'content-type': 'application/json'},
            );
          }),
        );
        final outcome = await client.update(
          'token-1',
          ifMatch: '"v1"',
          currency: 'CAD',
        );
        expect(seen.method, 'PUT');
        expect(seen.url.toString(), 'http://api.test/v1/me/currency');
        expect(seen.headers['If-Match'], '"v1"');
        expect(seen.headers['Authorization'], 'Bearer token-1');
        expect(jsonDecode(seen.body), {'currency': 'CAD'});
        expect((outcome as MeSaved).profile.defaultCurrency, 'CAD');
        expect(outcome.profile.etag, '"v2"');
      },
    );

    test('PUT currency maps errors', () async {
      Future<MeSaveOutcome> save(http.Response response) => ApiCurrencyClient(
        'http://api.test',
        MockClient((_) async => response),
      ).update('t', ifMatch: '"v1"', currency: 'CAD');
      expect(
        await save(problem(400, 'invalid_currency')),
        isA<MeSaveInvalid>(),
      );
      expect(await save(problem(401, '')), isA<MeSaveUnauthorized>());
      expect(
        await save(problem(403, 'onboarding_required')),
        isA<MeSaveOnboardingRequired>(),
      );
      expect(
        await save(problem(412, 'precondition_failed')),
        isA<MeSaveConflict>(),
      );
      expect(await save(http.Response('', 500)), isA<MeSaveFailed>());
    });

    test(
      'GET /v1/me sends the token and reads the profile and its ETag',
      () async {
        late http.Request seen;
        final client = ApiMeClient(
          'http://api.test/',
          MockClient((request) async {
            seen = request;
            return profile('Marie', '"v1"');
          }),
        );

        final outcome = await client.get('token-1');

        expect(seen.method, 'GET');
        expect(seen.url.toString(), 'http://api.test/v1/me');
        expect(seen.headers['Authorization'], 'Bearer token-1');
        expect(
          outcome,
          const MeLoaded(
            MeProfile(
              id: 'abc',
              email: 'marie@example.com',
              displayName: 'Marie',
              etag: '"v1"',
            ),
          ),
        );
      },
    );

    test('GET /v1/me maps 403 onboarding_required, 401 and failures', () async {
      Future<MeLoadOutcome> load(http.Response response) => ApiMeClient(
        'http://api.test',
        MockClient((_) async => response),
      ).get('t');

      expect(
        await load(problem(403, 'onboarding_required')),
        isA<MeLoadOnboardingRequired>(),
      );
      expect(await load(problem(401, '')), isA<MeLoadUnauthorized>());
      expect(await load(http.Response('', 500)), isA<MeLoadFailed>());
      final offline = ApiMeClient(
        'http://api.test',
        MockClient((_) async => throw http.ClientException('down')),
      );
      expect(await offline.get('t'), isA<MeLoadFailed>());
    });

    test('PATCH /v1/me sends If-Match and the display name', () async {
      late http.Request seen;
      final client = ApiMeClient(
        'http://api.test',
        MockClient((request) async {
          seen = request;
          return profile('Marie', '"v2"');
        }),
      );

      final outcome = await client.update(
        'token-1',
        ifMatch: '"v1"',
        displayName: 'Marie',
      );

      expect(seen.method, 'PATCH');
      expect(seen.headers['If-Match'], '"v1"');
      expect(seen.headers['Authorization'], 'Bearer token-1');
      expect(jsonDecode(seen.body), {'displayName': 'Marie'});
      expect((outcome as MeSaved).profile.etag, '"v2"');
      expect(outcome.profile.displayName, 'Marie');
    });

    test(
      'PATCH /v1/me maps validation, conflict, onboarding, 401 and failures',
      () async {
        Future<MeSaveOutcome> save(http.Response response) => ApiMeClient(
          'http://api.test',
          MockClient((_) async => response),
        ).update('t', ifMatch: '"v1"', displayName: 'Marie');

        final invalid = await save(
          problem(400, 'validation_error', 'too_long'),
        );
        expect((invalid as MeSaveInvalid).reason, 'too_long');
        expect(await save(http.Response('', 400)), isA<MeSaveInvalid>());
        expect(
          await save(problem(412, 'precondition_failed')),
          isA<MeSaveConflict>(),
        );
        expect(
          await save(problem(403, 'onboarding_required')),
          isA<MeSaveOnboardingRequired>(),
        );
        expect(await save(problem(401, '')), isA<MeSaveUnauthorized>());
        expect(
          await save(problem(428, 'precondition_required')),
          isA<MeSaveFailed>(),
        );
        expect(await save(http.Response('', 503)), isA<MeSaveFailed>());
      },
    );
  });
}
