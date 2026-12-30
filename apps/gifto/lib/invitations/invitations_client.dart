import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum InvitationResult {
  loaded,
  created,
  pending,
  connected,
  invalid,
  verifyEmail,
  unauthorized,
  failed,
}

class InvitationReply {
  const InvitationReply(this.result, [this.senders = const []]);

  final InvitationResult result;
  final List<String> senders;
}

abstract class InvitationsClient {
  Future<InvitationReply> get(String token);
  Future<InvitationReply> send(String token, String email);
}

final invitationsClientProvider = Provider<InvitationsClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiInvitationsClient(apiBaseUrl, client);
});

class ApiInvitationsClient implements InvitationsClient {
  ApiInvitationsClient(this._baseUrl, this._http);

  final String _baseUrl;
  final http.Client _http;

  InvitationsApi _api(String token) {
    final client = ApiClient(
      basePath: _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl,
      authentication: HttpBearerAuth()..accessToken = token,
    )..client = _http;
    return InvitationsApi(client);
  }

  @override
  Future<InvitationReply> get(String token) async {
    try {
      final response = await _api(token)
          .getInvitationsWithHttpInfo()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return InvitationReply(_refusal(response));
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final items = (body as Map<String, dynamic>)['items'] as List<dynamic>;
      return InvitationReply(
        InvitationResult.loaded,
        items.map((item) {
          final invitation = item as Map<String, dynamic>;
          final name = invitation['fromDisplayName'] as String?;
          return name != null && name.trim().isNotEmpty
              ? name
              : invitation['fromEmail'] as String;
        }).toList(),
      );
    } on Object {
      return const InvitationReply(InvitationResult.failed);
    }
  }

  @override
  Future<InvitationReply> send(String token, String email) async {
    try {
      final response = await _api(token)
          .sendInvitationWithHttpInfo(InvitationRequest(email: email))
          .timeout(const Duration(seconds: 10));
      return InvitationReply(switch (response.statusCode) {
        201 => InvitationResult.created,
        200 => InvitationResult.pending,
        400 => InvitationResult.invalid,
        _ => _refusal(response),
      });
    } on Object {
      return const InvitationReply(InvitationResult.failed);
    }
  }

  InvitationResult _refusal(http.Response response) {
    if (response.statusCode == 401) {
      return InvitationResult.unauthorized;
    }
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final code = (body as Map<String, dynamic>)['code'];
      if (response.statusCode == 403 && code == 'email_unverified') {
        return InvitationResult.verifyEmail;
      }
      if (response.statusCode == 409 && code == 'already_connected') {
        return InvitationResult.connected;
      }
    } on Object {
      // Do not infer identity or connection state from an unexpected response.
    }
    return InvitationResult.failed;
  }
}
