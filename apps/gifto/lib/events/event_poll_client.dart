import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto/events/event_client.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class EventPollReply {
  const EventPollReply(this.result, {this.polls = const []});

  final EventResult result;
  final List<generated.EventPollResponse> polls;
}

abstract class EventPollClient {
  Future<EventPollReply> list(String token);
  Future<EventPollReply> create(
    String token,
    List<String> participants,
    List<DateTime> options,
    int target,
    String currency,
  );
  Future<EventPollReply> vote(String token, String id, List<DateTime> dates);
  Future<EventPollReply> finalize(String token, String id, DateTime date);
}

final eventPollClientProvider = Provider<EventPollClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiEventPollClient(apiBaseUrl, client);
});

class ApiEventPollClient implements EventPollClient {
  ApiEventPollClient(this.baseUrl, this.client);

  final String baseUrl;
  final http.Client client;

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/$'), '')}$path');
  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };
  String _date(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
  EventResult _failure(int status) => switch (status) {
    400 => EventResult.invalid,
    401 => EventResult.unauthorized,
    404 => EventResult.unavailable,
    409 => EventResult.conflict,
    _ => EventResult.failed,
  };

  @override
  Future<EventPollReply> list(String token) async {
    try {
      final response = await client
          .get(_uri('/v1/event-polls'), headers: _headers(token))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return EventPollReply(_failure(response.statusCode));
      }
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return EventPollReply(
        EventResult.loaded,
        polls: (data['items'] as List)
            .map((item) => generated.EventPollResponse.fromJson(item)!)
            .toList(),
      );
    } on Object {
      return const EventPollReply(EventResult.failed);
    }
  }

  Future<EventPollReply> _write(
    String method,
    String path,
    String token,
    Object body,
    int expected,
  ) async {
    try {
      final request = http.Request(method, _uri(path))
        ..headers.addAll(_headers(token))
        ..body = jsonEncode(body);
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 10));
      return EventPollReply(
        response.statusCode == expected
            ? EventResult.created
            : _failure(response.statusCode),
      );
    } on Object {
      return const EventPollReply(EventResult.failed);
    }
  }

  @override
  Future<EventPollReply> create(
    String token,
    List<String> participants,
    List<DateTime> options,
    int target,
    String currency,
  ) => _write('POST', '/v1/event-polls', token, {
    'participantIds': participants,
    'options': options.map(_date).toList(),
    'targetTenThousandths': target,
    'currency': currency,
  }, 201);

  @override
  Future<EventPollReply> vote(String token, String id, List<DateTime> dates) =>
      _write('PUT', '/v1/event-polls/${Uri.encodeComponent(id)}/votes', token, {
        'dates': dates.map(_date).toList(),
      }, 204);

  @override
  Future<EventPollReply> finalize(String token, String id, DateTime date) =>
      _write(
        'POST',
        '/v1/event-polls/${Uri.encodeComponent(id)}/finalize',
        token,
        {'date': _date(date)},
        204,
      );
}
