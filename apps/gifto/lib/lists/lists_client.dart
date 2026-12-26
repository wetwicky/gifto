import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

/// One of the signed-in person's wishlists, as returned by /v1/lists.
class Wishlist {
  const Wishlist({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.etag,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The version to send back in If-Match when renaming.
  final String etag;

  @override
  bool operator ==(Object other) =>
      other is Wishlist &&
      other.id == id &&
      other.name == name &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.etag == etag;

  @override
  int get hashCode => Object.hash(id, name, createdAt, updatedAt, etag);
}

sealed class ListsLoadOutcome {
  const ListsLoadOutcome();
}

final class ListsLoaded extends ListsLoadOutcome {
  const ListsLoaded(this.lists);

  /// Oldest first, as the API returns them.
  final List<Wishlist> lists;
}

final class ListsLoadOnboardingRequired extends ListsLoadOutcome {
  const ListsLoadOnboardingRequired();
}

final class ListsLoadUnauthorized extends ListsLoadOutcome {
  const ListsLoadUnauthorized();
}

final class ListsLoadFailed extends ListsLoadOutcome {
  const ListsLoadFailed();
}

sealed class ListWriteOutcome {
  const ListWriteOutcome();
}

final class ListWritten extends ListWriteOutcome {
  const ListWritten(this.list);

  final Wishlist list;
}

final class ListWriteInvalid extends ListWriteOutcome {
  const ListWriteInvalid(this.reason);

  /// The server's `reason` (required, empty, too_long, invalid_characters), if any.
  final String? reason;
}

final class ListWriteLimitReached extends ListWriteOutcome {
  const ListWriteLimitReached();
}

final class ListWriteNotFound extends ListWriteOutcome {
  const ListWriteNotFound();
}

final class ListWriteConflict extends ListWriteOutcome {
  const ListWriteConflict();
}

final class ListWriteOnboardingRequired extends ListWriteOutcome {
  const ListWriteOnboardingRequired();
}

final class ListWriteUnauthorized extends ListWriteOutcome {
  const ListWriteUnauthorized();
}

final class ListWriteFailed extends ListWriteOutcome {
  const ListWriteFailed();
}

sealed class ListDeleteOutcome {
  const ListDeleteOutcome();
}

final class ListDeleted extends ListDeleteOutcome {
  const ListDeleted();
}

final class ListDeleteNotFound extends ListDeleteOutcome {
  const ListDeleteNotFound();
}

final class ListDeleteConflict extends ListDeleteOutcome {
  const ListDeleteConflict();
}

final class ListDeleteOnboardingRequired extends ListDeleteOutcome {
  const ListDeleteOnboardingRequired();
}

final class ListDeleteUnauthorized extends ListDeleteOutcome {
  const ListDeleteUnauthorized();
}

final class ListDeleteFailed extends ListDeleteOutcome {
  const ListDeleteFailed();
}

/// `GET` and `POST /v1/lists`, `PATCH` and `DELETE /v1/lists/{listId}` (US-GFT-14, US-GFT-38).
abstract class ListsClient {
  Future<ListsLoadOutcome> list(String idToken);

  Future<ListWriteOutcome> create(String idToken, {required String name});

  Future<ListWriteOutcome> rename(
    String idToken,
    String listId, {
    required String ifMatch,
    required String name,
  });

  Future<ListDeleteOutcome> deleteList(
    String idToken,
    String listId, {
    String? ifMatch,
  });
}

final listsClientProvider = Provider<ListsClient>(
  (ref) => ApiListsClient(apiBaseUrl, http.Client()),
);

class ApiListsClient implements ListsClient {
  ApiListsClient(this._baseUrl, this._httpClient);

  final String _baseUrl;
  final http.Client _httpClient;

  static const _timeout = Duration(seconds: 10);

  ListsApi _api(String idToken) {
    final client = ApiClient(
      basePath: _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl,
      authentication: HttpBearerAuth()..accessToken = idToken,
    )..client = _httpClient;
    return ListsApi(client);
  }

  @override
  Future<ListsLoadOutcome> list(String idToken) async {
    try {
      final response = await _api(idToken)
          .listMyListsWithHttpInfo()
          .timeout(_timeout);
      return switch (response.statusCode) {
        200 => _collection(response) ?? const ListsLoadFailed(),
        401 => const ListsLoadUnauthorized(),
        403
            when _problemField(response.bodyBytes, 'code') ==
                'onboarding_required' =>
          const ListsLoadOnboardingRequired(),
        _ => const ListsLoadFailed(),
      };
    } on Object {
      return const ListsLoadFailed();
    }
  }

  @override
  Future<ListWriteOutcome> create(
    String idToken, {
    required String name,
  }) async {
    try {
      final response = await _api(idToken)
          .createListWithHttpInfo(ListNameRequest(name: name))
          .timeout(_timeout);
      return switch (response.statusCode) {
        201 => _written(response),
        409
            when _problemField(response.bodyBytes, 'code') ==
                'list_limit_reached' =>
          const ListWriteLimitReached(),
        _ => _refusal(response),
      };
    } on Object {
      return const ListWriteFailed();
    }
  }

  @override
  Future<ListWriteOutcome> rename(
    String idToken,
    String listId, {
    required String ifMatch,
    required String name,
  }) async {
    try {
      final response = await _api(idToken)
          .renameListWithHttpInfo(listId, ifMatch, ListNameRequest(name: name))
          .timeout(_timeout);
      return switch (response.statusCode) {
        200 => _written(response),
        404 => const ListWriteNotFound(),
        412 => const ListWriteConflict(),
        _ => _refusal(response),
      };
    } on Object {
      return const ListWriteFailed();
    }
  }

  @override
  Future<ListDeleteOutcome> deleteList(
    String idToken,
    String listId, {
    String? ifMatch,
  }) async {
    try {
      final response = await _api(idToken)
          .deleteListWithHttpInfo(
            listId,
            ifMatch: ifMatch != null && ifMatch.trim().isNotEmpty
                ? ifMatch
                : null,
          )
          .timeout(_timeout);
      return switch (response.statusCode) {
        204 => const ListDeleted(),
        404 => const ListDeleteNotFound(),
        412 => const ListDeleteConflict(),
        401 => const ListDeleteUnauthorized(),
        403
            when _problemField(response.bodyBytes, 'code') ==
                'onboarding_required' =>
          const ListDeleteOnboardingRequired(),
        _ => const ListDeleteFailed(),
      };
    } on Object {
      return const ListDeleteFailed();
    }
  }
}

ListWriteOutcome _written(http.Response response) {
  final list = _summary(_json(response.bodyBytes));
  return list == null ? const ListWriteFailed() : ListWritten(list);
}

ListWriteOutcome _refusal(http.Response response) =>
    switch (response.statusCode) {
      400 => ListWriteInvalid(_problemField(response.bodyBytes, 'reason')),
      401 => const ListWriteUnauthorized(),
      403
          when _problemField(response.bodyBytes, 'code') ==
              'onboarding_required' =>
        const ListWriteOnboardingRequired(),
      _ => const ListWriteFailed(),
    };

ListsLoaded? _collection(http.Response response) {
  final json = _json(response.bodyBytes);
  final items = json is Map<String, dynamic> ? json['items'] : null;
  if (items is! List) {
    return null;
  }
  final lists = <Wishlist>[];
  for (final item in items) {
    final list = _summary(item);
    if (list == null) {
      return null;
    }
    lists.add(list);
  }
  return ListsLoaded(lists);
}

Wishlist? _summary(Object? json) {
  if (json is! Map<String, dynamic>) {
    return null;
  }
  final id = json['id'];
  final name = json['name'];
  final createdAt = DateTime.tryParse('${json['createdAt']}');
  final updatedAt = DateTime.tryParse('${json['updatedAt']}');
  final etag = json['etag'];
  if (id is! String ||
      name is! String ||
      createdAt == null ||
      updatedAt == null ||
      etag is! String) {
    return null;
  }
  return Wishlist(
    id: id,
    name: name,
    createdAt: createdAt,
    updatedAt: updatedAt,
    etag: etag,
  );
}

Object? _json(List<int> body) {
  try {
    return jsonDecode(utf8.decode(body));
  } on Object {
    return null;
  }
}

String? _problemField(List<int> body, String field) {
  final json = _json(body);
  final value = json is Map<String, dynamic> ? json[field] : null;
  return value is String ? value : null;
}
