import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum SharingResult {
  loaded,
  changed,
  conflict,
  gone,
  notConnected,
  verifyEmail,
  onboarding,
  unauthorized,
  failed,
}

class ShareTarget {
  const ShareTarget(this.id, this.displayName, this.shared);
  final String id;
  final String? displayName;
  final bool shared;
}

class SharedWishlist {
  const SharedWishlist(this.id, this.name, {this.ownerDisplayName});
  final String id;
  final String name;
  final String? ownerDisplayName;
}

class SharingReply {
  const SharingReply(
    this.result, {
    this.etag,
    this.targets = const [],
    this.lists = const [],
  });
  final SharingResult result;
  final String? etag;
  final List<ShareTarget> targets;
  final List<SharedWishlist> lists;
}

abstract class SharingClient {
  Future<SharingReply> settings(String token, String listId);
  Future<SharingReply> sharedLists(String token);
  Future<SharingReply> change(
    String token,
    String listId,
    String targetId,
    String etag, {
    required bool share,
  });
}

final sharingClientProvider = Provider<SharingClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiSharingClient(apiBaseUrl, client);
});

class ApiSharingClient implements SharingClient {
  ApiSharingClient(this.baseUrl, this.httpClient);
  final String baseUrl;
  final http.Client httpClient;

  ListsApi _api(String token) => ListsApi(
    ApiClient(
      basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
      authentication: HttpBearerAuth()..accessToken = token,
    )..client = httpClient,
  );

  @override
  Future<SharingReply> settings(String token, String listId) async {
    try {
      final response = await _api(token)
          .getListSharingWithHttpInfo(listId)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return _refusal(response);
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return SharingReply(
        SharingResult.loaded,
        etag: body['etag'] as String,
        targets: (body['items'] as List<dynamic>).map((dynamic item) {
          final target = item as Map<String, dynamic>;
          return ShareTarget(
            target['id'] as String,
            target['displayName'] as String?,
            target['shared'] as bool,
          );
        }).toList(),
      );
    } on Object {
      return const SharingReply(SharingResult.failed);
    }
  }

  @override
  Future<SharingReply> sharedLists(String token) async {
    try {
      final response = await _api(token)
          .getSharedListsWithHttpInfo()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return _refusal(response);
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return SharingReply(
        SharingResult.loaded,
        lists: (body['items'] as List<dynamic>).map((dynamic item) {
          final list = item as Map<String, dynamic>;
          return SharedWishlist(
            list['id'] as String,
            list['name'] as String,
            ownerDisplayName: list['ownerDisplayName'] as String?,
          );
        }).toList(),
      );
    } on Object {
      return const SharingReply(SharingResult.failed);
    }
  }

  @override
  Future<SharingReply> change(
    String token,
    String listId,
    String targetId,
    String etag, {
    required bool share,
  }) async {
    try {
      final api = _api(token);
      final response =
          await (share
                  ? api.shareListWithHttpInfo(listId, targetId, etag)
                  : api.unshareListWithHttpInfo(listId, targetId, etag))
              .timeout(const Duration(seconds: 10));
      return response.statusCode == 204
          ? const SharingReply(SharingResult.changed)
          : _refusal(response);
    } on Object {
      return const SharingReply(SharingResult.failed);
    }
  }

  SharingReply _refusal(http.Response response) {
    var code = '';
    try {
      code =
          (jsonDecode(utf8.decode(response.bodyBytes))
                  as Map<String, dynamic>)['code']
              as String? ??
          '';
    } on Object {
      // Empty and unexpected error bodies do not disclose identity state.
    }
    return SharingReply(switch (response.statusCode) {
      401 => SharingResult.unauthorized,
      403 when code == 'email_unverified' => SharingResult.verifyEmail,
      403 when code == 'onboarding_required' => SharingResult.onboarding,
      404 => SharingResult.gone,
      409 when code == 'not_a_connection' => SharingResult.notConnected,
      412 || 428 => SharingResult.conflict,
      _ => SharingResult.failed,
    });
  }
}
