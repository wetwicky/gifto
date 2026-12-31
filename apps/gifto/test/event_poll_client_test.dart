import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/events/event_client.dart';
import 'package:gifto/events/event_poll_client.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('generated client serializes proposed date strings', () async {
    final apiClient =
        generated.ApiClient(
            basePath: 'https://api.example.test',
            authentication: generated.HttpBearerAuth()..accessToken = 'token',
          )
          ..client = MockClient((request) async {
            expect(jsonDecode(request.body)['options'], [
              '2027-12-06',
              '2027-12-07',
            ]);
            return http.Response('', 201);
          });
    final response = await generated.EventsApi(apiClient)
        .createEventPollWithHttpInfo(
          generated.CreateEventPollRequest(
            participantIds: ['marie'],
            options: ['2027-12-06', '2027-12-07'],
            targetTenThousandths: 300000,
            currency: 'CAD',
          ),
        );
    expect(response.statusCode, 201);
  });

  test(
    'sends date-only values for creation, voting and finalization',
    () async {
      final requests = <http.Request>[];
      final client = ApiEventPollClient(
        'https://api.example.test/',
        MockClient((request) async {
          requests.add(request);
          return http.Response(
            '',
            request.url.path == '/v1/event-polls' ? 201 : 204,
          );
        }),
      );
      final first = DateTime(2027, 12, 6);
      final second = DateTime(2027, 12, 7);
      expect(
        (await client.create(
          'token',
          ['marie'],
          [first, second],
          300000,
          'CAD',
        )).result,
        EventResult.created,
      );
      expect(
        (await client.vote('token', 'poll', [second])).result,
        EventResult.created,
      );
      expect(
        (await client.finalize('token', 'poll', second)).result,
        EventResult.created,
      );
      expect(
        requests.map((r) => r.headers['authorization']),
        everyElement('Bearer token'),
      );
      expect(jsonDecode(requests[0].body)['options'], [
        '2027-12-06',
        '2027-12-07',
      ]);
      expect(jsonDecode(requests[1].body)['dates'], ['2027-12-07']);
      expect(jsonDecode(requests[2].body)['date'], '2027-12-07');
    },
  );
}
