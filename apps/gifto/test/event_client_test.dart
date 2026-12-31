import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/events/event_client.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final event = {
    'id': 'event',
    'organizerId': 'owner',
    'kind': 'birthday',
    'beneficiaryId': 'marie',
    'beneficiaryDisplayName': 'Marie',
    'participantIds': ['owner', 'marie'],
    'date': '2027-03-15',
    'targetTenThousandths': 300000,
    'currency': 'EUR',
    'createdAt': '2026-12-01T00:00:00Z',
    'yearly': false,
    'nextOccurrence': '2027-03-15',
  };

  test(
    'uses authenticated generated routes and preserves event values',
    () async {
      final client = ApiEventClient(
        'https://api.example.test/',
        MockClient((request) async {
          expect(request.url.path, '/v1/events');
          expect(request.headers['authorization'], 'Bearer token');
          if (request.method == 'POST') {
            expect(jsonDecode(request.body), {
              'kind': 'birthday',
              'beneficiaryId': 'marie',
              'participantIds': ['marie'],
              'date': '2027-03-15',
              'targetTenThousandths': 300000,
              'currency': 'EUR',
              'yearly': false,
            });
            return http.Response(jsonEncode(event), 201);
          }
          return http.Response(
            jsonEncode({
              'items': [event],
            }),
            200,
          );
        }),
      );
      final request = generated.CreateEventRequest(
        kind: 'birthday',
        beneficiaryId: 'marie',
        participantIds: ['marie'],
        date: DateTime(2027, 3, 15),
        targetTenThousandths: 300000,
        currency: 'EUR',
      );
      expect(request.toJson()['yearly'], false);
      expect(
        generated.EventResponse.fromJson(event)?.nextOccurrence,
        DateTime(2027, 3, 15),
      );
      final created = await client.create('token', request);
      expect(created.result, EventResult.created);
      expect(created.events.single.currency, 'EUR');
      expect(created.events.single.beneficiaryDisplayName, 'Marie');
      final listed = await client.list('token');
      expect(listed.result, EventResult.loaded);
      expect(listed.events.single.date, DateTime(2027, 3, 15));
      expect(listed.events.single.beneficiaryDisplayName, 'Marie');
      expect(listed.events.single.targetTenThousandths, 300000);
    },
  );

  test('never claims success for refusals or malformed responses', () async {
    var status = 409;
    var body = '';
    final client = ApiEventClient(
      'https://api.example.test',
      MockClient((_) async => http.Response(body, status)),
    );
    expect((await client.list('token')).result, EventResult.conflict);
    status = 403;
    body = '{"code":"email_unverified"}';
    expect((await client.list('token')).result, EventResult.verifyEmail);
    status = 401;
    expect((await client.list('token')).result, EventResult.unauthorized);
    status = 200;
    body = '{"items":[{}]}';
    expect((await client.list('token')).result, EventResult.failed);
  });

  test(
    'draw endpoints authenticate and return only the callers recipient',
    () async {
      final client = ApiEventClient(
        'https://api.example.test',
        MockClient((request) async {
          expect(request.url.path, '/v1/events/event/draw');
          expect(request.headers['authorization'], 'Bearer token');
          if (request.method == 'POST') return http.Response('', 204);
          return http.Response(
            jsonEncode({
              'recipientId': 'marie',
              'recipientDisplayName': 'Marie',
            }),
            200,
          );
        }),
      );
      expect(
        (await client.runDraw('token', 'event')).result,
        EventResult.drawn,
      );
      final result = await client.getMyDraw('token', 'event');
      expect(result.result, EventResult.loaded);
      expect(result.recipient?.recipientDisplayName, 'Marie');
    },
  );

  test('sends explicit exclusions and identifies impossible draws', () async {
    final client = ApiEventClient(
      'https://api.example.test',
      MockClient((request) async {
        expect(request.url.path, '/v1/events/event/draw-with-exclusions');
        expect(request.headers['authorization'], 'Bearer token');
        expect(jsonDecode(request.body), {
          'exclusions': [
            {'giverId': 'owner', 'recipientId': 'marie'},
          ],
        });
        return http.Response('{"code":"draw_impossible"}', 422);
      }),
    );
    final reply = await client.runDrawWithExclusions('token', 'event', [
      generated.DrawExclusion(giverId: 'owner', recipientId: 'marie'),
    ]);
    expect(reply.result, EventResult.impossible);
  });
}
