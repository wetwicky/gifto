import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:http/http.dart' as http;

enum EventResult {
  loaded,
  created,
  drawn,
  invalid,
  unauthorized,
  verifyEmail,
  onboarding,
  unavailable,
  conflict,
  impossible,
  failed,
}

class EventReply {
  const EventReply(this.result, {this.events = const [], this.recipient});

  final EventResult result;
  final List<generated.EventResponse> events;
  final generated.EventDrawResponse? recipient;
}

abstract class EventClient {
  Future<EventReply> list(String token);
  Future<EventReply> create(String token, generated.CreateEventRequest request);
  Future<EventReply> runDraw(String token, String eventId);
  Future<EventReply> runDrawWithExclusions(
    String token,
    String eventId,
    List<generated.DrawExclusion> exclusions,
  );
  Future<EventReply> getMyDraw(String token, String eventId);
}

final eventClientProvider = Provider<EventClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiEventClient(apiBaseUrl, client);
});

class ApiEventClient implements EventClient {
  ApiEventClient(this.baseUrl, this.httpClient);

  final String baseUrl;
  final http.Client httpClient;

  generated.EventsApi _api(String token) => generated.EventsApi(
    generated.ApiClient(
      basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
      authentication: generated.HttpBearerAuth()..accessToken = token,
    )..client = httpClient,
  );

  @override
  Future<EventReply> list(String token) async {
    try {
      final response = await _api(token)
          .listEventsWithHttpInfo()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return EventReply(_refusal(response));
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final items = (body as Map<String, dynamic>)['items'] as List<dynamic>;
      return EventReply(
        EventResult.loaded,
        events: items
            .map((item) => generated.EventResponse.fromJson(item)!)
            .toList(growable: false),
      );
    } on Object {
      return const EventReply(EventResult.failed);
    }
  }

  @override
  Future<EventReply> create(
    String token,
    generated.CreateEventRequest request,
  ) async {
    try {
      final response = await _api(token)
          .createEventWithHttpInfo(request)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 201) return EventReply(_refusal(response));
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final event = generated.EventResponse.fromJson(body);
      if (event == null) return const EventReply(EventResult.failed);
      return EventReply(EventResult.created, events: [event]);
    } on Object {
      return const EventReply(EventResult.failed);
    }
  }

  @override
  Future<EventReply> runDraw(String token, String eventId) async {
    try {
      final response = await _api(token)
          .runEventDrawWithHttpInfo(eventId)
          .timeout(const Duration(seconds: 10));
      return EventReply(
        response.statusCode == 204 ? EventResult.drawn : _refusal(response),
      );
    } on Object {
      return const EventReply(EventResult.failed);
    }
  }

  @override
  Future<EventReply> runDrawWithExclusions(
    String token,
    String eventId,
    List<generated.DrawExclusion> exclusions,
  ) async {
    try {
      final response = await _api(token)
          .runEventDrawWithExclusionsWithHttpInfo(
            eventId,
            generated.DrawExclusionRequest(exclusions: exclusions),
          )
          .timeout(const Duration(seconds: 10));
      return EventReply(
        response.statusCode == 204 ? EventResult.drawn : _refusal(response),
      );
    } on Object {
      return const EventReply(EventResult.failed);
    }
  }

  @override
  Future<EventReply> getMyDraw(String token, String eventId) async {
    try {
      final response = await _api(token)
          .getMyEventDrawWithHttpInfo(eventId)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return EventReply(_refusal(response));
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final recipient = generated.EventDrawResponse.fromJson(body);
      if (recipient == null) return const EventReply(EventResult.failed);
      return EventReply(EventResult.loaded, recipient: recipient);
    } on Object {
      return const EventReply(EventResult.failed);
    }
  }

  EventResult _refusal(http.Response response) {
    String? code;
    try {
      code =
          (jsonDecode(utf8.decode(response.bodyBytes))
                  as Map<String, dynamic>)['code']
              as String?;
    } on Object {
      // An unexpected error body does not imply a particular account state.
    }
    return switch (response.statusCode) {
      400 => EventResult.invalid,
      401 => EventResult.unauthorized,
      403 when code == 'email_unverified' => EventResult.verifyEmail,
      403 when code == 'onboarding_required' => EventResult.onboarding,
      404 => EventResult.unavailable,
      409 => EventResult.conflict,
      422 when code == 'draw_impossible' => EventResult.impossible,
      _ => EventResult.failed,
    };
  }
}
