import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('the legal versions file on the site', () {
    test('is read from /legal/versions.json', () async {
      Uri? asked;
      final source = HttpLegalVersionsSource(
        'https://site.example',
        MockClient((request) async {
          asked = request.url;
          return http.Response(
            '{"schemaVersion":1,"termsVersion":"2026-12-01",'
            '"privacyVersion":"2026-11-30"}',
            200,
          );
        }),
      );

      final versions = await source.fetch();

      expect(asked, Uri.parse('https://site.example/legal/versions.json'));
      expect(versions.termsVersion, '2026-12-01');
      expect(versions.privacyVersion, '2026-11-30');
    });

    test('a failing site or an unknown schema is an error', () async {
      final down = HttpLegalVersionsSource(
        'https://site.example',
        MockClient((request) async => http.Response('', 503)),
      );
      final future = HttpLegalVersionsSource(
        'https://site.example',
        MockClient(
          (request) async => http.Response(
            '{"schemaVersion":2,"termsVersion":"a","privacyVersion":"b"}',
            200,
          ),
        ),
      );

      await expectLater(down.fetch(), throwsA(anything));
      await expectLater(future.fetch(), throwsA(anything));
    });
  });

  group('POST /v1/onboarding answers', () {
    Future<OnboardingOutcome> answer(int status, [Object? body]) {
      final client = ApiOnboardingClient(
        'http://api.example',
        MockClient(
          (request) async => http.Response(
            body == null ? '' : jsonEncode(body),
            status,
            headers: {'content-type': 'application/problem+json'},
          ),
        ),
      );
      return client.submit(
        idToken: 't',
        ageAttested14Plus: true,
        termsVersion: 'a',
        privacyVersion: 'b',
      );
    }

    test('201 created', () async {
      expect(
        await answer(201, {'id': 'x', 'email': null}),
        OnboardingOutcome.created,
      );
    });

    test(
      '409 profile_exists is told apart from legal_version_outdated',
      () async {
        expect(
          await answer(409, {'code': 'profile_exists'}),
          OnboardingOutcome.alreadyExists,
        );
        expect(
          await answer(409, {'code': 'legal_version_outdated'}),
          OnboardingOutcome.legalOutdated,
        );
      },
    );

    test('403 and anything else', () async {
      expect(
        await answer(403, {'code': 'email_unverified'}),
        OnboardingOutcome.emailUnverified,
      );
      expect(await answer(500), OnboardingOutcome.failed);
    });
  });
}
